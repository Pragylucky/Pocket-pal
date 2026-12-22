import 'dart:ui';

import 'theme_spec.dart';

Color get ink => PocketThemeStore.instance.active.value.ink;
Color get violet => PocketThemeStore.instance.active.value.accent;
Color get lavender => PocketThemeStore.instance.active.value.soft;
Color get paper => PocketThemeStore.instance.active.value.background;
Color get muted => PocketThemeStore.instance.active.value.muted;
Color get surface => PocketThemeStore.instance.active.value.surface;
double themedRadius(double standard) =>
    standard * PocketThemeStore.instance.active.value.cornerRadius / 24;
double themedSpacing(double standard) =>
    standard * PocketThemeStore.instance.active.value.spacingDensity;
Color get heroCard => PocketThemeStore.instance.active.value.isDark
    ? PocketThemeStore.instance.active.value.surface
    : PocketThemeStore.instance.active.value.ink;
