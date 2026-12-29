import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'an existing v9 database gains savings goals without losing rows',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final dir = await Directory.systemTemp.createTemp(
        'pocket_goals_upgrade_',
      );
      await databaseFactory.setDatabasesPath(dir.path);
      final location = '${dir.path}/pocket_pal.db';
      final old = await openDatabase(
        location,
        version: 9,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE app_settings (key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_at TEXT NOT NULL)',
          );
          await db.insert('app_settings', {
            'key': 'pip.personality.v1',
            'value': 'cheeky',
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          });
        },
      );
      await old.close();

      final db = LedgerDatabase.instance;
      expect(await db.setting('pip.personality.v1'), 'cheeky');
      expect(await (await db.database).getVersion(), 10);
      final id = await db.saveSavingsGoal(name: 'Laptop', targetPaise: 5000000);
      expect((await db.savingsGoals()).single.id, id);
      await (await db.database).close();
      await dir.delete(recursive: true);
    },
  );
}
