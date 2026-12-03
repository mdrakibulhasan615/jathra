import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens/glass_tokens.dart';
import 'tokens/typography.dart';

/// Dark glass theme, Outfit (D20). [ignored]: the app is dark only.
// shortcut: dark only, T-023/T-025 remove the Brightness parameter.
ThemeData buildTheme([Brightness ignored = Brightness.dark]) {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: TextStyles.family);
  final textTheme = base.textTheme
      .copyWith(
        displaySmall: AppType.display,
        titleLarge: AppType.title,
        titleMedium: AppType.subtitle,
        bodyLarge: AppType.body,
        bodyMedium: AppType.body,
        labelLarge: AppType.label,
        bodySmall: AppType.caption,
      )
      .apply(fontFamily: TextStyles.family, bodyColor: Palette.ink, displayColor: Palette.ink);
  return base.copyWith(
    scaffoldBackgroundColor: Palette.bg,
    canvasColor: Palette.bg,
    dividerColor: Palette.rim,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    iconTheme: const IconThemeData(color: Palette.ink, size: IconSize.lg),
    colorScheme: const ColorScheme(
      brightness: Brightness.dark,
      primary: Palette.ink,
      onPrimary: Palette.onPrimary,
      secondary: Palette.ink,
      onSecondary: Palette.onPrimary,
      error: Palette.danger,
      onError: Palette.bg,
      surface: Palette.bgRaised,
      onSurface: Palette.ink,
      outline: Palette.rimStrong,
      outlineVariant: Palette.rim,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: Palette.ink),
    appBarTheme: AppBarThemeData(
      backgroundColor: Palette.bg,
      foregroundColor: Palette.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      titleTextStyle: AppType.title.copyWith(color: Palette.ink),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
  );
}
