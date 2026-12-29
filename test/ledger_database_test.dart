import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:pocket_pal/data/csv_import.dart';
import 'package:pocket_pal/data/csv_report.dart';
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

  test('Pip personality setting survives a database read', () async {
    final ledger = LedgerDatabase.instance;
    expect(await ledger.setting('pip.personality.v1'), isNull);
    await ledger.setSetting('pip.personality.v1', 'cheeky');
    expect(await ledger.setting('pip.personality.v1'), 'cheeky');
    await ledger.setSetting('pip.personality.v1', 'focused');
    expect(await ledger.setting('pip.personality.v1'), 'focused');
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
    expect((await ledger.expenses()).single.reasonTag, 'impulse');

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

  test('backdated expense moves between monthly totals when edited', () async {
    final ledger = LedgerDatabase.instance;
    final april = DateTime(2024, 4);
    final may = DateTime(2024, 5);
    final aprilBefore = await ledger.monthSpent(april);
    final mayBefore = await ledger.monthSpent(may);
    final id = await ledger.addExpense(
      amountPaise: 7500,
      categoryId: 'food',
      method: 'Cash',
      occurredAt: DateTime(2024, 4, 30, 20),
    );
    expect(await ledger.monthSpent(april), aprilBefore + 7500);
    expect(await ledger.monthSpent(may), mayBefore);
    await ledger.updateExpense(
      id: id,
      amountPaise: 8000,
      categoryId: 'food',
      method: 'UPI',
      occurredAt: DateTime(2024, 5, 1, 20),
    );
    expect(await ledger.monthSpent(april), aprilBefore);
    expect(await ledger.monthSpent(may), mayBefore + 8000);
  });

  test(
    'seven-day chart uses local dates and only personal split shares',
    () async {
      final ledger = LedgerDatabase.instance;
      final today = DateTime(2019, 1, 7);
      final before = await ledger.spendingLast7Days(today);
      await ledger.addExpense(
        amountPaise: 1234,
        categoryId: 'food',
        method: 'Cash',
        occurredAt: DateTime(2019, 1, 1, 23, 30),
      );
      final friend = await ledger.addPerson('Week chart friend');
      await ledger.addSplitBill(
        totalPaise: 9000,
        categoryId: 'travel',
        method: 'UPI',
        payerId: 'self',
        shares: {'self': 3000, friend.id: 6000},
        occurredAt: DateTime(2019, 1, 2, 9),
      );
      await ledger.addIncome(
        amountPaise: 7000,
        method: 'UPI',
        occurredAt: DateTime(2019, 1, 2, 12),
      );
      final after = await ledger.spendingLast7Days(today);
      expect(after.length, 7);
      expect(after[0], before[0] + 1234);
      expect(after[1], before[1] + 3000);
      expect(after.skip(2), before.skip(2));
    },
  );

  test(
    'removing a historical monthly budget leaves other months intact',
    () async {
      final ledger = LedgerDatabase.instance;
      final month = DateTime(2022, 1);
      final next = DateTime(2022, 2);
      await ledger.setMonthlyBudget(month, 70000);
      await ledger.setMonthlyBudget(next, 90000);
      await ledger.clearMonthlyBudget(month);
      expect(await ledger.monthlyBudget(month), isNull);
      expect(await ledger.monthlyBudget(next), 90000);
    },
  );

  test(
    'category limits are monthly and independent of overall budget',
    () async {
      final ledger = LedgerDatabase.instance;
      final january = DateTime(2018, 1);
      final february = DateTime(2018, 2);
      await ledger.setCategoryBudget(january, 'food', 50000);
      await ledger.setCategoryBudget(january, 'travel', 20000);
      await ledger.setCategoryBudget(february, 'food', 60000);
      expect(await ledger.categoryBudgets(january), {
        'food': 50000,
        'travel': 20000,
      });
      await ledger.clearCategoryBudget(january, 'food');
      expect(await ledger.categoryBudgets(january), {'travel': 20000});
      expect(await ledger.categoryBudgets(february), {'food': 60000});
      await expectLater(
        ledger.setCategoryBudget(january, 'missing', 100),
        throwsArgumentError,
      );
      await expectLater(
        ledger.setCategoryBudget(january, 'food', 0),
        throwsArgumentError,
      );
    },
  );

  test(
    'savings goals track manual progress without changing ledger totals',
    () async {
      final ledger = LedgerDatabase.instance;
      final month = DateTime.now();
      final before = await ledger.monthSpent(month);
      final id = await ledger.saveSavingsGoal(
        name: '  New laptop  ',
        targetPaise: 8000000,
      );
      await ledger.setSavingsGoalProgress(id, 12345);
      await ledger.saveSavingsGoal(
        id: id,
        name: 'Laptop',
        targetPaise: 9000000,
      );
      final goal = (await ledger.savingsGoals()).firstWhere(
        (item) => item.id == id,
      );
      expect(goal.name, 'Laptop');
      expect(goal.savedPaise, 12345);
      expect(await ledger.monthSpent(month), before);
      await expectLater(
        ledger.setSavingsGoalProgress(id, -1),
        throwsArgumentError,
      );
      await expectLater(
        ledger.saveSavingsGoal(name: ' ', targetPaise: 1),
        throwsArgumentError,
      );
      await ledger.deleteSavingsGoal(id);
      expect(
        (await ledger.savingsGoals()).any((item) => item.id == id),
        isFalse,
      );
    },
  );

  test('backdated income moves between monthly totals when edited', () async {
    final ledger = LedgerDatabase.instance;
    final april = DateTime(2024, 4);
    final may = DateTime(2024, 5);
    final aprilBefore = await ledger.monthIncome(april);
    final mayBefore = await ledger.monthIncome(may);
    final id = await ledger.addIncome(
      amountPaise: 50000,
      method: 'UPI',
      occurredAt: DateTime(2024, 4, 30, 21),
    );
    expect(await ledger.monthIncome(april), aprilBefore + 50000);
    await ledger.updateIncome(
      id,
      60000,
      'Cash',
      'Allowance',
      occurredAt: DateTime(2024, 5, 1, 21),
    );
    expect(await ledger.monthIncome(april), aprilBefore);
    expect(await ledger.monthIncome(may), mayBefore + 60000);
  });

  test('income and budget do not inflate expense spending', () async {
    final ledger = LedgerDatabase.instance;
    final month = DateTime.now();
    final spent = await ledger.monthSpent(month);
    final income = await ledger.monthIncome(month);
    await ledger.addIncome(
      amountPaise: 500000,
      method: 'UPI',
      note: 'Allowance',
    );
    await ledger.setMonthlyBudget(month, 300000);
    expect(await ledger.monthIncome(month), income + 500000);
    expect(await ledger.monthSpent(month), spent);
    expect(await ledger.monthlyBudget(month), 300000);
  });

  test('split bills count only your share and settle exact balances', () async {
    final ledger = LedgerDatabase.instance;
    final month = DateTime.now();
    final before = await ledger.monthSpent(month);
    final foodBefore = (await ledger.monthSpentByCategory(month))['food'] ?? 0;
    final friend = await ledger.addPerson('Aarav');

    final selfPaidId = await ledger.addSplitBill(
      totalPaise: 10001,
      categoryId: 'food',
      method: 'UPI',
      payerId: 'self',
      shares: {'self': 5001, friend.id: 5000},
      note: 'Dinner',
    );
    expect(await ledger.monthSpent(month), before + 5001);
    expect(
      (await ledger.monthSpentByCategory(month))['food'],
      foodBefore + 5001,
    );
    expect((await ledger.friendBalances())[friend.id], 5000);
    expect((await ledger.splitBills()).first.id, selfPaidId);

    await ledger.addSettlement(
      personId: friend.id,
      amountPaise: 5000,
      direction: 'received',
    );
    expect((await ledger.friendBalances())[friend.id], 0);
    final settlement = (await ledger.settlementHistory()).firstWhere(
      (entry) => entry.personId == friend.id,
    );
    expect(settlement.amountPaise, 5000);
    await ledger.deleteSettlement(settlement.id);
    expect((await ledger.friendBalances())[friend.id], 5000);
    await ledger.restoreSettlement(settlement);
    expect((await ledger.friendBalances())[friend.id], 0);

    final friendPaidId = await ledger.addSplitBill(
      totalPaise: 9000,
      categoryId: 'travel',
      method: 'Other',
      payerId: friend.id,
      shares: {'self': 4500, friend.id: 4500},
      note: 'Cab',
    );
    expect(await ledger.monthSpent(month), before + 9501);
    expect((await ledger.friendBalances())[friend.id], -4500);

    final friendPaid = (await ledger.splitBills()).firstWhere(
      (bill) => bill.id == friendPaidId,
    );
    expect((await ledger.splitBills(limit: 1)).single.id, friendPaidId);
    await ledger.deleteExpense(friendPaid.transactionId);
    expect(await ledger.monthSpent(month), before + 5001);
    expect((await ledger.friendBalances())[friend.id], 0);
    await ledger.restoreExpense(friendPaid.transactionId);
    expect((await ledger.friendBalances())[friend.id], -4500);
  });

  test(
    'editing a split updates shares, payer, and monthly spending together',
    () async {
      final ledger = LedgerDatabase.instance;
      final month = DateTime.now();
      final before = await ledger.monthSpent(month);
      final first = await ledger.addPerson('Mira');
      final second = await ledger.addPerson('Kabir');
      final billId = await ledger.addSplitBill(
        totalPaise: 9000,
        categoryId: 'food',
        method: 'Cash',
        payerId: 'self',
        shares: {'self': 3000, first.id: 3000, second.id: 3000},
        note: 'Old bill',
      );
      expect(await ledger.monthSpent(month), before + 3000);

      await ledger.updateSplitBill(
        billId: billId,
        totalPaise: 12001,
        categoryId: 'travel',
        method: 'UPI',
        payerId: first.id,
        shares: {'self': 5001, first.id: 7000},
        note: 'Revised cab',
      );
      final updated = (await ledger.splitBills()).firstWhere(
        (b) => b.id == billId,
      );
      expect(updated.totalPaise, 12001);
      expect(updated.ownSharePaise, 5001);
      expect(updated.categoryId, 'travel');
      expect(updated.method, 'UPI');
      expect(updated.payerId, first.id);
      expect(updated.note, 'Revised cab');
      expect(await ledger.splitShares(billId), {'self': 5001, first.id: 7000});
      expect(await ledger.monthSpent(month), before + 5001);
      expect((await ledger.friendBalances())[first.id], -5001);
      expect((await ledger.friendBalances())[second.id] ?? 0, 0);

      await expectLater(
        ledger.updateSplitBill(
          billId: billId,
          totalPaise: 10000,
          categoryId: 'food',
          method: 'Cash',
          payerId: 'self',
          shares: {'self': 5000, second.id: 4000},
        ),
        throwsArgumentError,
      );
      expect(await ledger.splitShares(billId), {'self': 5001, first.id: 7000});
    },
  );

  test('insights count only explicit ratings and exact own spending', () async {
    final ledger = LedgerDatabase.instance;
    final month = DateTime.now();
    final before = await ledger.insightsForMonth(month);
    final id = await ledger.addExpense(
      amountPaise: 2500,
      categoryId: 'food',
      method: 'Cash',
    );
    final unrated = await ledger.insightsForMonth(month);
    expect(unrated.expenseEntries, before.expenseEntries + 1);
    expect(unrated.ratedEntries, before.ratedEntries);
    expect(
      unrated.spentByCategory['food'],
      (before.spentByCategory['food'] ?? 0) + 2500,
    );

    await ledger.rateExpense(id, 'regret', reasonTag: 'stress');
    final rated = await ledger.insightsForMonth(month);
    expect(rated.ratedEntries, before.ratedEntries + 1);
    expect(
      rated.spentByRating['regret'],
      (before.spentByRating['regret'] ?? 0) + 2500,
    );
    expect(rated.totalSpent, before.totalSpent + 2500);
    expect(
      rated.regretReasons['stress'],
      (before.regretReasons['stress'] ?? 0) + 1,
    );
  });

  test(
    'repeat regret triggers span three months and exclude unrelated ratings',
    () async {
      final ledger = LedgerDatabase.instance;
      for (final (date, rating, amount) in [
        (DateTime(2021, 1, 10), 'regret', 500),
        (DateTime(2021, 2, 11), 'regret', 750),
        (DateTime(2021, 3, 12), 'neutral', 1000),
        (DateTime(2020, 12, 12), 'regret', 2000),
      ]) {
        final id = await ledger.addExpense(
          amountPaise: amount,
          categoryId: 'food',
          method: 'Cash',
          occurredAt: date,
        );
        await ledger.rateExpense(id, rating, reasonTag: 'stress');
      }
      final patterns = await ledger.regretPatterns(DateTime(2021, 3));
      expect(patterns.single.reason, 'stress');
      expect(patterns.single.count, 2);
      expect(patterns.single.amountPaise, 1250);
    },
  );

  test(
    'changing a split date changes monthly spending but not friend balances',
    () async {
      final ledger = LedgerDatabase.instance;
      final friend = await ledger.addPerson('Date test friend');
      final march = DateTime(2023, 3);
      final april = DateTime(2023, 4);
      final marchBefore = await ledger.monthSpent(march);
      final aprilBefore = await ledger.monthSpent(april);
      final shares = {'self': 700, friend.id: 800};
      final id = await ledger.addSplitBill(
        totalPaise: 1500,
        categoryId: 'food',
        method: 'Cash',
        payerId: 'self',
        shares: shares,
        occurredAt: DateTime(2023, 3, 31),
      );
      expect(await ledger.monthSpent(march), marchBefore + 700);
      final balances = await ledger.friendBalances();
      await ledger.updateSplitBill(
        billId: id,
        totalPaise: 1500,
        categoryId: 'food',
        method: 'Cash',
        payerId: 'self',
        shares: shares,
        occurredAt: DateTime(2023, 4, 1),
      );
      expect(await ledger.monthSpent(march), marchBefore);
      expect(await ledger.monthSpent(april), aprilBefore + 700);
      expect(await ledger.friendBalances(), balances);
    },
  );

  test(
    'activity month filter includes only the selected local month',
    () async {
      final ledger = LedgerDatabase.instance;
      final december = await ledger.addExpense(
        amountPaise: 100,
        categoryId: 'food',
        method: 'Cash',
        occurredAt: DateTime(2023, 12, 31, 23, 59),
      );
      final january = await ledger.addExpense(
        amountPaise: 200,
        categoryId: 'food',
        method: 'Cash',
        occurredAt: DateTime(2024, 1, 1),
      );
      final entries = await ledger.activity(month: DateTime(2023, 12));
      expect(entries.map((e) => e.id), contains(december));
      expect(entries.map((e) => e.id), isNot(contains(january)));
    },
  );

  test('CSV report includes exact split share and neutralizes spreadsheet formulas', () async {
    final ledger = LedgerDatabase.instance;
    final id = await ledger.addExpense(
      amountPaise: 2050,
      categoryId: 'food',
      method: 'Cash',
      note: '=1+1',
      occurredAt: DateTime(2024, 1, 5),
    );
    await ledger.rateExpense(id, 'regret', reasonTag: 'impulse');
    final report = await CsvReport.export();
    expect(
      report,
      contains('2024-01-05,expense,20.50,,food,Cash,"\'=1+1",regret,impulse'),
    );
    expect(report, contains(',split,50.01,100.01,food,UPI,"Dinner"'));
    await ledger.deleteExpense(id);
    expect(await CsvReport.export(), isNot(contains('=1+1')));
  });

  test('student costs have dedicated categories', () async {
    final ledger = LedgerDatabase.instance;
    for (final category in ['mess', 'hostel', 'fees']) {
      final id = await ledger.addExpense(
        amountPaise: 10000,
        categoryId: category,
        method: 'UPI',
      );
      expect((await ledger.expenses()).first.categoryId, category);
      await ledger.deleteExpense(id);
    }
  });

  test('student perk catalog has sourced links across categories', () async {
    final deals = await LedgerDatabase.instance.studentDeals();
    expect(deals.length, 12);
    expect(
      (await LedgerDatabase.instance.studentDeals(categoryId: 'travel')).length,
      3,
    );
    expect(
      deals.map((deal) => deal.vertical).toSet(),
      containsAll(['Food', 'Travel', 'Fashion', 'Tech', 'Subscriptions']),
    );
    expect(
      deals.every((deal) => Uri.parse(deal.sourceUrl).scheme == 'https'),
      isTrue,
    );
  });

  test('activity filters, corrects income and restores deleted rows', () async {
    final ledger = LedgerDatabase.instance;
    final month = DateTime.now();
    final before = await ledger.monthIncome(month);
    final id = await ledger.addIncome(
      amountPaise: 5000,
      method: 'Cash',
      note: 'Intern stipend',
    );
    expect(
      (await ledger.activity(search: 'STIPEND', filter: 'income')).single.id,
      id,
    );
    await ledger.updateIncome(id, 5055, 'UPI', 'Intern stipend');
    expect(await ledger.monthIncome(month), before + 5055);
    expect(
      await ledger.activity(search: 'stipend', filter: 'expense'),
      isEmpty,
    );
    await ledger.setIncomeDeleted(id, true);
    expect(await ledger.monthIncome(month), before);
    await ledger.setIncomeDeleted(id, false);
    expect((await ledger.activity(search: 'stipend')).single.amount, 5055);
    await expectLater(
      ledger.updateIncome(id, 0, 'UPI', ''),
      throwsArgumentError,
    );
  });

  test(
    'CSV preview handles quotes, checks dates and prevents duplicate writes',
    () async {
      const expense =
          '2025-04-01,expense,"1,245.50",travel,UPI,"Cab, ""shared"""';
      const income = '2025-04-01,income,2500,,Cash,Grant';
      const source =
          '\ufeff${CsvImport.template}\r\n$expense\r\n$income\r\n$expense';
      final plan = await CsvImport.preview(source);
      expect(plan.entries.first.note, 'Cab, "shared"');
      expect(plan.skipped, 1);
      final db = LedgerDatabase.instance;
      final month = DateTime(2025, 4);
      final spent = await db.monthSpent(month);
      final received = await db.monthIncome(month);
      await plan.save();
      expect(await db.monthSpent(month), spent + 124550);
      expect(await db.monthIncome(month), received + 250000);
      await expectLater(plan.save(), throwsFormatException);
      expect((await CsvImport.preview(source)).entries, isEmpty);
      for (final bad in [
        '2025-02-31,expense,1,food,UPI,x',
        '2025-01-01,income,1,food,UPI,x',
        '2025-04-01,expense,1,food,UPI,"oops',
      ]) {
        await expectLater(
          CsvImport.preview('$source\n$bad'),
          throwsFormatException,
        );
      }
    },
  );
}
