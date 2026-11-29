import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens/colors.dart';
import 'tokens/typography.dart';

ThemeData buildTheme(Brightness brightness) {
  final c = AppColors.forBrightness(brightness);
  final base = ThemeData(brightness: brightness, useMaterial3: true);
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
      .apply(fontFamily: AppType.family, bodyColor: c.text, displayColor: c.text);
  return base.copyWith(
    scaffoldBackgroundColor: c.background,
    canvasColor: c.background,
    dividerColor: c.outline,
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.primary,
      onPrimary: c.onPrimary,
      secondary: c.primary,
      onSecondary: c.onPrimary,
      error: c.error,
      onError: c.onPrimary,
      surface: c.surface,
      onSurface: c.text,
      outline: c.outlineStrong,
      outlineVariant: c.outline,
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: c.background,
      foregroundColor: c.text,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      titleTextStyle: AppType.title.copyWith(color: c.text),
      systemOverlayStyle: brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
    ),
  );
}
