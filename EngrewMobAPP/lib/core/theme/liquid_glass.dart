import 'dart:ui';

import 'package:flutter/material.dart';

/// Shared spacing, radius, and iOS 26 Liquid Glass material recipes.
abstract final class EngrewSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

abstract final class EngrewRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;
  static const double pill = 999;
}

abstract final class LiquidGlassTokens {
  static const double islandBlurSigma = 22;
  static const double sheetBlurSigma = 26;

  static ImageFilter blur(double sigma) =>
      ImageFilter.blur(sigmaX: sigma, sigmaY: sigma);

  static Gradient surfaceGradient(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xBF0F172A), // 75% Slate-900
          Color(0xA6083747), // 65% Teal-900
        ],
      );
    }
    return const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xCCFFFFFF), // 80% White
        Color(0xA8F0F8FA), // 66% Teal-50
      ],
    );
  }

  static Color rimBorderColor(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0x38FFFFFF)
      : const Color(0xA6FFFFFF);

  static List<BoxShadow> islandShadows(Brightness brightness) => [
    BoxShadow(
      color: brightness == Brightness.dark
          ? const Color(0x40020617)
          : const Color(0x1F04222D),
      blurRadius: 28,
      offset: const Offset(0, 10),
    ),
  ];
}
