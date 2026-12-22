import 'dart:convert';

import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import 'ledger_database.dart';
import 'money.dart';

typedef CsvEntry = ({
  String date,
  String kind,
  int amount,
  String? category,
  String method,
  String note,
});

class CsvImport {
  CsvImport._(this.entries, this.skipped);
  final List<CsvEntry> entries;
  final int skipped;
  static const maxBytes = 1024 * 1024;
  static const template = 'date,kind,amount,category,method,note';

  static Future<CsvImport> preview(String source) async {
    if (utf8.encode(source).length > maxBytes) {
      throw const FormatException('Use a CSV smaller than 1 MB.');
    }
    final lines = const LineSplitter().convert(
      source.replaceFirst(RegExp(r'^\uFEFF'), ''),
    );
    if (lines.isEmpty || lines.first.trim().toLowerCase() != template) {
      throw const FormatException('The first row must be $template');
    }
    final rows = <CsvEntry>[];
    for (var i = 1; i < lines.length; i++) {
      if (lines[i].trim().isEmpty) continue;
      final row = _fields(lines[i], i + 1);
      final date = DateTime.tryParse(row[0]);
      final amount = parsePaise(row[2]);
      final kind = row[1].toLowerCase();
      final category = row[3].toLowerCase();
      if (date == null ||
          date.year < 1900 ||
          date.toIso8601String().split('T').first != row[0] ||
          date.isAfter(DateTime.now()) ||
          amount == null ||
          !{'UPI', 'Card', 'Cash', 'Other'}.contains(row[4]) ||
          !{'expense', 'income'}.contains(kind) ||
          (kind == 'expense'
              ? !categories.containsKey(category)
              : category.isNotEmpty) ||
          row[5].length > 120) {
        throw FormatException(
          'Check the date, amount, category, method or note on line ${i + 1}.',
        );
      }
      rows.add((
        date: row[0],
        kind: kind,
        amount: amount,
        category: kind == 'income' ? null : category,
        method: row[4],
        note: row[5],
      ));
      if (rows.length > 5000) {
        throw const FormatException('Use up to 5,000 entries per file.');
      }
    }
    if (rows.isEmpty) throw const FormatException('No entries to import.');
    final known = await _known(await LedgerDatabase.instance.database);
    final entries = rows.where(known.add).toList();
    return CsvImport._(
      List.unmodifiable(entries),
      rows.length - entries.length,
    );
  }

  // One physical line per entry. Quoted fields use doubled quotes for escapes.
  static List<String> _fields(String line, int number) {
    final fields = <String>[];
    final field = RegExp(r'(?:"((?:[^"]|"")*)"|([^",]*))(?:,|$)');
    var start = 0;
    while (fields.length < 6) {
      final match = field.matchAsPrefix(line, start);
      if (match == null) break;
      fields.add((match[1]?.replaceAll('""', '"') ?? match[2]!).trim());
      if (!match[0]!.endsWith(',')) {
        if (fields.length == 6) return fields;
        break;
      }
      start = match.end;
    }
    throw FormatException('Expected six CSV fields on line $number.');
  }

  static Future<Set<CsvEntry>> _known(DatabaseExecutor db) async {
    final rows = await db.rawQuery('''
      SELECT t.occurred_at,t.kind,t.amount_paise,t.category_id,t.payment_method,t.note
      FROM transactions t LEFT JOIN split_bills b ON b.transaction_id=t.id
      WHERE t.deleted_at IS NULL AND b.id IS NULL
    ''');
    return {
      for (final row in rows)
        (
          date: DateTime.parse(row['occurred_at'] as String)
              .toLocal()
              .toIso8601String()
              .split('T')
              .first,
          kind: row['kind'] as String,
          amount: row['amount_paise'] as int,
          category: row['category_id'] as String?,
          method: row['payment_method'] as String,
          note: (row['note'] as String? ?? '').trim(),
        ),
    };
  }

  Future<void> save() async {
    final db = await LedgerDatabase.instance.database;
    await db.transaction((txn) async {
      final known = await _known(txn);
      if (entries.any(known.contains)) {
        throw const FormatException(
          'The ledger changed. Preview the file again.',
        );
      }
      final now = DateTime.now().toUtc().toIso8601String();
      final batch = txn.batch();
      for (final row in entries) {
        batch.insert('transactions', {
          'id': const Uuid().v4(),
          'kind': row.kind,
          'amount_paise': row.amount,
          'account_id': 'local',
          'category_id': row.category,
          'payment_method': row.method,
          'note': row.note.isEmpty ? null : row.note,
          'occurred_at': DateTime.parse(row.date).toUtc().toIso8601String(),
          'created_at': now,
          'updated_at': now,
        });
      }
      await batch.commit(noResult: true);
    });
  }
}
