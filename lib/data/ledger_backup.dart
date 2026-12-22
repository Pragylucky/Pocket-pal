import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'ledger_database.dart';

class BackupSummary {
  const BackupSummary({
    required this.expenses,
    required this.income,
    required this.splits,
  });
  final int expenses;
  final int income;
  final int splits;
}

/// A portable snapshot of the complete local ledger. It is not encrypted.
class LedgerBackup {
  LedgerBackup._();

  static const maxBytes = 20 * 1024 * 1024;
  static const _format = 'pocket-pal-ledger';
  static const _version = 2;
  static const _tables = [
    'accounts',
    'categories',
    'people',
    'friend_groups',
    'group_members',
    'transactions',
    'reflections',
    'split_bills',
    'split_shares',
    'settlements',
    'monthly_budgets',
    'app_settings',
  ];
  static const _columns = <String, Set<String>>{
    'accounts': {'id', 'name', 'kind', 'created_at'},
    'categories': {'id', 'name', 'sort_order'},
    'friend_groups': {'id', 'name'},
    'group_members': {'group_id', 'person_id'},
    'people': {'id', 'name', 'created_at'},
    'transactions': {
      'id',
      'kind',
      'amount_paise',
      'account_id',
      'category_id',
      'payment_method',
      'note',
      'occurred_at',
      'created_at',
      'updated_at',
      'deleted_at',
    },
    'reflections': {'transaction_id', 'rating', 'reason_tag', 'updated_at'},
    'split_bills': {'id', 'transaction_id', 'paid_by_person_id', 'created_at'},
    'split_shares': {'bill_id', 'person_id', 'amount_paise'},
    'settlements': {
      'id',
      'person_id',
      'amount_paise',
      'direction',
      'occurred_at',
    },
    'monthly_budgets': {'month_key', 'amount_paise', 'updated_at'},
    'app_settings': {'key', 'value', 'updated_at'},
  };

  static Future<String> exportJson() async {
    final database = await LedgerDatabase.instance.database;
    final rows = await database.transaction((transaction) async {
      final result = <String, List<Map<String, Object?>>>{};
      for (final table in _tables) {
        result[table] = await transaction.query(table);
      }
      return result;
    });
    final source = jsonEncode({
      'format': _format,
      'version': _version,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'tables': rows,
    });
    if (utf8.encode(source).length > maxBytes) {
      throw const FormatException('Backup exceeds the 20 MB limit.');
    }
    return source;
  }

  static BackupSummary inspect(String source) {
    final tables = _parse(source);
    final transactions = tables['transactions']!;
    return BackupSummary(
      expenses: transactions
          .where((row) => row['kind'] == 'expense' && row['deleted_at'] == null)
          .length,
      income: transactions
          .where((row) => row['kind'] == 'income' && row['deleted_at'] == null)
          .length,
      splits: tables['split_bills']!.length,
    );
  }

  static Future<void> restoreJson(String source) async {
    final tables = _parse(source);
    final database = await LedgerDatabase.instance.database;
    await database.transaction((transaction) async {
      for (final table in _tables.reversed) {
        await transaction.delete(table);
      }
      for (final table in _tables) {
        for (final row in tables[table]!) {
          await transaction.insert(
            table,
            row,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
      var sortOrder = 0;
      for (final category in categories.entries) {
        await transaction.insert('categories', {
          'id': category.key,
          'name': category.value,
          'sort_order': sortOrder++,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      final integrity = await transaction.rawQuery('PRAGMA foreign_key_check');
      if (integrity.isNotEmpty) {
        throw const FormatException('Backup contains broken relationships.');
      }
    });
  }

  static Map<String, List<Map<String, Object?>>> _parse(String source) {
    if (utf8.encode(source).length > maxBytes) {
      throw const FormatException('Backup exceeds the 20 MB limit.');
    }
    final data = jsonDecode(source);
    if (data is! Map<String, dynamic> ||
        data['format'] != _format ||
        !{1, _version}.contains(data['version']) ||
        data['tables'] is! Map<String, dynamic>) {
      throw const FormatException('Not a supported Pocket Pal backup.');
    }
    final rawTables = data['tables'] as Map<String, dynamic>;
    if (data['version'] == 1) {
      if (rawTables.containsKey('friend_groups') ||
          rawTables.containsKey('group_members')) {
        throw const FormatException('Unexpected group data in version 1.');
      }
      rawTables['friend_groups'] = [];
      rawTables['group_members'] = [];
    }
    if (rawTables.keys.toSet().difference(_tables.toSet()).isNotEmpty ||
        _tables.toSet().difference(rawTables.keys.toSet()).isNotEmpty) {
      throw const FormatException('Backup tables are incomplete.');
    }
    final parsed = <String, List<Map<String, Object?>>>{};
    for (final table in _tables) {
      final rawRows = rawTables[table];
      if (rawRows is! List) {
        throw const FormatException('Invalid backup table.');
      }
      parsed[table] = [
        for (final row in rawRows)
          if (row is Map<String, dynamic> &&
              row.keys.toSet().containsAll(_columns[table]!) &&
              _columns[table]!.containsAll(row.keys))
            row.map((key, value) => MapEntry(key, value))
          else
            throw const FormatException('Invalid backup row.'),
      ];
    }
    final people = parsed['people']!.map((row) => row['id']).toSet();
    final accounts = parsed['accounts']!.map((row) => row['id']).toSet();
    if (!people.contains('self') ||
        !accounts.containsAll(['local', 'external'])) {
      throw const FormatException('Missing default ledger records.');
    }
    final expenses = {
      for (final row in parsed['transactions']!)
        if (row['kind'] == 'expense') row['id']: row['amount_paise'],
    };
    final shares = <Object?, Map<Object?, int>>{};
    for (final row in parsed['split_shares']!) {
      final value = row['amount_paise'];
      if (value is! int || value < 0) {
        throw const FormatException('Invalid share.');
      }
      (shares[row['bill_id']] ??= {})[row['person_id']] = value;
    }
    for (final bill in parsed['split_bills']!) {
      final parts = shares[bill['id']];
      if (parts == null ||
          !parts.containsKey('self') ||
          !parts.containsKey(bill['paid_by_person_id'] ?? 'self') ||
          parts.values.fold<int>(0, (sum, v) => sum + v) !=
              expenses[bill['transaction_id']]) {
        throw const FormatException('Shared bill amounts do not match.');
      }
    }
    return parsed;
  }
}
