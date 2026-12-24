import 'package:flutter/material.dart';

/// Verified Engrew brand palette extracted from `frontend/tailwind.config.js`
/// paired with Light/Dark Slate semantic tokens.
abstract final class EngrewColors {
  // Primary: Deep Mediterranean Teal
  static const Color teal50 = Color(0xFFF0F8FA);
  static const Color teal100 = Color(0xFFDAF0F5);
  static const Color teal200 = Color(0xFFBAE1EC);
  static const Color teal300 = Color(0xFF8CCBE0);
  static const Color teal400 = Color(0xFF4DA7C5);
  static const Color teal500 = Color(0xFF1B86A8);
  static const Color teal600 = Color(0xFF136B89);
  static const Color teal700 = Color(0xFF105670);
  static const Color teal800 = Color(0xFF0C4A60); // Core Logo Teal
  static const Color teal900 = Color(0xFF083747);
  static const Color teal950 = Color(0xFF04222D);

  // Secondary / Accent: Sunlit Golden Olive
  static const Color olive50 = Color(0xFFF7FAEE);
  static const Color olive100 = Color(0xFFECF3D9);
  static const Color olive200 = Color(0xFFDCE8B6);
  static const Color olive300 = Color(0xFFC5D889);
  static const Color olive400 = Color(0xFFABC55F);
  static const Color olive500 = Color(0xFF8EA53D); // Core Logo Olive
  static const Color olive600 = Color(0xFF758C2E);
  static const Color olive700 = Color(0xFF5A6D25);
  static const Color olive800 = Color(0xFF485721);
  static const Color olive900 = Color(0xFF3C491E);
  static const Color olive950 = Color(0xFF1F270D);

  // Slate Neutrals — Light & Dark
  static const Color slate50 = Color(0xFFF8FAFC);
  static const Color slate100 = Color(0xFFF1F5F9);
  static const Color slate200 = Color(0xFFE2E8F0);
  static const Color slate400 = Color(0xFF94A3B8);
  static const Color slate600 = Color(0xFF475569);
  static const Color slate750 = Color(0xFF263346);
  static const Color slate800 = Color(0xFF1E293B);
  static const Color slate850 = Color(0xFF141E30);
  static const Color slate900 = Color(0xFF0F172A);
  static const Color slate950 = Color(0xFF020617);

  // Semantic Status Tokens
  static const Color liveLight = Color(0xFF10B981);
  static const Color liveDark = Color(0xFF34D399);
  static const Color warningLight = Color(0xFFF59E0B);
  static const Color warningDark = Color(0xFFFBBF24);
  static const Color dangerLight = Color(0xFFEF4444);
  static const Color dangerDark = Color(0xFFF87171);

  // Store Rarity Tokens
  static const Color rarityCommon = Color(0xFF64748B);
  static const Color rarityRare = Color(0xFF0EA5E9);
  static const Color rarityEpic = Color(0xFFA855F7);
  static const Color rarityLegendary = Color(0xFFF59E0B);

  // Adaptive Metallic Gold Tokens (high-contrast antique bronze in Light Mode!)
  static Color goldText(Brightness brightness) => brightness == Brightness.dark
      ? const Color(0xFFF6DE96)
      : const Color(0xFF8A620A);

  static Color goldAccent(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFFD4AF37)
      : const Color(0xFFB4840C);

  static Color mutedText(Brightness brightness) => brightness == Brightness.dark
      ? Colors.white.withValues(alpha: 0.68)
      : slate600;
}
