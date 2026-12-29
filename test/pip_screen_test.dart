import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/features/pip/pip_screen.dart';

void main() {
  testWidgets(
    'Pip scenes remain interactive and render without layout errors',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: PipScreen()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Pip is studying'), findsOneWidget);
      expect(tester.takeException(), isNull);

      for (final entry in <String, String>{
        '♡ Pet': 'Pip feels loved',
        '⌨ Study': 'Pip is studying',
        '✦ Play': 'Pip is playing',
        '☾ Rest': 'Pip is resting',
        '₹ Money in': 'Pip is celebrating',
        '₹ Paid': 'Pip waves goodbye',
        '🧾 Big bill': 'Pip needs a second',
      }.entries) {
        await tester.scrollUntilVisible(find.text(entry.key), 160);
        await tester.tap(find.text(entry.key));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text(entry.value), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('Pip fact topics fit a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(1.7)),
          child: PipScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Pick your fact topics'), 250);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Money & maths'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
