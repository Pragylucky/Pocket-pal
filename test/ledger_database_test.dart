import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory testDirectory;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    testDirectory = await Directory.systemTemp.createTemp('pocket_pal_ledger_');
    await databaseFactory.setDatabasesPath(testDirectory.path);
  });

  tearDownAll(() async {
    await (await LedgerDatabase.instance.database).close();
    await testDirectory.delete(recursive: true);
  });

  test('expense changes reconcile with monthly spending', () async {
    final ledger = LedgerDatabase.instance;
    final month = DateTime.now();
    final startingSpent = await ledger.monthSpent(month);
    final id = await ledger.addExpense(
      amountPaise: 12345,
      categoryId: 'food',
      method: 'UPI',
      note: 'Lunch',
    );
    expect(await ledger.monthSpent(month), startingSpent + 12345);
    expect((await ledger.expenses()).single.id, id);

    await ledger.rateExpense(id, 'regret', reasonTag: 'impulse');
    expect((await ledger.expenses()).single.rating, 'regret');

    await ledger.updateExpense(
      id: id,
      amountPaise: 10000,
      categoryId: 'travel',
      method: 'Cash',
      note: 'Bus pass',
    );
    expect(await ledger.monthSpent(month), startingSpent + 10000);
    expect((await ledger.expenses()).single.categoryId, 'travel');

    await ledger.deleteExpense(id);
    expect(await ledger.monthSpent(month), startingSpent);
    expect(await ledger.expenses(), isEmpty);

    await ledger.restoreExpense(id);
    expect(await ledger.monthSpent(month), startingSpent + 10000);
    expect((await ledger.expenses()).single.rating, 'regret');
  });

  test('income and budget do not inflate expense spending', () async {
    final ledger = LedgerDatabase.instance;
    final month = DateTime.now();
    final spent = await ledger.monthSpent(month);
    final income = await ledger.monthIncome(month);
    await ledger.addIncome(amountPaise: 500000, method: 'UPI', note: 'Allowance');
    await ledger.setMonthlyBudget(month, 300000);
    expect(await ledger.monthIncome(month), income + 500000);
    expect(await ledger.monthSpent(month), spent);
    expect(await ledger.monthlyBudget(month), 300000);
  });
}
