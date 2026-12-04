import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens/glass_tokens.dart';

/// Dark glass theme, Outfit (D20). The app is dark only.
ThemeData buildTheme() {
  final base = ThemeData(brightness: Brightness.dark, useMaterial3: true, fontFamily: TextStyles.family);
  final textTheme = base.textTheme
      .copyWith(
        displaySmall: TextStyles.pageTitle,
        titleLarge: TextStyles.title,
        titleMedium: TextStyles.headline,
        bodyLarge: TextStyles.body,
        bodyMedium: TextStyles.body,
        labelLarge: TextStyles.chip,
        bodySmall: TextStyles.bodySm.copyWith(fontSize: 12, height: 1.35),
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
    // Floating, opaque (a snack has no glass: it moves with Material's own fade). The Shell lifts it above the pill.
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.bgRaised,
      contentTextStyle: TextStyles.body,
      actionTextColor: Palette.warning,
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(Gap.edge, Gap.x2, Gap.edge, Gap.x4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Corners.md),
        side: const BorderSide(color: Palette.rim, width: Line.hairline),
      ),
    ),
    appBarTheme: AppBarThemeData(
      backgroundColor: Palette.bg,
      foregroundColor: Palette.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      titleTextStyle: TextStyles.title,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
  );
}
