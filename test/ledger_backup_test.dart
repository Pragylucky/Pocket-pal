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
    expect((await ledger.studentDeals()).length, 7);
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
}
