import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pal/main.dart';
import 'package:pocket_pal/features/themes/theme_studio_screen.dart';
import 'package:pocket_pal/features/perks/perks_screen.dart';
import 'package:pocket_pal/features/insights/insights_screen.dart';
import 'package:pocket_pal/features/backup/backup_screen.dart';
import 'package:pocket_pal/features/pip/pip_screen.dart';
import 'package:pocket_pal/features/splits/splits_screen.dart';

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
}
