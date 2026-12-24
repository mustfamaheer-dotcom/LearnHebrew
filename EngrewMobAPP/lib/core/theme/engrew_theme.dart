import 'package:flutter/material.dart';

import 'engrew_colors.dart';
import 'engrew_typography.dart';
import 'liquid_glass.dart';

/// Builds adaptive Light & Dark [ThemeData] matching Engrew's brand identity
/// with iOS Liquid Glass and Android Material 3 Expressive surface defaults.
abstract final class EngrewTheme {
  static ThemeData light({required Locale locale}) =>
      _build(brightness: Brightness.light, locale: locale);

  static ThemeData dark({required Locale locale}) =>
      _build(brightness: Brightness.dark, locale: locale);

  static ThemeData _build({
    required Brightness brightness,
    required Locale locale,
  }) {
    final isDark = brightness == Brightness.dark;
    final textTheme = EngrewTypography.buildTextTheme(
      locale: locale,
      brightness: brightness,
    );

    final colorScheme = isDark
        ? const ColorScheme.dark(
            primary: EngrewColors.teal400,
            onPrimary: EngrewColors.slate950,
            primaryContainer: EngrewColors.teal900,
            onPrimaryContainer: EngrewColors.teal100,
            secondary: EngrewColors.olive400,
            onSecondary: EngrewColors.olive950,
            secondaryContainer: EngrewColors.olive900,
            onSecondaryContainer: EngrewColors.olive100,
            surface: EngrewColors.slate900,
            onSurface: EngrewColors.slate50,
            surfaceContainerHighest: EngrewColors.slate750,
            outline: EngrewColors.slate800,
            error: EngrewColors.dangerDark,
          )
        : const ColorScheme.light(
            primary: EngrewColors.teal800,
            onPrimary: Colors.white,
            primaryContainer: EngrewColors.teal100,
            onPrimaryContainer: EngrewColors.teal950,
            secondary: EngrewColors.olive500,
            onSecondary: Colors.white,
            secondaryContainer: EngrewColors.olive100,
            onSecondaryContainer: EngrewColors.olive900,
            surface: Colors.white,
            onSurface: EngrewColors.slate900,
            surfaceContainerHighest: EngrewColors.slate100,
            outline: EngrewColors.slate200,
            error: EngrewColors.dangerLight,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: isDark
          ? EngrewColors.slate950
          : EngrewColors.slate50,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1.5,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: isDark ? EngrewColors.slate900 : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(EngrewRadii.lg),
          side: BorderSide(
            color: isDark ? EngrewColors.slate800 : EngrewColors.slate200,
          ),
        ),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? EngrewColors.slate850 : EngrewColors.slate100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EngrewRadii.md),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EngrewRadii.md),
          borderSide: BorderSide(
            color: isDark ? EngrewColors.slate800 : EngrewColors.slate200,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(EngrewRadii.md),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: EngrewSpacing.lg,
          vertical: EngrewSpacing.md,
        ),
      ),
    );
  }
}
