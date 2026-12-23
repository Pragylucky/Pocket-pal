import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pal/design/theme_spec.dart';

void main() {
  test('every bundled theme round trips through portable JSON', () {
    for (final preset in PocketThemeSpec.presets) {
      final restored = PocketThemeSpec.fromJsonString(preset.toPrettyJson());
      expect(restored.name, preset.name);
      expect(restored.background, preset.background);
      expect(restored.fontScale, preset.fontScale);
      expect(restored.visualStyle, preset.visualStyle);
    }
  });

  test(
    'theme import rejects invalid colors, unknown tokens, and low contrast',
    () {
      final source = PocketThemeSpec.presets.first.toJson();
      final tokens = source['tokens'] as Map<String, Object>;
      final colors = tokens['colors'] as Map<String, String>;

      colors['accent'] = 'red';
      expect(
        () => PocketThemeSpec.fromJsonString(jsonEncode(source)),
        throwsFormatException,
      );
      colors['accent'] = '#7051B5';
      colors['ink'] = '#FFFFFF';
      expect(
        () => PocketThemeSpec.fromJsonString(jsonEncode(source)),
        throwsFormatException,
      );
      colors['ink'] = '#30263E';
      colors['accent'] = '#FFFFFF';
      expect(
        () => PocketThemeSpec.fromJsonString(jsonEncode(source)),
        throwsFormatException,
      );
      colors['accent'] = '#7051B5';
      colors['muted'] = '#FFFFFF';
      expect(
        () => PocketThemeSpec.fromJsonString(jsonEncode(source)),
        throwsFormatException,
      );
      colors['muted'] = '#766D7C';
      tokens['unknown'] = 1;
      expect(
        () => PocketThemeSpec.fromJsonString(jsonEncode(source)),
        throwsFormatException,
      );
      tokens.remove('unknown');
      tokens['visualStyle'] = 'surprise';
      expect(
        () => PocketThemeSpec.fromJsonString(jsonEncode(source)),
        throwsFormatException,
      );
    },
  );
}
