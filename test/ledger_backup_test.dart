import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/ledger_backup.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory testDirectory;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDirectory = await Directory.systemTemp.createTemp('pocket_pal_backup_');
    await databaseFactory.setDatabasesPath(testDirectory.path);
  });

  tearDownAll(() async {
    await (await LedgerDatabase.instance.database).close();
    await testDirectory.delete(recursive: true);
  });

  test('backup restores the complete ledger and rejects a broken snapshot atomically', () async {
    final ledger = LedgerDatabase.instance;
    final original = await ledger.addExpense(
      amountPaise: 12345,
      categoryId: 'food',
      method: 'UPI',
      note: 'Lunch',
    );
    await ledger.rateExpense(original, 'regret', reasonTag: 'impulse');
    await ledger.setSetting('pip.personality.v1', 'cheeky');
    final catalogBefore = (await ledger.studentDeals())
        .map((deal) => deal.id)
        .toSet();
    final source = await LedgerBackup.exportJson();
    final summary = LedgerBackup.inspect(source);
    expect(summary.expenses, 1);

    final extra = await ledger.addExpense(
      amountPaise: 9999,
      categoryId: 'travel',
      method: 'Cash',
    );
    await ledger.setSetting('pip.personality.v1', 'focused');
    await LedgerBackup.restoreJson(source);
    expect(
      (await ledger.studentDeals()).map((deal) => deal.id).toSet(),
      catalogBefore,
    );
    expect(
      (await ledger.expenses()).map((expense) => expense.id),
      contains(original),
    );
    expect(
      (await ledger.expenses()).map((expense) => expense.id),
      isNot(contains(extra)),
    );
    expect((await ledger.expenses()).single.rating, 'regret');
    expect(await ledger.setting('pip.personality.v1'), 'cheeky');

    for (final change in <String, Object>{
      'amount_paise': '123abc',
      'occurred_at': '2025-02-30T00:00:00.000Z',
      'category_id': 'unknown',
      'note': ['not a string'],
    }.entries) {
      final malformed = jsonDecode(source) as Map<String, dynamic>;
      malformed['tables']['transactions'][0][change.key] = change.value;
      expect(
        () => LedgerBackup.inspect(jsonEncode(malformed)),
        throwsFormatException,
      );
    }
    final invalid = jsonDecode(source) as Map<String, dynamic>;
    final tables = invalid['tables'] as Map<String, dynamic>;
    final transactions = tables['transactions'] as List<dynamic>;
    (transactions.first as Map<String, dynamic>)['amount_paise'] = -1;
    await expectLater(
      LedgerBackup.restoreJson(jsonEncode(invalid)),
      throwsException,
    );
    expect((await ledger.expenses()).single.amountPaise, 12345);
  });

  test('group edits, removal and restore preserve original bills', () async {
    final db = LedgerDatabase.instance;
    final a = await db.addPerson('Ana');
    final b = await db.addPerson('Dev');
    final id = await db.saveGroup('Room 203', [a.id, b.id]);
    final bill = await db.addSplitBill(
      totalPaise: 101,
      categoryId: 'food',
      method: 'Cash',
      payerId: 'self',
      shares: {'self': 34, a.id: 34, b.id: 33},
    );
    final snapshot = await LedgerBackup.exportJson();
    await db.saveGroup('Room 204', [a.id], id: id);
    await expectLater(
      db.saveGroup('Broken', ['missing'], id: id),
      throwsException,
    );
    expect((await db.groups()).single.name, 'Room 204');
    expect((await db.groups()).single.members, [a.id]);
    await db.removeGroup(id);
    expect(await db.groups(), isEmpty);
    expect((await db.splitShares(bill))[b.id], 33);
    await LedgerBackup.restoreJson(snapshot);
    expect((await db.groups()).single.members, [a.id, b.id]);
    final bad = jsonDecode(snapshot) as Map<String, dynamic>;
    bad['tables']['split_shares'][0]['amount_paise'] = 50;
    await expectLater(
      LedgerBackup.restoreJson(jsonEncode(bad)),
      throwsFormatException,
    );
    expect((await db.friendBalances())[a.id], 34);
    final old = jsonDecode(snapshot) as Map<String, dynamic>;
    old['version'] = 1;
    old['tables'].remove('friend_groups');
    old['tables'].remove('group_members');
    old['tables'].remove('category_budgets');
    old['tables'].remove('savings_goals');
    await LedgerBackup.restoreJson(jsonEncode(old));
    expect(await db.groups(), isEmpty);
    expect((await db.friendBalances())[b.id], 33);
  });

  test(
    'new exports omit removed bills, linked shares, notes and ratings',
    () async {
      final db = LedgerDatabase.instance;
      final friend = await db.addPerson('Tara');
      final bill = await db.addSplitBill(
        totalPaise: 100,
        categoryId: 'food',
        method: 'Cash',
        payerId: 'self',
        shares: {'self': 50, friend.id: 50},
        note: 'Removed private note',
      );
      final tx = (await db.splitBills())
          .firstWhere((b) => b.id == bill)
          .transactionId;
      await db.rateExpense(tx, 'neutral');
      await db.deleteExpense(tx);
      final source = await LedgerBackup.exportJson();
      expect(source, isNot(contains('Removed private note')));
      expect(source, isNot(contains(bill)));
      expect(source, isNot(contains(tx)));
      await db.restoreExpense(tx);
      expect((await db.splitShares(bill))[friend.id], 50);
      await LedgerBackup.restoreJson(source);
      expect(await db.splitShares(bill), isEmpty);
    },
  );

  test(
    'category limits round trip and older backups restore without them',
    () async {
      final db = LedgerDatabase.instance;
      final month = DateTime(2021, 7);
      await db.setCategoryBudget(month, 'food', 50000);
      final source = await LedgerBackup.exportJson();
      expect(LedgerBackup.inspect(source).categoryLimits, 1);
      await db.clearCategoryBudget(month, 'food');
      await LedgerBackup.restoreJson(source);
      expect((await db.categoryBudgets(month))['food'], 50000);

      final malformed = jsonDecode(source) as Map<String, dynamic>;
      malformed['tables']['category_budgets'][0]['category_id'] = 'unknown';
      expect(
        () => LedgerBackup.inspect(jsonEncode(malformed)),
        throwsFormatException,
      );

      final old = jsonDecode(source) as Map<String, dynamic>;
      old['version'] = 2;
      old['tables'].remove('category_budgets');
      old['tables'].remove('savings_goals');
      await LedgerBackup.restoreJson(jsonEncode(old));
      expect(await db.categoryBudgets(month), isEmpty);
    },
  );

  test('savings goals round trip and version 3 backups omit them', () async {
    final db = LedgerDatabase.instance;
    final id = await db.saveSavingsGoal(name: 'Laptop', targetPaise: 8000000);
    await db.setSavingsGoalProgress(id, 125000);
    final source = await LedgerBackup.exportJson();
    expect(LedgerBackup.inspect(source).goals, 1);
    await db.deleteSavingsGoal(id);
    await LedgerBackup.restoreJson(source);
    expect((await db.savingsGoals()).single.savedPaise, 125000);

    final malformed = jsonDecode(source) as Map<String, dynamic>;
    malformed['tables']['savings_goals'][0]['saved_paise'] = -1;
    expect(
      () => LedgerBackup.inspect(jsonEncode(malformed)),
      throwsFormatException,
    );

    final old = jsonDecode(source) as Map<String, dynamic>;
    old['version'] = 3;
    old['tables'].remove('savings_goals');
    await LedgerBackup.restoreJson(jsonEncode(old));
    expect(await db.savingsGoals(), isEmpty);
  });
}
