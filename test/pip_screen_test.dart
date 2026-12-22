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
        '✦ Play': 'Pip is playing',
        '☾ Rest': 'Pip is resting',
        '₹ Money in': 'Pip is celebrating',
        '₹ Paid': 'Pip waves goodbye',
        '🧾 Big bill': 'Pip needs a second',
        '⌨ Study': 'Pip is studying',
      }.entries) {
        await tester.ensureVisible(find.text(entry.key));
        await tester.tap(find.text(entry.key));
        await tester.pump(const Duration(milliseconds: 150));
        expect(find.text(entry.value), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}
