import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'splits.dart';

const categories = <String, String>{
  'food': 'Food & drinks',
  'mess': 'Mess & meals',
  'travel': 'Travel',
  'study': 'Study',
  'hostel': 'Hostel & rent',
  'fees': 'Semester fees',
  'shopping': 'Shopping',
  'bills': 'Bills & fees',
  'other': 'Other',
};

const _dealsTableSql = '''
  CREATE TABLE student_deals (
    id TEXT PRIMARY KEY,
    category_id TEXT NOT NULL,
    vertical TEXT NOT NULL,
    title TEXT NOT NULL,
    summary TEXT NOT NULL,
    source_url TEXT NOT NULL,
    checked_at TEXT NOT NULL,
    verification TEXT NOT NULL
  )
''';

const _categoryBudgetsTableSql = '''
  CREATE TABLE category_budgets (
    month_key TEXT NOT NULL,
    category_id TEXT NOT NULL REFERENCES categories(id),
    amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
    updated_at TEXT NOT NULL,
    PRIMARY KEY(month_key, category_id)
  )
''';

const _goalsTableSql = '''
  CREATE TABLE savings_goals (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL CHECK(length(trim(name)) BETWEEN 1 AND 60),
    target_paise INTEGER NOT NULL CHECK(target_paise > 0),
    saved_paise INTEGER NOT NULL DEFAULT 0 CHECK(saved_paise >= 0),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL
  )
''';

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetPaise,
    required this.savedPaise,
  });
  final String id;
  final String name;
  final int targetPaise;
  final int savedPaise;
  double get progress => (savedPaise / targetPaise).clamp(0.0, 1.0);

  factory SavingsGoal.fromRow(Map<String, Object?> row) => SavingsGoal(
    id: row['id'] as String,
    name: row['name'] as String,
    targetPaise: row['target_paise'] as int,
    savedPaise: row['saved_paise'] as int,
  );
}

Future<void> _seedStudentDeals(Database db) async {
  const checked = '2026-12-22T00:00:00+05:30';
  const deals = <Map<String, String>>[
    {
      'id': 'unidays-food',
      'category_id': 'food',
      'vertical': 'Food',
      'title': 'Food offers on UNiDAYS India',
      'summary': 'Browse currently listed food offers. Check each brand’s terms before ordering.',
      'source_url': 'https://www.myunidays.com/IN/en-IN/categories/food-drink',
      'verification': 'UNiDAYS student verification',
    },
    {
      'id': 'unidays-travel',
      'category_id': 'travel',
      'vertical': 'Travel',
      'title': 'Travel offers on UNiDAYS India',
      'summary': 'Compare current bus, hotel, and travel offers with the normal price.',
      'source_url': 'https://www.myunidays.com/IN/en-IN/categories/travel',
      'verification': 'UNiDAYS student verification',
    },
    {
      'id': 'unidays-fashion',
      'category_id': 'shopping',
      'vertical': 'Fashion',
      'title': 'Fashion offers on UNiDAYS India',
      'summary': 'Browse the current student catalog; exclusions and end dates vary by brand.',
      'source_url': 'https://www.myunidays.com/IN/en-IN/categories/fashion',
      'verification': 'UNiDAYS student verification',
    },
    {
      'id': 'apple-education',
      'category_id': 'study',
      'vertical': 'Tech',
      'title': 'Apple Education Store India',
      'summary':
          'Check education pricing for eligible products before you buy.',
      'source_url': 'https://www.apple.com/in-edu/store',
      'verification': 'UNiDAYS verification at checkout',
    },
    {
      'id': 'github-student-pack',
      'category_id': 'study',
      'vertical': 'Tech',
      'title': 'GitHub Student Developer Pack',
      'summary':
          'A collection of developer tools for eligible verified students.',
      'source_url': 'https://education.github.com/pack',
      'verification': 'GitHub Education student verification',
    },
    {
      'id': 'microsoft-education',
      'category_id': 'study',
      'vertical': 'Tech',
      'title': 'Microsoft 365 Education',
      'summary':
          'Check whether your institution provides eligible education access.',
      'source_url': 'https://www.microsoft.com/en-in/education/products/office',
      'verification': 'Institution eligibility',
    },
    {
      'id': 'spotify-student',
      'category_id': 'other',
      'vertical': 'Subscriptions',
      'title': 'Spotify Premium Student India',
      'summary': 'Check the current student plan, renewal terms, and eligibility on Spotify.',
      'source_url': 'https://www.spotify.com/in-en/student/',
      'verification': 'SheerID student verification',
    },
    {
      'id': 'air-india-student',
      'category_id': 'travel',
      'vertical': 'Travel',
      'title': 'Air India student fares',
      'summary': 'Compare qualifying student fares and baggage terms for your route before booking.',
      'source_url': 'https://www.airindia.com/in/en/book/exclusive-deals/student-flight-offer.html',
      'verification': 'Student ID or acceptance documentation',
    },
    {
      'id': 'indigo-student',
      'category_id': 'travel',
      'vertical': 'Travel',
      'title': 'IndiGo student fares',
      'summary': 'Check available student fare options, including booking-window and baggage conditions.',
      'source_url':
          'https://www.goindigo.in/add-on-services/student-discount.html',
      'verification': 'Recognized institution and current student ID',
    },
    {
      'id': 'figma-education',
      'category_id': 'study',
      'vertical': 'Tech',
      'title': 'Figma Education',
      'summary': 'Eligible students can apply for free education access to design and collaboration tools.',
      'source_url': 'https://www.figma.com/education/',
      'verification': 'Education status verification; age requirements apply',
    },
    {
      'id': 'adobe-higher-education',
      'category_id': 'study',
      'vertical': 'Tech',
      'title': 'Adobe India higher education access',
      'summary': 'Ask your institution if it qualifies for the free Creative Cloud education offering before paying for software.',
      'source_url': 'https://www.adobe.com/in/creativecloud/buy/education/india-higher-education-offer.html',
      'verification': 'Provisioned by a qualifying institution',
    },
    {
      'id': 'samsung-student',
      'category_id': 'study',
      'vertical': 'Tech',
      'title': 'Samsung Student+ India',
      'summary': 'Compare education pricing for eligible devices with the regular retail price.',
      'source_url': 'https://www.samsung.com/in/offer/student-discount/',
      'verification': 'Student or institution verification; purchaser aged 18+',
    },
  ];
  for (final deal in deals) {
    await db.insert('student_deals', {
      ...deal,
      'checked_at': checked,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}

class ActivityEntry {
  ActivityEntry.fromRow(Map<String, Object?> row)
    : id = row['id'] as String,
      expense = row['kind'] == 'expense' ? ExpenseRecord.fromRow(row) : null,
      amount = (row['own_share_paise'] ?? row['amount_paise']) as int,
      note = row['note'] as String?,
      method = row['payment_method'] as String,
      date = DateTime.parse(row['occurred_at'] as String).toLocal();
  final String id;
  final ExpenseRecord? expense;
  final int amount;
  final String? note;
  final String method;
  final DateTime date;
}

class ExpenseRecord {
  const ExpenseRecord({
    required this.id,
    required this.amountPaise,
    required this.categoryId,
    required this.method,
    required this.occurredAt,
    this.note,
    this.rating,
    this.reasonTag,
    this.splitBillId,
    this.ownSharePaise,
  });

  final String id;
  final int amountPaise;
  final String categoryId;
  final String method;
  final DateTime occurredAt;
  final String? note;
  final String? rating;
  final String? reasonTag;
  final String? splitBillId;
  final int? ownSharePaise;
  int get displayedPaise => ownSharePaise ?? amountPaise;

  factory ExpenseRecord.fromRow(Map<String, Object?> row) => ExpenseRecord(
    id: row['id'] as String,
    amountPaise: row['amount_paise'] as int,
    categoryId: row['category_id'] as String,
    method: row['payment_method'] as String,
    occurredAt: DateTime.parse(row['occurred_at'] as String).toLocal(),
    note: row['note'] as String?,
    rating: row['rating'] as String?,
    reasonTag: row['reason_tag'] as String?,
    splitBillId: row['split_bill_id'] as String?,
    ownSharePaise: row['own_share_paise'] as int?,
  );
}

class FriendGroup {
  const FriendGroup(this.id, this.name, this.members);
  final String id;
  final String name;
  final List<String> members;
}

Future<void> _createGroups(Database db) async {
  await db.execute('''
    CREATE TABLE friend_groups (
      id TEXT PRIMARY KEY, name TEXT NOT NULL UNIQUE COLLATE NOCASE
      CHECK(length(trim(name)) BETWEEN 1 AND 60)
    )
  ''');
  await db.execute('''
    CREATE TABLE group_members (
      group_id TEXT NOT NULL REFERENCES friend_groups(id) ON DELETE CASCADE,
      person_id TEXT NOT NULL REFERENCES people(id) CHECK(person_id != 'self'),
      PRIMARY KEY(group_id, person_id)
    )
  ''');
}

class PersonRecord {
  const PersonRecord({required this.id, required this.name});
  final String id;
  final String name;
}

class SettlementRecord {
  const SettlementRecord({
    required this.id,
    required this.personId,
    required this.amountPaise,
    required this.direction,
    required this.occurredAt,
  });
  final String id;
  final String personId;
  final int amountPaise;
  final String direction;
  final DateTime occurredAt;
}

class SplitBillRecord {
  const SplitBillRecord({
    required this.id,
    required this.transactionId,
    required this.totalPaise,
    required this.ownSharePaise,
    required this.payerId,
    required this.categoryId,
    required this.method,
    required this.occurredAt,
    this.note,
  });
  final String id;
  final String transactionId;
  final int totalPaise;
  final int ownSharePaise;
  final String payerId;
  final String categoryId;
  final String method;
  final DateTime occurredAt;
  final String? note;
}

class InsightsSnapshot {
  const InsightsSnapshot({
    required this.expenseEntries,
    required this.ratedEntries,
    required this.spentByCategory,
    required this.ratings,
    required this.regretReasons,
    required this.spentByRating,
  });
  final int expenseEntries;
  final int ratedEntries;
  final Map<String, int> spentByCategory;
  final Map<String, int> ratings;
  final Map<String, int> regretReasons;
  final Map<String, int> spentByRating;
  int get totalSpent =>
      spentByCategory.values.fold(0, (sum, value) => sum + value);
}

class RegretPattern {
  const RegretPattern(this.reason, this.count, this.amountPaise);
  final String reason;
  final int count;
  final int amountPaise;
}

class StudentDealRecord {
  const StudentDealRecord({
    required this.id,
    required this.categoryId,
    required this.vertical,
    required this.title,
    required this.summary,
    required this.sourceUrl,
    required this.checkedAt,
    required this.verification,
  });
  final String id;
  final String categoryId;
  final String vertical;
  final String title;
  final String summary;
  final String sourceUrl;
  final DateTime checkedAt;
  final String verification;

  factory StudentDealRecord.fromRow(Map<String, Object?> row) =>
      StudentDealRecord(
        id: row['id'] as String,
        categoryId: row['category_id'] as String,
        vertical: row['vertical'] as String,
        title: row['title'] as String,
        summary: row['summary'] as String,
        sourceUrl: row['source_url'] as String,
        checkedAt: DateTime.parse(row['checked_at'] as String),
        verification: row['verification'] as String,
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
      version: 10,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onUpgrade: (db, oldVersion, _) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE monthly_budgets (
              month_key TEXT PRIMARY KEY,
              amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
              updated_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 3) {
          final now = DateTime.now().toUtc().toIso8601String();
          await db.insert('accounts', {
            'id': 'external',
            'name': 'Paid by someone else',
            'kind': 'other',
            'created_at': now,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
          await db.insert('people', {
            'id': 'self',
            'name': 'You',
            'created_at': now,
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
        if (oldVersion < 4) {
          await db.execute('''
            CREATE TABLE app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 5) {
          var order = 6;
          for (final id in ['mess', 'hostel', 'fees']) {
            await db.insert('categories', {
              'id': id,
              'name': categories[id],
              'sort_order': order++,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
        if (oldVersion < 6) {
          await db.execute(_dealsTableSql);
          await db.execute(
            'CREATE INDEX deals_category_idx ON student_deals(category_id)',
          );
          await _seedStudentDeals(db);
        }
        if (oldVersion < 7) await _createGroups(db);
        if (oldVersion >= 6 && oldVersion < 8) await _seedStudentDeals(db);
        if (oldVersion < 9) await db.execute(_categoryBudgetsTableSql);
        if (oldVersion < 10) await db.execute(_goalsTableSql);
      },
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
        batch.execute('''
          CREATE TABLE monthly_budgets (
            month_key TEXT PRIMARY KEY,
            amount_paise INTEGER NOT NULL CHECK(amount_paise > 0),
            updated_at TEXT NOT NULL
          )
        ''');
        batch.execute('''
          CREATE TABLE app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        batch.execute(_dealsTableSql);
        batch.execute(_categoryBudgetsTableSql);
        batch.execute(_goalsTableSql);
        batch.execute(
          'CREATE INDEX deals_category_idx ON student_deals(category_id)',
        );
        batch.execute('CREATE INDEX tx_date_idx ON transactions(occurred_at)');
        batch.execute(
          'CREATE INDEX tx_category_idx ON transactions(category_id)',
        );
        await batch.commit(noResult: true);
        await db.insert('accounts', {
          'id': 'local',
          'name': 'My money',
          'kind': 'other',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        await db.insert('accounts', {
          'id': 'external',
          'name': 'Paid by someone else',
          'kind': 'other',
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
        await db.insert('people', {
          'id': 'self',
          'name': 'You',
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
        await _seedStudentDeals(db);
        await _createGroups(db);
      },
    );
    return _database!;
  }

  Future<List<StudentDealRecord>> studentDeals({String? categoryId}) async {
    final rows = await (await database).query(
      'student_deals',
      where: categoryId == null ? null : 'category_id = ?',
      whereArgs: categoryId == null ? null : [categoryId],
      orderBy: 'vertical, title',
    );
    return rows.map(StudentDealRecord.fromRow).toList();
  }

  Future<String?> setting(String key) async {
    if (key.isEmpty) throw ArgumentError.value(key, 'key');
    final rows = await (await database).query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> setSetting(String key, String value) async {
    if (key.isEmpty || key.length > 80 || value.length > 65536) {
      throw ArgumentError('Invalid setting');
    }
    await (await database).insert('app_settings', {
      'key': key,
      'value': value,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String> addExpense({
    required int amountPaise,
    required String categoryId,
    required String method,
    String? note,
    DateTime? occurredAt,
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
    final date = occurredAt?.toUtc().toIso8601String() ?? now;
    await db.insert('transactions', {
      'id': id,
      'kind': 'expense',
      'amount_paise': amountPaise,
      'account_id': 'local',
      'category_id': categoryId,
      'payment_method': method,
      'note': note?.trim().isEmpty == true ? null : note?.trim(),
      'occurred_at': date,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<String> addIncome({
    required int amountPaise,
    required String method,
    String? note,
    DateTime? occurredAt,
  }) async {
    if (amountPaise <= 0 ||
        !{'UPI', 'Card', 'Cash', 'Other'}.contains(method)) {
      throw ArgumentError('Invalid income');
    }
    final db = await database;
    final id = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert('transactions', {
      'id': id,
      'kind': 'income',
      'amount_paise': amountPaise,
      'account_id': 'local',
      'category_id': null,
      'payment_method': method,
      'note': note?.trim().isEmpty == true ? null : note?.trim(),
      'occurred_at': occurredAt?.toUtc().toIso8601String() ?? now,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<List<FriendGroup>> groups() async {
    final rows = await (await database).rawQuery('''
      SELECT g.id, g.name, m.person_id FROM friend_groups g
      JOIN group_members m ON m.group_id = g.id
      ORDER BY g.name COLLATE NOCASE, m.rowid
    ''');
    final groups = <String, FriendGroup>{};
    for (final row in rows) {
      final id = row['id'] as String;
      groups
          .putIfAbsent(id, () => FriendGroup(id, row['name'] as String, []))
          .members
          .add(row['person_id'] as String);
    }
    return groups.values.toList();
  }

  Future<String> saveGroup(
    String name,
    List<String> members, {
    String? id,
  }) async {
    final label = name.trim();
    final people = members.toSet();
    if (label.isEmpty ||
        label.length > 60 ||
        people.isEmpty ||
        people.contains('self')) {
      throw ArgumentError('Choose a group name and at least one friend.');
    }
    final key = id ?? _uuid.v4();
    await (await database).transaction((txn) async {
      if (id == null) {
        await txn.insert('friend_groups', {'id': key, 'name': label});
      } else {
        final count = await txn.update(
          'friend_groups',
          {'name': label},
          where: 'id = ?',
          whereArgs: [key],
        );
        if (count != 1) throw StateError('Group no longer exists.');
        await txn.delete(
          'group_members',
          where: 'group_id = ?',
          whereArgs: [key],
        );
      }
      final batch = txn.batch();
      for (final member in people) {
        batch.insert('group_members', {'group_id': key, 'person_id': member});
      }
      await batch.commit(noResult: true);
    });
    return key;
  }

  Future<void> removeGroup(String id) async {
    await (await database).delete(
      'friend_groups',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<PersonRecord> addPerson(String name) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty || cleanName.length > 80) {
      throw ArgumentError('Enter a name under 80 characters');
    }
    final person = PersonRecord(id: _uuid.v4(), name: cleanName);
    final db = await database;
    await db.insert('people', {
      'id': person.id,
      'name': person.name,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
    return person;
  }

  Future<List<PersonRecord>> people() async {
    final db = await database;
    final rows = await db.query(
      'people',
      columns: ['id', 'name'],
      where: 'id != ?',
      whereArgs: ['self'],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows
        .map(
          (row) => PersonRecord(
            id: row['id'] as String,
            name: row['name'] as String,
          ),
        )
        .toList();
  }

  /// Stores a bill, payer, and every share atomically. The source transaction
  /// records who actually paid; monthly spending uses only the self share.
  Future<String> addSplitBill({
    required int totalPaise,
    required String categoryId,
    required String method,
    required String payerId,
    required Map<String, int> shares,
    String? note,
    DateTime? occurredAt,
  }) async {
    validateShares(totalPaise: totalPaise, payerId: payerId, shares: shares);
    if (!categories.containsKey(categoryId) ||
        !{'UPI', 'Card', 'Cash', 'Other'}.contains(method)) {
      throw ArgumentError('Invalid split category or payment method');
    }
    final db = await database;
    final billId = _uuid.v4();
    final transactionId = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      final ids = shares.keys.toList();
      final known = (await txn.query(
        'people',
        columns: ['id'],
      )).map((row) => row['id'] as String).toSet();
      if (ids.any((id) => !known.contains(id))) {
        throw ArgumentError('A split participant was not found');
      }
      await txn.insert('transactions', {
        'id': transactionId,
        'kind': 'expense',
        'amount_paise': totalPaise,
        'account_id': payerId == 'self' ? 'local' : 'external',
        'category_id': categoryId,
        'payment_method': method,
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
        'occurred_at': occurredAt?.toUtc().toIso8601String() ?? now,
        'created_at': now,
        'updated_at': now,
      });
      await txn.insert('split_bills', {
        'id': billId,
        'transaction_id': transactionId,
        'paid_by_person_id': payerId,
        'created_at': now,
      });
      final batch = txn.batch();
      for (final entry in shares.entries) {
        batch.insert('split_shares', {
          'bill_id': billId,
          'person_id': entry.key,
          'amount_paise': entry.value,
        });
      }
      await batch.commit(noResult: true);
    });
    return billId;
  }

  Future<List<SplitBillRecord>> splitBills({int? limit}) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT b.id, b.transaction_id, b.paid_by_person_id,
             t.amount_paise, t.category_id, t.payment_method, t.note, t.occurred_at,
             s.amount_paise AS own_share_paise
      FROM split_bills b
      JOIN transactions t ON t.id = b.transaction_id
      JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.deleted_at IS NULL
      ORDER BY t.occurred_at DESC, t.created_at DESC
      LIMIT ?
    ''',
      [limit ?? -1],
    );
    return rows
        .map(
          (row) => SplitBillRecord(
            id: row['id'] as String,
            transactionId: row['transaction_id'] as String,
            totalPaise: row['amount_paise'] as int,
            ownSharePaise: row['own_share_paise'] as int,
            payerId: row['paid_by_person_id'] as String? ?? 'self',
            categoryId: row['category_id'] as String,
            method: row['payment_method'] as String,
            note: row['note'] as String?,
            occurredAt: DateTime.parse(row['occurred_at'] as String).toLocal(),
          ),
        )
        .toList();
  }

  Future<Map<String, int>> splitShares(String billId) async {
    final db = await database;
    final rows = await db.query(
      'split_shares',
      columns: ['person_id', 'amount_paise'],
      where: 'bill_id = ?',
      whereArgs: [billId],
      orderBy: 'rowid',
    );
    return {
      for (final row in rows)
        row['person_id'] as String: row['amount_paise'] as int,
    };
  }

  /// Updates the source transaction and all participant shares in one write.
  Future<void> updateSplitBill({
    required String billId,
    required int totalPaise,
    required String categoryId,
    required String method,
    required String payerId,
    required Map<String, int> shares,
    String? note,
    DateTime? occurredAt,
  }) async {
    validateShares(totalPaise: totalPaise, payerId: payerId, shares: shares);
    if (!categories.containsKey(categoryId) ||
        !{'UPI', 'Card', 'Cash', 'Other'}.contains(method)) {
      throw ArgumentError('Invalid split category or payment method');
    }
    final db = await database;
    await db.transaction((txn) async {
      final bills = await txn.rawQuery(
        '''
        SELECT b.transaction_id FROM split_bills b
        JOIN transactions t ON t.id = b.transaction_id
        WHERE b.id = ? AND t.deleted_at IS NULL
      ''',
        [billId],
      );
      if (bills.isEmpty) throw StateError('Split bill not found');
      final known = (await txn.query(
        'people',
        columns: ['id'],
      )).map((row) => row['id'] as String).toSet();
      if (shares.keys.any((id) => !known.contains(id))) {
        throw ArgumentError('A split participant was not found');
      }
      final transactionId = bills.single['transaction_id'] as String;
      final now = DateTime.now().toUtc().toIso8601String();
      await txn.update(
        'transactions',
        {
          'amount_paise': totalPaise,
          'account_id': payerId == 'self' ? 'local' : 'external',
          'category_id': categoryId,
          'payment_method': method,
          'note': note?.trim().isEmpty == true ? null : note?.trim(),
          if (occurredAt != null)
            'occurred_at': occurredAt.toUtc().toIso8601String(),
          'updated_at': now,
        },
        where: 'id = ?',
        whereArgs: [transactionId],
      );
      await txn.update(
        'split_bills',
        {'paid_by_person_id': payerId},
        where: 'id = ?',
        whereArgs: [billId],
      );
      await txn.delete(
        'split_shares',
        where: 'bill_id = ?',
        whereArgs: [billId],
      );
      final batch = txn.batch();
      for (final entry in shares.entries) {
        batch.insert('split_shares', {
          'bill_id': billId,
          'person_id': entry.key,
          'amount_paise': entry.value,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  /// Positive means they owe you; negative means you owe them.
  Future<Map<String, int>> friendBalances() async {
    final db = await database;
    final balances = <String, int>{};
    final rows = await db.rawQuery('''
      SELECT COALESCE(b.paid_by_person_id, 'self') AS payer_id,
             s.person_id, s.amount_paise
      FROM split_bills b
      JOIN transactions t ON t.id = b.transaction_id
      JOIN split_shares s ON s.bill_id = b.id
      WHERE t.deleted_at IS NULL
    ''');
    for (final row in rows) {
      final payer = row['payer_id'] as String;
      final person = row['person_id'] as String;
      final share = row['amount_paise'] as int;
      if (payer == 'self' && person != 'self') {
        balances.update(
          person,
          (value) => value + share,
          ifAbsent: () => share,
        );
      } else if (payer != 'self' && person == 'self') {
        balances.update(
          payer,
          (value) => value - share,
          ifAbsent: () => -share,
        );
      }
    }
    final settlements = await db.query(
      'settlements',
      columns: ['person_id', 'amount_paise', 'direction'],
    );
    for (final row in settlements) {
      final person = row['person_id'] as String;
      final amount = row['amount_paise'] as int;
      final delta = row['direction'] == 'received' ? -amount : amount;
      balances.update(person, (value) => value + delta, ifAbsent: () => delta);
    }
    return balances;
  }

  Future<void> addSettlement({
    required String personId,
    required int amountPaise,
    required String direction,
  }) async {
    if (personId == 'self' ||
        amountPaise <= 0 ||
        !{'received', 'paid'}.contains(direction)) {
      throw ArgumentError('Invalid settlement');
    }
    final db = await database;
    await db.insert('settlements', {
      'id': _uuid.v4(),
      'person_id': personId,
      'amount_paise': amountPaise,
      'direction': direction,
      'occurred_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<List<SettlementRecord>> settlementHistory({int? limit}) async {
    final rows = await (await database).query(
      'settlements',
      orderBy: 'occurred_at DESC, rowid DESC',
      limit: limit,
    );
    return rows
        .map(
          (row) => SettlementRecord(
            id: row['id'] as String,
            personId: row['person_id'] as String,
            amountPaise: row['amount_paise'] as int,
            direction: row['direction'] as String,
            occurredAt: DateTime.parse(row['occurred_at'] as String).toLocal(),
          ),
        )
        .toList();
  }

  Future<void> deleteSettlement(String id) async {
    final deleted = await (await database).delete(
      'settlements',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (deleted != 1) throw StateError('Settlement not found');
  }

  Future<void> restoreSettlement(SettlementRecord settlement) async {
    if (settlement.personId == 'self' ||
        settlement.amountPaise <= 0 ||
        !{'received', 'paid'}.contains(settlement.direction)) {
      throw ArgumentError('Invalid settlement');
    }
    await (await database).insert('settlements', {
      'id': settlement.id,
      'person_id': settlement.personId,
      'amount_paise': settlement.amountPaise,
      'direction': settlement.direction,
      'occurred_at': settlement.occurredAt.toUtc().toIso8601String(),
    });
  }

  Future<void> updateExpense({
    required String id,
    required int amountPaise,
    required String categoryId,
    required String method,
    String? note,
    DateTime? occurredAt,
  }) async {
    if (amountPaise <= 0 ||
        !categories.containsKey(categoryId) ||
        !{'UPI', 'Card', 'Cash', 'Other'}.contains(method)) {
      throw ArgumentError('Invalid expense');
    }
    final db = await database;
    final linkedBill = await db.query(
      'split_bills',
      columns: ['id'],
      where: 'transaction_id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (linkedBill.isNotEmpty) {
      throw StateError('Edit the split bill and its shares together');
    }
    final changed = await db.update(
      'transactions',
      {
        'amount_paise': amountPaise,
        'category_id': categoryId,
        'payment_method': method,
        'note': note?.trim().isEmpty == true ? null : note?.trim(),
        if (occurredAt != null)
          'occurred_at': occurredAt.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND kind = ? AND deleted_at IS NULL',
      whereArgs: [id, 'expense'],
    );
    if (changed != 1) throw StateError('Expense not found');
  }

  Future<void> deleteExpense(String id) async {
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    final changed = await db.update(
      'transactions',
      {'deleted_at': now, 'updated_at': now},
      where: 'id = ? AND kind = ? AND deleted_at IS NULL',
      whereArgs: [id, 'expense'],
    );
    if (changed != 1) throw StateError('Expense not found');
  }

  Future<void> restoreExpense(String id) async {
    final db = await database;
    final changed = await db.update(
      'transactions',
      {
        'deleted_at': null,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ? AND kind = ? AND deleted_at IS NOT NULL',
      whereArgs: [id, 'expense'],
    );
    if (changed != 1) throw StateError('Deleted expense not found');
  }

  Future<void> rateExpense(
    String id,
    String rating, {
    String? reasonTag,
  }) async {
    if (!{'worth', 'neutral', 'regret'}.contains(rating)) {
      throw ArgumentError('Invalid rating');
    }
    final db = await database;
    await db.insert('reflections', {
      'transaction_id': id,
      'rating': rating,
      'reason_tag': reasonTag,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> updateIncome(
    String id,
    int amount,
    String method,
    String note, {
    DateTime? occurredAt,
  }) async {
    if (amount <= 0 || !{'UPI', 'Card', 'Cash', 'Other'}.contains(method)) {
      throw ArgumentError('Invalid income');
    }
    final count = await (await database).update(
      'transactions',
      {
        'amount_paise': amount,
        'payment_method': method,
        'note': note.trim().isEmpty ? null : note.trim(),
        if (occurredAt != null)
          'occurred_at': occurredAt.toUtc().toIso8601String(),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: "id = ? AND kind = 'income' AND deleted_at IS NULL",
      whereArgs: [id],
    );
    if (count != 1) throw StateError('Income not found');
  }

  Future<void> setIncomeDeleted(String id, bool deleted) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final count = await (await database).update(
      'transactions',
      {'deleted_at': deleted ? now : null, 'updated_at': now},
      where: "id = ? AND kind = 'income'",
      whereArgs: [id],
    );
    if (count != 1) throw StateError('Income not found');
  }

  Future<List<ActivityEntry>> activity({
    String search = '',
    String filter = 'all',
    DateTime? month,
    int offset = 0,
    int limit = 50,
  }) async {
    final rows = await (await database).rawQuery(
      '''
      SELECT t.*, c.name AS category_name, r.rating, r.reason_tag, b.id AS split_bill_id,
             s.amount_paise AS own_share_paise
      FROM transactions t
      LEFT JOIN categories c ON c.id = t.category_id
      LEFT JOIN reflections r ON r.transaction_id = t.id
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.deleted_at IS NULL AND t.kind IN ('expense','income')
      AND (? = 'all' OR t.kind = ? OR (? = 'split' AND b.id IS NOT NULL)
        OR (? = 'regret' AND r.rating = 'regret'))
      AND instr(lower(coalesce(t.note,'') || ' ' || coalesce(c.name,'') || ' ' ||
        t.payment_method || ' ' || coalesce(r.reason_tag,'')),lower(?)) > 0
      AND (? IS NULL OR (t.occurred_at >= ? AND t.occurred_at < ?))
      ORDER BY t.occurred_at DESC, t.id DESC LIMIT ? OFFSET ?
    ''',
      [
        filter,
        filter,
        filter,
        filter,
        search.trim(),
        month?.toIso8601String(),
        month == null
            ? null
            : DateTime(month.year, month.month).toUtc().toIso8601String(),
        month == null
            ? null
            : DateTime(month.year, month.month + 1).toUtc().toIso8601String(),
        limit,
        offset,
      ],
    );
    return rows.map(ActivityEntry.fromRow).toList();
  }

  Future<List<ExpenseRecord>> expenses({int limit = 100}) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT t.*, r.rating, r.reason_tag, b.id AS split_bill_id,
             s.amount_paise AS own_share_paise
      FROM transactions t
      LEFT JOIN reflections r ON r.transaction_id = t.id
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
      ORDER BY t.occurred_at DESC, t.created_at DESC LIMIT ?
    ''',
      [limit],
    );
    return rows.map(ExpenseRecord.fromRow).toList();
  }

  Future<int> monthSpent(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month).toUtc().toIso8601String();
    final end = DateTime(month.year, month.month + 1).toUtc().toIso8601String();
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(
        CASE WHEN b.id IS NULL THEN t.amount_paise
             ELSE COALESCE(s.amount_paise, 0) END
      ), 0) AS total
      FROM transactions t
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
    ''',
      [start, end],
    );
    return rows.first['total'] as int;
  }

  Future<Map<String, int>> monthSpentByCategory(DateTime month) async {
    final start = DateTime(month.year, month.month).toUtc().toIso8601String();
    final end = DateTime(month.year, month.month + 1).toUtc().toIso8601String();
    final rows = await (await database).rawQuery(
      '''
      SELECT t.category_id,
             COALESCE(SUM(CASE WHEN b.id IS NULL THEN t.amount_paise
                               ELSE COALESCE(s.amount_paise, 0) END), 0) AS total
      FROM transactions t
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
      GROUP BY t.category_id
    ''',
      [start, end],
    );
    return {
      for (final row in rows) row['category_id'] as String: row['total'] as int,
    };
  }

  /// Personal expense totals by local calendar day, oldest first.
  Future<List<int>> spendingLast7Days(DateTime today) async {
    final first = DateTime(today.year, today.month, today.day - 6);
    final after = DateTime(today.year, today.month, today.day + 1);
    final rows = await (await database).rawQuery(
      '''
      SELECT t.occurred_at,
             CASE WHEN b.id IS NULL THEN t.amount_paise
                  ELSE COALESCE(s.amount_paise, 0) END AS personal_paise
      FROM transactions t
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
    ''',
      [first.toUtc().toIso8601String(), after.toUtc().toIso8601String()],
    );
    final totals = List<int>.filled(7, 0);
    final anchor = DateTime.utc(first.year, first.month, first.day);
    for (final row in rows) {
      final local = DateTime.parse(row['occurred_at'] as String).toLocal();
      final index = DateTime.utc(
        local.year,
        local.month,
        local.day,
      ).difference(anchor).inDays;
      if (index >= 0 && index < 7) {
        totals[index] += row['personal_paise'] as int;
      }
    }
    return totals;
  }

  Future<int> monthIncome(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month).toUtc().toIso8601String();
    final end = DateTime(month.year, month.month + 1).toUtc().toIso8601String();
    final rows = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount_paise), 0) AS total FROM transactions
      WHERE kind = 'income' AND deleted_at IS NULL
        AND occurred_at >= ? AND occurred_at < ?
    ''',
      [start, end],
    );
    return rows.first['total'] as int;
  }

  Future<InsightsSnapshot> insightsForMonth(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month).toUtc().toIso8601String();
    final end = DateTime(month.year, month.month + 1).toUtc().toIso8601String();
    final categoryRows = await db.rawQuery(
      '''
      SELECT t.category_id,
             COUNT(*) AS entry_count,
             COALESCE(SUM(
               CASE WHEN b.id IS NULL THEN t.amount_paise
                    ELSE COALESCE(s.amount_paise, 0) END
             ), 0) AS spent_paise
      FROM transactions t
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
      GROUP BY t.category_id
    ''',
      [start, end],
    );
    final ratingRows = await db.rawQuery(
      '''
      SELECT r.rating, COUNT(*) AS entry_count,
             SUM(CASE WHEN b.id IS NULL THEN t.amount_paise
                      ELSE COALESCE(s.amount_paise, 0) END) AS spent_paise
      FROM reflections r
      JOIN transactions t ON t.id = r.transaction_id
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
      GROUP BY r.rating
    ''',
      [start, end],
    );
    final reasonRows = await db.rawQuery(
      '''
      SELECT r.reason_tag, COUNT(*) AS entry_count
      FROM reflections r
      JOIN transactions t ON t.id = r.transaction_id
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
        AND r.rating = 'regret' AND r.reason_tag IS NOT NULL
      GROUP BY r.reason_tag
      ORDER BY entry_count DESC, r.reason_tag
    ''',
      [start, end],
    );
    return InsightsSnapshot(
      expenseEntries: categoryRows.fold<int>(
        0,
        (sum, row) => sum + (row['entry_count'] as int),
      ),
      ratedEntries: ratingRows.fold<int>(
        0,
        (sum, row) => sum + (row['entry_count'] as int),
      ),
      spentByCategory: {
        for (final row in categoryRows)
          row['category_id'] as String: row['spent_paise'] as int,
      },
      ratings: {
        for (final row in ratingRows)
          row['rating'] as String: row['entry_count'] as int,
      },
      spentByRating: {
        for (final row in ratingRows)
          row['rating'] as String: row['spent_paise'] as int,
      },
      regretReasons: {
        for (final row in reasonRows)
          row['reason_tag'] as String: row['entry_count'] as int,
      },
    );
  }

  /// Repeated explicit regret ratings in the selected month and preceding two.
  Future<List<RegretPattern>> regretPatterns(DateTime month) async {
    final start = DateTime(
      month.year,
      month.month - 2,
    ).toUtc().toIso8601String();
    final end = DateTime(month.year, month.month + 1).toUtc().toIso8601String();
    final rows = await (await database).rawQuery(
      '''
      SELECT r.reason_tag AS reason, COUNT(*) AS count,
        SUM(CASE WHEN b.id IS NULL THEN t.amount_paise
                 ELSE COALESCE(s.amount_paise, 0) END) AS amount
      FROM reflections r
      JOIN transactions t ON t.id = r.transaction_id
      LEFT JOIN split_bills b ON b.transaction_id = t.id
      LEFT JOIN split_shares s ON s.bill_id = b.id AND s.person_id = 'self'
      WHERE t.kind = 'expense' AND t.deleted_at IS NULL
        AND r.rating = 'regret' AND r.reason_tag IS NOT NULL
        AND t.occurred_at >= ? AND t.occurred_at < ?
      GROUP BY r.reason_tag HAVING COUNT(*) >= 2
      ORDER BY count DESC, amount DESC, reason
    ''',
      [start, end],
    );
    return rows
        .map(
          (r) => RegretPattern(
            r['reason'] as String,
            r['count'] as int,
            r['amount'] as int,
          ),
        )
        .toList();
  }

  String _monthKey(DateTime month) =>
      '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';

  Future<int?> monthlyBudget(DateTime month) async {
    final db = await database;
    final rows = await db.query(
      'monthly_budgets',
      columns: ['amount_paise'],
      where: 'month_key = ?',
      whereArgs: [_monthKey(month)],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['amount_paise'] as int;
  }

  Future<void> setMonthlyBudget(DateTime month, int amountPaise) async {
    if (amountPaise <= 0) throw ArgumentError('Budget must be positive');
    final db = await database;
    await db.insert('monthly_budgets', {
      'month_key': _monthKey(month),
      'amount_paise': amountPaise,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearMonthlyBudget(DateTime month) async {
    await (await database).delete(
      'monthly_budgets',
      where: 'month_key = ?',
      whereArgs: [_monthKey(month)],
    );
  }

  Future<Map<String, int>> categoryBudgets(DateTime month) async {
    final rows = await (await database).query(
      'category_budgets',
      columns: ['category_id', 'amount_paise'],
      where: 'month_key = ?',
      whereArgs: [_monthKey(month)],
    );
    return {
      for (final row in rows)
        row['category_id'] as String: row['amount_paise'] as int,
    };
  }

  Future<void> setCategoryBudget(
    DateTime month,
    String categoryId,
    int amountPaise,
  ) async {
    if (!categories.containsKey(categoryId) ||
        amountPaise <= 0 ||
        amountPaise > 99999999999) {
      throw ArgumentError('Choose a category and positive limit.');
    }
    await (await database).insert('category_budgets', {
      'month_key': _monthKey(month),
      'category_id': categoryId,
      'amount_paise': amountPaise,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> clearCategoryBudget(DateTime month, String categoryId) async {
    if (!categories.containsKey(categoryId)) {
      throw ArgumentError('Unknown category.');
    }
    await (await database).delete(
      'category_budgets',
      where: 'month_key = ? AND category_id = ?',
      whereArgs: [_monthKey(month), categoryId],
    );
  }

  Future<List<SavingsGoal>> savingsGoals() async {
    final rows = await (await database).query(
      'savings_goals',
      orderBy: 'updated_at DESC, id DESC',
    );
    return rows.map(SavingsGoal.fromRow).toList();
  }

  Future<String> saveSavingsGoal({
    String? id,
    required String name,
    required int targetPaise,
  }) async {
    final cleaned = name.trim();
    if (cleaned.isEmpty ||
        cleaned.length > 60 ||
        targetPaise <= 0 ||
        targetPaise > 99999999999) {
      throw ArgumentError('Enter a goal name and positive target.');
    }
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    if (id != null) {
      final changed = await db.update(
        'savings_goals',
        {'name': cleaned, 'target_paise': targetPaise, 'updated_at': now},
        where: 'id = ?',
        whereArgs: [id],
      );
      if (changed != 1) throw StateError('Goal not found.');
      return id;
    }
    final newId = _uuid.v4();
    await db.insert('savings_goals', {
      'id': newId,
      'name': cleaned,
      'target_paise': targetPaise,
      'saved_paise': 0,
      'created_at': now,
      'updated_at': now,
    });
    return newId;
  }

  Future<void> setSavingsGoalProgress(String id, int savedPaise) async {
    if (savedPaise < 0 || savedPaise > 99999999999) {
      throw ArgumentError('Progress must be zero or more.');
    }
    final changed = await (await database).update(
      'savings_goals',
      {
        'saved_paise': savedPaise,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed != 1) throw StateError('Goal not found.');
  }

  Future<void> deleteSavingsGoal(String id) async {
    await (await database).delete(
      'savings_goals',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
