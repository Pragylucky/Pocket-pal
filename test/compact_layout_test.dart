import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pal/main.dart';
import 'package:pocket_pal/features/themes/theme_studio_screen.dart';
import 'package:pocket_pal/features/perks/perks_screen.dart';
import 'package:pocket_pal/features/insights/insights_screen.dart';
import 'package:pocket_pal/features/backup/backup_screen.dart';
import 'package:pocket_pal/features/pip/pip_screen.dart';
import 'package:pocket_pal/features/splits/splits_screen.dart';
import 'package:pocket_pal/design/sticker_week_bars.dart';
import 'package:pocket_pal/design/sticker_category_meters.dart';
import 'package:pocket_pal/design/sticker_quick_stats.dart';
import 'package:pocket_pal/design/theme_spec.dart';

void main() {
  for (final screen in <Widget>[
    const TodayScreen(),
    const Scaffold(
      body: SizedBox(
        height: 320,
        child: ReflectionSheet(transactionId: 'test'),
      ),
    ),
    const ThemeStudioScreen(),
    const PerksScreen(),
    const InsightsScreen(),
    const BackupScreen(),
    const PipScreen(),
    const SplitsScreen(),
    const Scaffold(body: AddExpenseSheet()),
  ]) {
    testWidgets(
      '${screen is Scaffold ? screen.body.runtimeType : screen.runtimeType} fits a narrow phone with larger text',
      (tester) async {
        tester.view.physicalSize = const Size(320, 690);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: const TextScaler.linear(1.7),
              ),
              child: child!,
            ),
            home: screen,
          ),
        );
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('Sticker week bars fit a narrow phone with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = PocketThemeStore.instance.active;
    final previous = store.value;
    addTearDown(() => store.value = previous);
    store.value = PocketThemeSpec.presets.firstWhere(
      (theme) => theme.name == 'Sticker Zine',
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.7),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: StickerWeekBars(
            today: DateTime(2026, 12, 29),
            spending: const [0, 5000, 1200, 0, 400, 10000, 250],
            animate: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sticker category meters fit a narrow phone with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = PocketThemeStore.instance.active;
    final previous = store.value;
    addTearDown(() => store.value = previous);
    store.value = PocketThemeSpec.presets.firstWhere(
      (theme) => theme.name == 'Sticker Zine',
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.7),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: StickerCategoryMeters(
              spent: const {'food': 12345678, 'travel': 20000},
              limits: const {'food': 10000000, 'travel': 50000},
              animate: false,
              onOpen: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sticker quick stats remain readable on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = PocketThemeStore.instance.active;
    final previous = store.value;
    addTearDown(() => store.value = previous);
    store.value = PocketThemeSpec.presets.firstWhere(
      (theme) => theme.name == 'Sticker Zine',
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.7),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: Scaffold(
          body: StickerQuickStats(
            lastSevenDays: const [0, 3000, 0, 0, 10000, 0, 1200],
            byCategory: const {'food': 22000, 'travel': 6000},
            animate: false,
            onOpenInsights: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sticker quick stats use three columns on a standard phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = PocketThemeStore.instance.active;
    final previous = store.value;
    addTearDown(() => store.value = previous);
    store.value = PocketThemeSpec.presets.firstWhere(
      (theme) => theme.name == 'Sticker Zine',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: StickerQuickStats(
              lastSevenDays: const [0, 3000, 0, 0, 10000, 0, 1200],
              byCategory: const {'shopping': 22000},
              animate: false,
              onOpenInsights: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('today')).dy,
      tester.getTopLeft(find.text('top category')).dy,
    );
    expect(tester.takeException(), isNull);
  });
}
