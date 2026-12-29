import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:pocket_pal/data/ledger_database.dart';
import 'package:pocket_pal/features/insights/insights_screen.dart';
import 'package:pocket_pal/features/insights/category_limits_screen.dart';
import 'package:pocket_pal/features/pip/pip_screen.dart';
import 'package:pocket_pal/main.dart';
import 'package:pocket_pal/design/theme_spec.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory dir;
  final db = LedgerDatabase.instance;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    dir = await Directory.systemTemp.createTemp('pocket_flow');
    await databaseFactory.setDatabasesPath(dir.path);
    await db.database;
  });
  tearDownAll(() async {
    await (await db.database).close();
    await dir.delete(recursive: true);
  });

  testWidgets('repeat creates a separate expense without copying the rating', (
    t,
  ) async {
    t.view.physicalSize = const Size(360, 740);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    Future<void> settle() async {
      // Give SQLite's worker isolate a turn between widget frames.
      for (var i = 0; i < 14; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 8)),
        );
        await t.pump(const Duration(milliseconds: 80));
      }
    }

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 250 && finder.evaluate().isEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 40));
      }
      expect(finder, findsOneWidget);
    }

    Future<void> waitUntilGone(Finder finder) async {
      for (var i = 0; i < 250 && finder.evaluate().isNotEmpty; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await t.pump(const Duration(milliseconds: 40));
      }
      expect(finder, findsNothing);
    }

    await t.pumpWidget(const MaterialApp(home: TodayScreen()));
    await settle();
    await t.tap(find.text('Add expense'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '42.75');
    await t.testTextInput.receiveAction(TextInputAction.done);
    t.testTextInput.hide();
    await waitFor(find.text('How did that feel?'));
    await t.pumpAndSettle();
    await t.tap(find.text('Stress'));
    await t.pump();
    final regret = find.textContaining('Regret / impulse');
    await t.ensureVisible(regret);
    await t.pumpAndSettle();
    await t.tap(regret);
    await settle();
    await waitUntilGone(find.text('How did that feel?'));
    await t.ensureVisible(find.byTooltip('Repeat a purchase'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Repeat a purchase'));
    await t.pumpAndSettle();
    await waitFor(find.byType(ListTile));
    await t.tap(find.byType(ListTile).last);
    await t.pumpAndSettle();
    expect(find.text('42.75'), findsOneWidget);
    await t.testTextInput.receiveAction(TextInputAction.done);
    t.testTextInput.hide();
    await waitFor(find.text('Skip for now'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Skip for now'));
    await t.pumpAndSettle();
    await t.tap(find.text('Skip for now'));
    await settle();
    final entries = await t.runAsync(() => db.expenses());
    expect(entries!.map((e) => e.amountPaise), [4275, 4275]);
    expect(entries.first.rating, isNull);
    expect(entries.last.rating, 'regret');
    expect(entries.last.reasonTag, 'stress');
  });

  testWidgets('Pip visibility can be changed and persists on Today', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await t.runAsync(() => db.setSetting(pipOnTodaySetting, 'false'));
    await t.pumpWidget(const MaterialApp(home: TodayScreen()));
    await t.pumpWidget(const MaterialApp(home: TodayScreen()));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
      await t.pump(const Duration(milliseconds: 80));
    }
    expect(find.text('Pip is studying'), findsNothing);
    expect(find.byTooltip('Visit Pip'), findsOneWidget);
  });

  testWidgets('populated Insights fits a narrow phone with large text', (
    t,
  ) async {
    t.view.physicalSize = const Size(320, 690);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(() async {
      final id = await db.addExpense(
        amountPaise: 99999999999,
        categoryId: 'fees',
        method: 'UPI',
      );
      await db.rateExpense(id, 'regret', reasonTag: 'stress');
      await db.setMonthlyBudget(DateTime.now(), 100000000000);
    });
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.7),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: const InsightsScreen(),
      ),
    );
    final summary = find.text('Spent this month');
    for (var i = 0; i < 50; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump(const Duration(milliseconds: 40));
    }
    await t.scrollUntilVisible(
      summary,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(summary, findsOneWidget);
    await t.scrollUntilVisible(
      find.text('Repeat regret triggers'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('new expense reuses the last individual category and method', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.runAsync(
      () => db.addExpense(
        amountPaise: 12500,
        categoryId: 'travel',
        method: 'Cash',
        occurredAt: DateTime.now().add(const Duration(seconds: 1)),
      ),
    );
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: AddExpenseSheet())),
    );
    for (var i = 0; i < 12; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 8)),
      );
      await t.pump(const Duration(milliseconds: 40));
    }
    ChoiceChip chip(String label) => t.widget<ChoiceChip>(
      find.ancestor(of: find.text(label), matching: find.byType(ChoiceChip)),
    );
    expect(chip('Travel').selected, isTrue);
    expect(chip('Cash').selected, isTrue);
  });

  testWidgets('shared text asks for confirmation and prefills without saving', (
    t,
  ) async {
    const channel = MethodChannel('pocket_pal/shared_text');
    var pending = 'Paid ₹42.75 at campus cafe';
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method != 'takePendingShare') return null;
      final value = pending;
      pending = '';
      return value.isEmpty ? null : value;
    });
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final before = await t.runAsync(() => db.expenses());
    await t.pumpWidget(const MaterialApp(home: TodayScreen()));
    for (
      var i = 0;
      i < 30 && find.text('Choose payment amount').evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Choose payment amount'), findsOneWidget);
    await t.tap(find.text('₹42.75'));
    for (
      var i = 0;
      i < 30 && find.text('What went out?').evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('What went out?'), findsOneWidget);
    expect(find.text('42.75'), findsOneWidget);
    expect((await t.runAsync(() => db.expenses()))!.length, before!.length);
  });

  testWidgets('category limit can be set and removed from the screen', (
    t,
  ) async {
    final month = DateTime(2017, 5);
    await t.pumpWidget(MaterialApp(home: CategoryLimitsScreen(month: month)));
    for (
      var i = 0;
      i < 30 && find.text('Food & drinks').evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.tap(find.text('Food & drinks'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '500.25');
    await t.tap(find.text('Save limit'));
    for (
      var i = 0;
      i < 30 && find.text('Save limit').evaluate().isNotEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Save limit'), findsNothing);
    expect((await t.runAsync(() => db.categoryBudgets(month)))!['food'], 50025);
    for (
      var i = 0;
      i < 30 && find.textContaining('of ₹500.25').evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('of ₹500.25'), findsOneWidget);
    await t.tap(find.text('Food & drinks').first);
    await t.pumpAndSettle();
    await t.tap(find.text('Remove limit'));
    for (
      var i = 0;
      i < 30 && find.text('Remove limit').evaluate().isNotEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Remove limit'), findsNothing);
    expect((await t.runAsync(() => db.categoryBudgets(month)))!, isEmpty);
  });

  testWidgets('recent purchase rating is one tap from Today', (tester) async {
    await tester.runAsync(
      () => db.addExpense(
        amountPaise: 321,
        categoryId: 'food',
        method: 'Cash',
        note: 'Rating chip sample',
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: TodayScreen()));
    for (
      var i = 0;
      i < 50 && find.text('Rating chip sample').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.scrollUntilVisible(find.text('Rating chip sample'), 250);
    await tester.pumpAndSettle();
    await tester.tap(find.text('RATE ME  ↗').first);
    await tester.pumpAndSettle();
    expect(find.text('How did that feel?'), findsOneWidget);
  });

  testWidgets('Sticker Zine Today fits a narrow phone with large text', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await db.setMonthlyBudget(DateTime.now(), 500000);
      await db.setCategoryBudget(DateTime.now(), 'food', 100000);
      await db.saveSavingsGoal(name: 'Accessibility goal', targetPaise: 800000);
    });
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
          child: TodayScreen(),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    for (
      var i = 0;
      i < 50 && find.text('SPENT THIS MONTH').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    var sawGoal = false;
    for (var i = 0; i < 5; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 300));
      sawGoal |= find.text('Accessibility goal').evaluate().isNotEmpty;
      expect(tester.takeException(), isNull);
    }
    expect(sawGoal, isTrue);
  });
}
