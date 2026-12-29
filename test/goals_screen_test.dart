import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:pocket_pal/features/goals/goals_screen.dart';
import 'package:pocket_pal/design/theme_spec.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory dir;
  final db = LedgerDatabase.instance;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    dir = await Directory.systemTemp.createTemp('pocket_goals_');
    await databaseFactory.setDatabasesPath(dir.path);
    await db.database;
  });

  tearDownAll(() async {
    await (await db.database).close();
    await dir.delete(recursive: true);
  });

  testWidgets('create a goal and update manual progress', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: GoalsScreen()));
    await tester.tap(find.text('New goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'New laptop');
    await tester.enterText(find.byType(TextField).last, '80000');
    await tester.tap(find.text('Save goal'));
    for (
      var i = 0;
      i < 50 && find.text('Update saved').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Update saved'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update saved'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '1250.50');
    await tester.tap(find.text('Save goal'));
    for (
      var i = 0;
      i < 50 &&
          (await tester.runAsync(() => db.savingsGoals()))!.single.savedPaise ==
              0;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(
      (await tester.runAsync(() => db.savingsGoals()))!.single.savedPaise,
      125050,
    );
  });

  testWidgets('Sticker Zine goal card fits a narrow phone with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final previous = PocketThemeStore.instance.active.value;
    PocketThemeStore.instance.active.value = PocketThemeSpec.presets.firstWhere(
      (spec) => spec.name == 'Sticker Zine',
    );
    addTearDown(() => PocketThemeStore.instance.active.value = previous);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.7)),
          child: GoalsScreen(),
        ),
      ),
    );
    for (
      var i = 0;
      i < 50 && find.text('Update saved').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Update saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
