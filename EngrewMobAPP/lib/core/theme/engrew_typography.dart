import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Locale-aware typography honoring Engrew's Hebrew & Arabic optical rules
/// verified in `frontend/src/index.css`:
/// - **Hebrew (`he`)**: `Assistant` / `Rubik`, **MAX weight clamped at `w700`**,
///   `+0.01em` tracking, `height >= 1.45` so Nikud diacritics and counters stay crisp.
/// - **Arabic (`ar`)**: `Cairo`, `height >= 1.50` so tall ascenders never clip.
/// - **English (`en`)**: `Inter` with tabular numerals for timers & balances.
abstract final class EngrewTypography {
  static TextTheme buildTextTheme({
    required Locale locale,
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final primaryColor = isDark
        ? const Color(0xFFF8FAFC)
        : const Color(0xFF0F172A);
    final secondaryColor = isDark
        ? const Color(0xFF94A3B8)
        : const Color(0xFF475569);

    final code = locale.languageCode;
    final isHebrew = code == 'he';
    final isArabic = code == 'ar';

    FontWeight clampWeight(FontWeight weight) {
      if (isHebrew && weight.value > FontWeight.w700.value) {
        return FontWeight.w700;
      }
      return weight;
    }

    TextStyle baseStyle({
      required double size,
      required double height,
      required FontWeight weight,
      required Color color,
      double letterSpacing = 0,
      bool tabular = false,
    }) {
      final adjustedWeight = clampWeight(weight);
      final adjustedSpacing = isHebrew ? (letterSpacing + 0.15) : letterSpacing;
      final adjustedHeight = isArabic && height < 1.5
          ? 1.5
          : (isHebrew && height < 1.42 ? 1.45 : height);
      final features = tabular
          ? const [FontFeature.tabularFigures()]
          : const <FontFeature>[];

      if (isHebrew) {
        return GoogleFonts.assistant(
          fontSize: size,
          height: adjustedHeight,
          fontWeight: adjustedWeight,
          color: color,
          letterSpacing: adjustedSpacing,
          fontFeatures: features,
        );
      }
      if (isArabic) {
        return GoogleFonts.cairo(
          fontSize: size,
          height: adjustedHeight,
          fontWeight: adjustedWeight,
          color: color,
          letterSpacing: adjustedSpacing,
          fontFeatures: features,
        );
      }
      return GoogleFonts.inter(
        fontSize: size,
        height: adjustedHeight,
        fontWeight: adjustedWeight,
        color: color,
        letterSpacing: adjustedSpacing,
        fontFeatures: features,
      );
    }

    return TextTheme(
      displaySmall: baseStyle(
        size: 32,
        height: 1.2,
        weight: FontWeight.w800,
        color: primaryColor,
        letterSpacing: -0.4,
      ),
      headlineMedium: baseStyle(
        size: 24,
        height: 1.28,
        weight: FontWeight.w700,
        color: primaryColor,
        letterSpacing: -0.2,
        tabular: true,
      ),
      titleLarge: baseStyle(
        size: 20,
        height: 1.32,
        weight: FontWeight.w700,
        color: primaryColor,
      ),
      titleMedium: baseStyle(
        size: 17,
        height: 1.38,
        weight: FontWeight.w600,
        color: primaryColor,
      ),
      bodyLarge: baseStyle(
        size: 16,
        height: 1.5,
        weight: FontWeight.w400,
        color: primaryColor,
      ),
      bodyMedium: baseStyle(
        size: 14,
        height: 1.45,
        weight: FontWeight.w400,
        color: secondaryColor,
      ),
      labelLarge: baseStyle(
        size: 14,
        height: 1.25,
        weight: FontWeight.w600,
        color: primaryColor,
      ),
      labelSmall: baseStyle(
        size: 11,
        height: 1.2,
        weight: FontWeight.w600,
        color: secondaryColor,
        tabular: true,
      ),
    );
  }
}
