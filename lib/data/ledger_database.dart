import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

const categories = <String, String>{
  'food': 'Food & drinks',
  'travel': 'Travel',
  'study': 'Study',
  'shopping': 'Shopping',
  'bills': 'Bills & fees',
  'other': 'Other',
};

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.amountPaise,
    required this.categoryId,
    required this.method,
    required this.occurredAt,
    this.note,
    this.rating,
  });

  final String id;
  final int amountPaise;
  final String categoryId;
  final String method;
  final DateTime occurredAt;
  final String? note;
  final String? rating;

  factory ExpenseRecord.fromRow(Map<String, Object?> row) => ExpenseRecord(
    id: row['id'] as String,
    amountPaise: row['amount_paise'] as int,
    categoryId: row['category_id'] as String,
    method: row['payment_method'] as String,
    occurredAt: DateTime.parse(row['occurred_at'] as String).toLocal(),
    note: row['note'] as String?,
    rating: row['rating'] as String?,
  );
}

class LedgerDatabase {
  LedgerDatabase._();
  static final LedgerDatabase instance = LedgerDatabase._();
  Database? _database;
  final _uuid = const Uuid();

  Future<Database> get database async {
    if (_database != null) return _database!;
    final location = path.join(await getDatabasesPath(), 'pocket_pal.db');
    _database = await openDatabase(
      location,
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        final batch = db.batch();
        batch.execute('''
          CREATE TABLE accounts (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            kind TEXT NOT NULL CHECK(kind IN ('cash','bank','card','other')),
            created_at TEXT NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE categories (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            sort_order INTEGER NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE transactions (
            id TEXT PRIMARY KEY,
            kind TEXT NOT NULL CHECK(kind IN ('expense','income','transfer')),
            amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
            account_id TEXT NOT NULL REFERENCES accounts(id),
            category_id TEXT REFERENCES categories(id),
            payment_method TEXT NOT NULL,
            note TEXT,
            occurred_at TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL,
            deleted_at TEXT,
            CHECK(kind != 'expense' OR category_id IS NOT NULL)
          )
        ''');
        batch.execute('''
          CREATE TABLE reflections (
            transaction_id TEXT PRIMARY KEY REFERENCES transactions(id) ON DELETE CASCADE,
            rating TEXT NOT NULL CHECK(rating IN ('worth','neutral','regret')),
            reason_tag TEXT,
            updated_at TEXT NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE people (
            id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at TEXT NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE split_bills (
            id TEXT PRIMARY KEY,
            transaction_id TEXT NOT NULL UNIQUE REFERENCES transactions(id),
            paid_by_person_id TEXT REFERENCES people(id),
            created_at TEXT NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE split_shares (
            bill_id TEXT NOT NULL REFERENCES split_bills(id) ON DELETE CASCADE,
            person_id TEXT NOT NULL REFERENCES people(id),
            amount_paise INTEGER NOT NULL CHECK(amount_paise >= 0),
            PRIMARY KEY(bill_id, person_id)
          )
        ''');
        batch.execute('''
          CREATE TABLE settlements (
            id TEXT PRIMARY KEY,
            person_id TEXT NOT NULL REFERENCES people(id),
            amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
            direction TEXT NOT NULL CHECK(direction IN ('received','paid')),
            occurred_at TEXT NOT NULL
          )
        ''');
        batch.execute('CREATE INDEX tx_date_idx ON transactions(occurred_at)');
        batch.execute('CREATE INDEX tx_category_idx ON transactions(category_id)');
        await batch.commit(noResult: true);
        await db.insert('accounts', {
          'id': 'local',
          'name': 'My money',
          'kind': 'other',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        var order = 0;
        for (final entry in categories.entries) {
          await db.insert('categories', {
            'id': entry.key,
            'name': entry.value,
            'sort_order': order++,
          });
        }
      },
    );
    return _database!;
  }

  Future<String> addExpense({
    required int amountPaise,
    required String categoryId,
    required String method,
    String? note,
  }) async {
    if (amountPaise <= 0 || !categories.containsKey(categoryId)) {
      throw ArgumentError('Invalid expense');
    }
    if (!{'UPI', 'Card', 'Cash', 'Other'}.contains(method)) {
      throw ArgumentError('Invalid payment method');
    }
    final db = await database;
    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert('transactions', {
      'id': id,
      'kind': 'expense',
      'amount_paise': amountPaise,
      'account_id': 'local',
      'category_id': categoryId,
      'payment_method': method,
      'note': note?.trim().isEmpty == true ? null : note?.trim(),
      'occurred_at': now,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<void> rateExpense(String id, String rating, {String? reasonTag}) async {
    if (!{'worth', 'neutral', 'regret'}.contains(rating)) {
      throw ArgumentError('Invalid rating');
    }
    final db = await database;
    await db.insert(
      'reflections',
      {
        'transaction_id': id,
        'rating': rating,
        'reason_tag': reasonTag,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ExpenseRecord>> expenses({int limit = 100}) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT t.*, r.rating FROM transactions t
      LEFT JOIN reflections r ON r.transaction_id = t.id
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
      ORDER BY t.occurred_at DESC, t.created_at DESC LIMIT ?
    ''', [limit]);
    return rows.map(ExpenseRecord.fromRow).toList();
  }

  Future<int> monthSpent(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month).toUtc().toIso8601String();
    final end = DateTime(month.year, month.month + 1).toUtc().toIso8601String();
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(amount_paise), 0) AS total FROM transactions
      WHERE kind = 'expense' AND deleted_at IS NULL
        AND occurred_at >= ? AND occurred_at < ?
    ''', [start, end]);
    return rows.first['total'] as int;
  }
}
