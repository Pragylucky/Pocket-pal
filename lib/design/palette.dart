import 'package:flutter/painting.dart';

import 'theme_spec.dart';

Color get ink => PocketThemeStore.instance.active.value.ink;
Color get violet => PocketThemeStore.instance.active.value.accent;
Color get lavender => PocketThemeStore.instance.active.value.soft;
Color get paper => PocketThemeStore.instance.active.value.background;
Color get muted => PocketThemeStore.instance.active.value.muted;
Color get surface => PocketThemeStore.instance.active.value.surface;
bool get stickerStyle => PocketThemeStore.instance.active.value.isSticker;
double themedRadius(double standard) =>
    standard * PocketThemeStore.instance.active.value.cornerRadius / 24;
double themedSpacing(double standard) =>
    standard * PocketThemeStore.instance.active.value.spacingDensity;
Color get heroCard => PocketThemeStore.instance.active.value.isDark
    ? PocketThemeStore.instance.active.value.surface
    : stickerStyle
    ? const Color(0xFFFFE14D)
    : PocketThemeStore.instance.active.value.ink;
Color get heroForeground => stickerStyle ? ink : const Color(0xFFFFFFFF);
Color get heroSecondary =>
    stickerStyle ? ink.withValues(alpha: .78) : const Color(0xFFE2D8EE);
BoxDecoration themedCardDecoration(Color color, double radius) => BoxDecoration(
  color: color,
  borderRadius: BorderRadius.circular(radius),
  border: stickerStyle ? Border.all(color: ink, width: 2.5) : null,
  boxShadow: stickerStyle
      ? [BoxShadow(color: ink, offset: const Offset(4, 4), blurRadius: 0)]
      : null,
);
