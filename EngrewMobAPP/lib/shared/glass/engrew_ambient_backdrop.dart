import 'package:flutter/material.dart';

import '../../core/theme/engrew_colors.dart';

/// Shared ambient Mediterranean Teal & Golden Olive aurora backdrop used
/// across all authenticated screens so **Liquid Glass** cards and floating
/// navigation capsules refract rich depth in both Light and Dark modes.
class EngrewAmbientBackdrop extends StatelessWidget {
  const EngrewAmbientBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        // Rasterize static ambient gradient + glow orbs once via RepaintBoundary
        Positioned.fill(
          child: RepaintBoundary(
            child: IgnorePointer(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? const [
                                  Color(0xFF020D13),
                                  Color(0xFF06212C),
                                  Color(0xFF03141B),
                                ]
                              : const [
                                  Color(0xFFE5F1F5),
                                  Color(0xFFDCECF1),
                                  Color(0xFFF3EFE2),
                                ],
                        ),
                      ),
                    ),
                  ),
                  // Top-end luminous Teal glow orb
                  PositionedDirectional(
                    top: -90,
                    end: -70,
                    child: Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            EngrewColors.teal500.withValues(
                              alpha: isDark ? 0.32 : 0.22,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Mid-start warm Golden Olive accent orb
                  PositionedDirectional(
                    top: 240,
                    start: -90,
                    child: Container(
                      width: 240,
                      height: 240,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            EngrewColors.olive500.withValues(
                              alpha: isDark ? 0.18 : 0.18,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Bottom metallic gold whisper behind floating glass tab bar
                  Positioned(
                    bottom: -100,
                    left: 40,
                    right: 40,
                    child: Container(
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            const Color(0xFFD4AF37)
                                .withValues(alpha: isDark ? 0.14 : 0.09),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
