import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: isDark ? const Color(0xFFF6DE96) : EngrewColors.teal900,
        unselectedLabelColor: isDark
            ? Colors.white.withValues(alpha: 0.64)
            : EngrewColors.slate600,
        indicatorColor: isDark
            ? const Color(0xFFD4AF37)
            : EngrewColors.olive600,
        labelStyle: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        unselectedLabelStyle: textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w500,
        ),
        dividerColor: isDark
            ? Colors.white.withValues(alpha: 0.1)
            : EngrewColors.teal900.withValues(alpha: 0.12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.white.withValues(alpha: 0.92),
        selectedColor: isDark ? EngrewColors.teal500 : EngrewColors.teal800,
        secondarySelectedColor: isDark
            ? EngrewColors.teal500
            : EngrewColors.teal800,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        selectedShadowColor: Colors.transparent,
        elevation: 0,
        pressElevation: 0,
        showCheckmark: false,
        checkmarkColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        labelPadding: const EdgeInsets.symmetric(horizontal: 4),
        shape: const StadiumBorder(),
        labelStyle: (textTheme.labelMedium ?? const TextStyle(fontSize: 13))
            .copyWith(
              color: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return isDark ? EngrewColors.slate100 : EngrewColors.teal950;
              }),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.1,
            ),
        secondaryLabelStyle:
            (textTheme.labelMedium ?? const TextStyle(fontSize: 13)).copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.1,
            ),
        side: WidgetStateBorderSide.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return BorderSide(
            color: selected
                ? (isDark ? EngrewColors.teal400 : EngrewColors.teal800)
                : (isDark
                      ? Colors.white.withValues(alpha: 0.18)
                      : EngrewColors.teal800.withValues(alpha: 0.22)),
            width: selected ? 1.2 : 1.0,
          );
        }),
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
