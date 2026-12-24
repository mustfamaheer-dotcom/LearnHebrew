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
        Color(0xEBFFFFFF), // 92% Crisp White
        Color(0xD6F0F8FA), // 84% Soft Teal Mist
      ],
    );
  }

  static Color rimBorderColor(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0x38FFFFFF)
      : const Color(0x240C4A60);

  static List<BoxShadow> islandShadows(Brightness brightness) => [
    BoxShadow(
      color: brightness == Brightness.dark
          ? const Color(0x40020617)
          : const Color(0x180C4A60),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}
