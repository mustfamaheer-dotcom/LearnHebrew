import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/theme/liquid_glass.dart';

/// Platform-adaptive translucent **iOS 26 Liquid Glass** surface.
///
/// Automatically falls back to an opaque Material 3 surface when:
/// - running on Android (honoring Material 3 Expressive surface conventions), or
/// - OS **High Contrast / Reduce Transparency** accessibility mode is active.
class LiquidGlassSurface extends StatelessWidget {
  const LiquidGlassSurface({
    super.key,
    required this.child,
    this.borderRadius = EngrewRadii.xl,
    this.blurSigma = LiquidGlassTokens.islandBlurSigma,
    this.padding = const EdgeInsets.all(EngrewSpacing.lg),
    this.forceGlass = false,
    this.enableBlur = false,
  });

  final Widget child;
  final double borderRadius;
  final double blurSigma;
  final EdgeInsetsGeometry padding;
  final bool forceGlass;

  /// Real GPU [BackdropFilter] is reserved for floating chrome (tab bars,
  /// dialogs, sticky bars) to keep scrollable lists and route transitions at
  /// 60–120 FPS. Standard cards use the same frosted translucent gradient,
  /// luminous rim border, and soft island shadows without per-card `saveLayer`.
  final bool enableBlur;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;
    final highContrast = MediaQuery.highContrastOf(context);
    final isApple =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
    final useGlassStyle = !highContrast && (isApple || forceGlass);
    final radius = BorderRadius.circular(borderRadius);

    if (!useGlassStyle) {
      return Container(
        padding: padding,
        decoration: BoxDecoration(
          color: brightness == Brightness.dark
              ? EngrewColors.slate900
              : Colors.white,
          borderRadius: radius,
          border: Border.all(
            color: brightness == Brightness.dark
                ? EngrewColors.slate800
                : EngrewColors.slate200,
          ),
        ),
        child: child,
      );
    }

    final innerCard = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LiquidGlassTokens.surfaceGradient(brightness),
        borderRadius: radius,
        border: Border.all(
          color: LiquidGlassTokens.rimBorderColor(brightness),
          width: 1,
        ),
      ),
      child: child,
    );

    if (!enableBlur) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: LiquidGlassTokens.islandShadows(brightness),
        ),
        child: innerCard,
      );
    }

    return RepaintBoundary(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: LiquidGlassTokens.islandShadows(brightness),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: LiquidGlassTokens.blur(blurSigma),
            child: innerCard,
          ),
        ),
      ),
    );
  }
}
