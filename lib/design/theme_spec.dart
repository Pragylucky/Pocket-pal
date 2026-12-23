import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';

import '../data/ledger_database.dart';

/// Portable, offline theme format. Financial data is never part of a theme.
class PocketThemeSpec {
  const PocketThemeSpec({
    required this.name,
    required this.background,
    required this.surface,
    required this.ink,
    required this.accent,
    required this.soft,
    required this.muted,
    required this.fontScale,
    required this.cornerRadius,
    required this.spacingDensity,
    required this.motionScale,
    this.visualStyle = 'standard',
  });

  final String name;
  final Color background;
  final Color surface;
  final Color ink;
  final Color accent;
  final Color soft;
  final Color muted;
  final double fontScale;
  final double cornerRadius;
  final double spacingDensity;
  final double motionScale;

  /// Only changes decoration. Ledger and navigation behavior stay the same.
  final String visualStyle;

  static final presets = <PocketThemeSpec>[
    const PocketThemeSpec(
      name: 'Pocket Classic',
      background: Color(0xFFFAF6F2),
      surface: Color(0xFFFFFFFF),
      ink: Color(0xFF30263E),
      accent: Color(0xFF7051B5),
      soft: Color(0xFFEDE4FA),
      muted: Color(0xFF766D7C),
      fontScale: 1,
      cornerRadius: 24,
      spacingDensity: 1,
      motionScale: 1,
    ),
    const PocketThemeSpec(
      name: 'Candy Cloud',
      background: Color(0xFFFFF5EE),
      surface: Color(0xFFFFFDF9),
      ink: Color(0xFF3D2B38),
      accent: Color(0xFF9E3E70),
      soft: Color(0xFFFAE7F0),
      muted: Color(0xFF786873),
      fontScale: 1,
      cornerRadius: 28,
      spacingDensity: 1.06,
      motionScale: 1,
    ),
    const PocketThemeSpec(
      name: 'Night Library',
      background: Color(0xFF211B29),
      surface: Color(0xFF31283B),
      ink: Color(0xFFF8F2FA),
      accent: Color(0xFFD3B4FF),
      soft: Color(0xFF483754),
      muted: Color(0xFFCCBED1),
      fontScale: 1,
      cornerRadius: 18,
      spacingDensity: 1,
      motionScale: .8,
    ),
    const PocketThemeSpec(
      name: 'Plain & Clear',
      background: Color(0xFFF7F7F4),
      surface: Color(0xFFFFFFFF),
      ink: Color(0xFF22272B),
      accent: Color(0xFF285C63),
      soft: Color(0xFFE5EEED),
      muted: Color(0xFF586167),
      fontScale: 1.08,
      cornerRadius: 12,
      spacingDensity: 1.1,
      motionScale: .4,
    ),
    const PocketThemeSpec(
      name: 'Moonlit Academy',
      background: Color(0xFF101E2B),
      surface: Color(0xFF1D3141),
      ink: Color(0xFFFFF3D9),
      accent: Color(0xFFF6CE81),
      soft: Color(0xFF30485B),
      muted: Color(0xFFCBD7DD),
      fontScale: 1.04,
      cornerRadius: 14,
      spacingDensity: 1.06,
      motionScale: .85,
    ),
    const PocketThemeSpec(
      name: 'Ink Pop',
      background: Color(0xFFFFF2C8),
      surface: Color(0xFFFFFDF6),
      ink: Color(0xFF1C2043),
      accent: Color(0xFFB51F46),
      soft: Color(0xFFFFD668),
      muted: Color(0xFF50475C),
      fontScale: 1.04,
      cornerRadius: 8,
      spacingDensity: .92,
      motionScale: 1,
    ),
    const PocketThemeSpec(
      name: 'Mint Garden',
      background: Color(0xFFF1F8EE),
      surface: Color(0xFFFFFFFF),
      ink: Color(0xFF213D30),
      accent: Color(0xFF246744),
      soft: Color(0xFFDCEFE2),
      muted: Color(0xFF4C6156),
      fontScale: 1,
      cornerRadius: 30,
      spacingDensity: 1.08,
      motionScale: .9,
    ),
    const PocketThemeSpec(
      name: 'Retro Arcade',
      background: Color(0xFF101125),
      surface: Color(0xFF222343),
      ink: Color(0xFFFAF4FF),
      accent: Color(0xFF55DFD0),
      soft: Color(0xFF35365D),
      muted: Color(0xFFC4C6DB),
      fontScale: 1,
      cornerRadius: 8,
      spacingDensity: .9,
      motionScale: 1,
    ),
    const PocketThemeSpec(
      name: 'Warm Paper',
      background: Color(0xFFF8F0E2),
      surface: Color(0xFFFFFCF4),
      ink: Color(0xFF33271B),
      accent: Color(0xFF864421),
      soft: Color(0xFFF1E2CC),
      muted: Color(0xFF695846),
      fontScale: 1.05,
      cornerRadius: 12,
      spacingDensity: 1.06,
      motionScale: .5,
    ),
    const PocketThemeSpec(
      name: 'Clear View',
      background: Color(0xFFF2F6FB),
      surface: Color(0xFFFFFFFF),
      ink: Color(0xFF101828),
      accent: Color(0xFF143F90),
      soft: Color(0xFFDCE8FA),
      muted: Color(0xFF384760),
      fontScale: 1.3,
      cornerRadius: 12,
      spacingDensity: 1.15,
      motionScale: 0,
    ),
    const PocketThemeSpec(
      name: 'Sticker Zine',
      background: Color(0xFFB9A6FF),
      surface: Color(0xFFFBF8FF),
      ink: Color(0xFF17121F),
      accent: Color(0xFF831044),
      soft: Color(0xFFFFE3F0),
      muted: Color(0xFF493C56),
      fontScale: 1.04,
      cornerRadius: 20,
      spacingDensity: 1.04,
      motionScale: 1,
      visualStyle: 'sticker',
    ),
  ];

  bool get isDark => background.computeLuminance() < .25;
  bool get isSticker => visualStyle == 'sticker';

  PocketThemeSpec copyWith({
    String? name,
    Color? background,
    Color? surface,
    Color? ink,
    Color? accent,
    Color? soft,
    Color? muted,
    double? fontScale,
    double? cornerRadius,
    double? spacingDensity,
    double? motionScale,
    String? visualStyle,
  }) => PocketThemeSpec(
    name: name ?? this.name,
    background: background ?? this.background,
    surface: surface ?? this.surface,
    ink: ink ?? this.ink,
    accent: accent ?? this.accent,
    soft: soft ?? this.soft,
    muted: muted ?? this.muted,
    fontScale: fontScale ?? this.fontScale,
    cornerRadius: cornerRadius ?? this.cornerRadius,
    spacingDensity: spacingDensity ?? this.spacingDensity,
    motionScale: motionScale ?? this.motionScale,
    visualStyle: visualStyle ?? this.visualStyle,
  );

  Map<String, Object> toJson() => {
    'schemaVersion': 1,
    'name': name,
    'tokens': {
      'colors': {
        'background': _hex(background),
        'surface': _hex(surface),
        'ink': _hex(ink),
        'accent': _hex(accent),
        'soft': _hex(soft),
        'muted': _hex(muted),
      },
      'fontScale': fontScale,
      'cornerRadius': cornerRadius,
      'spacingDensity': spacingDensity,
      'motionScale': motionScale,
      if (visualStyle != 'standard') 'visualStyle': visualStyle,
    },
  };

  String toPrettyJson() => const JsonEncoder.withIndent('  ').convert(toJson());

  static PocketThemeSpec fromJsonString(
    String source, {
    bool requireFullContrast = true,
  }) {
    if (source.length > 8192) {
      throw const FormatException('Theme file is too large.');
    }
    final data = jsonDecode(source);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Theme must be a JSON object.');
    }
    _keys(data, {'schemaVersion', 'name', 'tokens'});
    if (data['schemaVersion'] != 1) {
      throw const FormatException('Unsupported theme version.');
    }
    final name = data['name'];
    if (name is! String || name.trim().isEmpty || name.length > 40) {
      throw const FormatException('Theme name must be 1–40 characters.');
    }
    final tokens = data['tokens'];
    if (tokens is! Map<String, dynamic>) {
      throw const FormatException('Missing tokens.');
    }
    _keysWithOptional(
      tokens,
      {'colors', 'fontScale', 'cornerRadius', 'spacingDensity', 'motionScale'},
      {'visualStyle'},
    );
    final visualStyle = tokens['visualStyle'] ?? 'standard';
    if (visualStyle != 'standard' && visualStyle != 'sticker') {
      throw const FormatException('Unknown visual style.');
    }
    final colors = tokens['colors'];
    if (colors is! Map<String, dynamic>) {
      throw const FormatException('Missing colors.');
    }
    _keys(colors, {'background', 'surface', 'ink', 'accent', 'soft', 'muted'});
    final spec = PocketThemeSpec(
      name: name.trim(),
      background: _color(colors['background']),
      surface: _color(colors['surface']),
      ink: _color(colors['ink']),
      accent: _color(colors['accent']),
      soft: _color(colors['soft']),
      muted: _color(colors['muted']),
      fontScale: _number(tokens['fontScale'], .85, 1.3, 'fontScale'),
      cornerRadius: _number(tokens['cornerRadius'], 8, 32, 'cornerRadius'),
      spacingDensity: _number(
        tokens['spacingDensity'],
        .8,
        1.2,
        'spacingDensity',
      ),
      motionScale: _number(tokens['motionScale'], 0, 1, 'motionScale'),
      visualStyle: visualStyle as String,
    );
    if (_contrast(spec.ink, spec.surface) < 4.5 ||
        _contrast(spec.ink, spec.background) < 4.5 ||
        (requireFullContrast && _contrast(spec.ink, spec.soft) < 4.5)) {
      throw const FormatException(
        'Main text needs more contrast against the background, surface and soft colors.',
      );
    }
    if (requireFullContrast &&
        (_contrast(spec.accent, spec.surface) < 4.5 ||
            _contrast(spec.accent, spec.background) < 4.5 ||
            _contrast(spec.accent, spec.soft) < 4.5)) {
      throw const FormatException(
        'Accent needs more contrast against the background, surface and soft colors.',
      );
    }
    if (requireFullContrast &&
        (_contrast(spec.muted, spec.surface) < 4.5 ||
            _contrast(spec.muted, spec.background) < 4.5)) {
      throw const FormatException(
        'Secondary text needs more contrast against the background and surface colors.',
      );
    }
    return spec;
  }
}

class PocketThemeStore {
  PocketThemeStore._();
  static final instance = PocketThemeStore._();
  final active = ValueNotifier<PocketThemeSpec>(PocketThemeSpec.presets.first);

  Future<void> load() async {
    try {
      final saved = await LedgerDatabase.instance.setting('theme.v1');
      active.value = saved == null
          ? PocketThemeSpec.presets.first
          // Keep palettes already saved by earlier builds. New imports and
          // edits are checked against all text contrasts before saving.
          : PocketThemeSpec.fromJsonString(saved, requireFullContrast: false);
    } catch (_) {
      active.value = PocketThemeSpec.presets.first;
    }
  }

  Future<void> save(PocketThemeSpec spec) async {
    final validated = PocketThemeSpec.fromJsonString(spec.toPrettyJson());
    await LedgerDatabase.instance.setSetting(
      'theme.v1',
      validated.toPrettyJson(),
    );
    active.value = validated;
  }
}

void _keys(Map<String, dynamic> data, Set<String> expected) {
  if (data.keys.toSet().difference(expected).isNotEmpty ||
      expected.difference(data.keys.toSet()).isNotEmpty) {
    throw const FormatException('Theme has missing or unknown fields.');
  }
}

void _keysWithOptional(
  Map<String, dynamic> data,
  Set<String> required,
  Set<String> optional,
) {
  final actual = data.keys.toSet();
  if (actual.difference(required.union(optional)).isNotEmpty ||
      required.difference(actual).isNotEmpty) {
    throw const FormatException('Theme has missing or unknown fields.');
  }
}

double _number(Object? value, double min, double max, String name) {
  if (value is! num || !value.isFinite || value < min || value > max) {
    throw FormatException('$name must be between $min and $max.');
  }
  return value.toDouble();
}

Color _color(Object? value) {
  if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
    throw const FormatException('Colors must use #RRGGBB.');
  }
  return Color(int.parse(value.substring(1), radix: 16) | 0xFF000000);
}

String _hex(Color color) =>
    '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

double _contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + .05) / (math.min(x, y) + .05);
}
