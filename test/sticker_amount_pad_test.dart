import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pal/design/sticker_amount_pad.dart';
import 'package:pocket_pal/design/theme_spec.dart';

void main() {
  test('sticker keypad keeps valid paise precision and amount length', () {
    var value = '';
    for (final key in ['0', '4', '2', '.', '7', '5', '8']) {
      value = stickerAmountAfterKey(value, key);
    }
    expect(value, '42.75');
    expect(stickerAmountAfterKey(value, 'back'), '42.7');
    expect(stickerAmountAfterKey(value, 'clear'), '');
    expect(stickerAmountAfterKey('999999999', '1'), '999999999');
    expect(stickerAmountAfterKey('999999999', '.'), '999999999.');
    expect(stickerAmountAfterKey('999999999.99', '1'), '999999999.99');
  });

  testWidgets('sticker amount pad responds to taps and clear', (tester) async {
    PocketThemeStore.instance.active.value = PocketThemeSpec.presets.firstWhere(
      (theme) => theme.name == 'Sticker Zine',
    );
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StickerAmountPad(
            controller: controller,
            enabled: true,
            animate: false,
          ),
        ),
      ),
    );
    for (final key in ['4', '2', '.', '7', '5']) {
      await tester.tap(find.text(key));
      await tester.pump();
    }
    expect(controller.text, '42.75');
    await tester.tap(find.byIcon(Icons.backspace_outlined));
    await tester.pump();
    expect(controller.text, '42.7');
    await tester.tap(find.text('Clear amount'));
    await tester.pump();
    expect(controller.text, '');
  });

  testWidgets('long amount fits a narrow phone without clipping', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final controller = TextEditingController(text: '999999999.99');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StickerAmountPad(
            controller: controller,
            enabled: true,
            animate: false,
          ),
        ),
      ),
    );
    expect(find.text('999999999.99'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
