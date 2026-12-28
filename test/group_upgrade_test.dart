import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test(
    'version 6 friends remain available after the group migration',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final dir = await Directory.systemTemp.createTemp('pocket_upgrade');
      await databaseFactory.setDatabasesPath(dir.path);
      final previous = await openDatabase(
        '${dir.path}/pocket_pal.db',
        version: 6,
        onCreate: (db, _) async {
          await db.execute(
            'CREATE TABLE student_deals (id TEXT PRIMARY KEY, category_id TEXT NOT NULL, vertical TEXT NOT NULL, title TEXT NOT NULL, summary TEXT NOT NULL, source_url TEXT NOT NULL, checked_at TEXT NOT NULL, verification TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE people (id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE categories (id TEXT PRIMARY KEY, name TEXT NOT NULL, sort_order INTEGER NOT NULL)',
          );
          await db.insert('categories', {
            'id': 'food',
            'name': 'Food & drinks',
            'sort_order': 0,
          });
          await db.insert('people', {
            'id': 'a',
            'name': 'Asha',
            'created_at': '2026-01-01',
          });
        },
      );
      await previous.close();
      final ledger = LedgerDatabase.instance;
      addTearDown(() async {
        await (await ledger.database).close();
        await dir.delete(recursive: true);
      });
      expect((await ledger.people()).single.name, 'Asha');
      await ledger.saveGroup('Class', ['a']);
      expect((await ledger.groups()).single.members, ['a']);
      expect((await ledger.studentDeals()).length, 12);
      await ledger.setCategoryBudget(DateTime(2026, 1), 'food', 50000);
      expect((await ledger.categoryBudgets(DateTime(2026, 1)))['food'], 50000);
    },
  );
}
