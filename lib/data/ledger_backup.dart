import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'ledger_database.dart';

class BackupSummary {
  const BackupSummary({
    required this.expenses,
    required this.income,
    required this.splits,
    required this.groups,
    required this.categoryLimits,
    required this.goals,
  });
  final int expenses;
  final int income;
  final int splits;
  final int groups;
  final int categoryLimits;
  final int goals;
}

/// A portable snapshot of the complete local ledger. It is not encrypted.
class LedgerBackup {
  LedgerBackup._();

  static const maxBytes = 20 * 1024 * 1024;
  static const _format = 'pocket-pal-ledger';
  static const _version = 4;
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
    'category_budgets',
    'savings_goals',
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
    'category_budgets': {
      'month_key',
      'category_id',
      'amount_paise',
      'updated_at',
    },
    'savings_goals': {
      'id',
      'name',
      'target_paise',
      'saved_paise',
      'created_at',
      'updated_at',
    },
    'app_settings': {'key', 'value', 'updated_at'},
  };

  static Future<String> exportJson() async {
    final database = await LedgerDatabase.instance.database;
    final rows = await database.transaction((transaction) async {
      final result = <String, List<Map<String, Object?>>>{};
      for (final table in _tables) {
        // Undo tombstones and their dependent rows stay on this device.
        final where = switch (table) {
          'transactions' => 'deleted_at IS NULL',
          'reflections' || 'split_bills' => 'transaction_id IN (SELECT id FROM transactions WHERE deleted_at IS NULL)',
          'split_shares' => 'bill_id IN (SELECT b.id FROM split_bills b JOIN transactions t ON t.id=b.transaction_id WHERE t.deleted_at IS NULL)',
          _ => null,
        };
        result[table] = await transaction.query(table, where: where);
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
    final active = transactions
        .where((row) => row['deleted_at'] == null)
        .map((row) => row['id'])
        .toSet();
    return BackupSummary(
      expenses: transactions
          .where((row) => row['kind'] == 'expense' && row['deleted_at'] == null)
          .length,
      income: transactions
          .where((row) => row['kind'] == 'income' && row['deleted_at'] == null)
          .length,
      splits: tables['split_bills']!
          .where((row) => active.contains(row['transaction_id']))
          .length,
      groups: tables['friend_groups']!.length,
      categoryLimits: tables['category_budgets']!.length,
      goals: tables['savings_goals']!.length,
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

  // SQLite type affinity alone accepts text in some integer columns. Validate
  // before showing the confirmation so a malformed file cannot break reads.
  static Map<String, Object?> _validateRow(
    String table,
    Map<String, dynamic> row,
  ) {
    const nullable = {
      'transactions.category_id',
      'transactions.note',
      'transactions.deleted_at',
      'reflections.reason_tag',
      'split_bills.paid_by_person_id',
    };
    for (final field in row.entries) {
      final key = field.key;
      final value = field.value;
      if (value == null && nullable.contains('$table.$key')) continue;
      if (key == 'amount_paise' ||
          key == 'sort_order' ||
          key == 'target_paise' ||
          key == 'saved_paise') {
        if (value is! int ||
            value < 0 ||
            (key == 'target_paise' && value == 0) ||
            ((key == 'amount_paise' ||
                    key == 'target_paise' ||
                    key == 'saved_paise') &&
                (value > 99999999999 ||
                    (key == 'amount_paise' &&
                        value == 0 &&
                        table != 'split_shares')))) {
          throw FormatException('Invalid number in $table.');
        }
        continue;
      }
      if (value is! String ||
          (value.trim().isEmpty &&
              key != 'note' &&
              key != 'value' &&
              key != 'reason_tag')) {
        throw FormatException('Invalid text in $table.');
      }
      if (key.endsWith('_at')) {
        final stamp = DateTime.tryParse(value);
        if (stamp == null || !stamp.isUtc || stamp.toIso8601String() != value) {
          throw FormatException('Invalid timestamp in $table.');
        }
      }
    }
    if (table == 'transactions' &&
        (!{'UPI', 'Card', 'Cash', 'Other'}.contains(row['payment_method']) ||
            (row['kind'] == 'expense' &&
                !categories.containsKey(row['category_id'])))) {
      throw const FormatException(
        'Unknown payment method or expense category.',
      );
    }
    if (table == 'settlements' && row['person_id'] == 'self') {
      throw const FormatException('A settlement needs a friend.');
    }
    if (table == 'category_budgets' &&
        !categories.containsKey(row['category_id'])) {
      throw const FormatException('Unknown category limit category.');
    }
    if (table == 'savings_goals' &&
        (row['name'] as String).trim().length > 60) {
      throw const FormatException('Invalid goal name.');
    }
    if ((table == 'monthly_budgets' || table == 'category_budgets') &&
        !RegExp(r'^[0-9]{4}-(0[1-9]|1[0-2])$')
            .hasMatch(row['month_key'] as String)) {
      throw const FormatException('Invalid budget month.');
    }
    return row;
  }

  static Map<String, List<Map<String, Object?>>> _parse(String source) {
    if (utf8.encode(source).length > maxBytes) {
      throw const FormatException('Backup exceeds the 20 MB limit.');
    }
    final data = jsonDecode(source);
    if (data is! Map<String, dynamic> ||
        data['format'] != _format ||
        !{1, 2, 3, _version}.contains(data['version']) ||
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
    if ((data['version'] as int) < 3) {
      if (rawTables.containsKey('category_budgets')) {
        throw const FormatException(
          'Unexpected category limits in older backup.',
        );
      }
      rawTables['category_budgets'] = [];
    }
    if ((data['version'] as int) < 4) {
      if (rawTables.containsKey('savings_goals')) {
        throw const FormatException('Unexpected goals in older backup.');
      }
      rawTables['savings_goals'] = [];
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
            _validateRow(table, row)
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
