import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/auth_controller.dart';

/// Marks whether the 3-second cinematic app opening animation has completed
/// for the current app session.
final introCompletedProvider = NotifierProvider<IntroCompletedController, bool>(
  IntroCompletedController.new,
);

class IntroCompletedController extends Notifier<bool> {
  @override
  bool build() => false;

  void markDone() => state = true;
}

/// 3-Second Cinematic Opening Splash Screen:
/// - Breathing Mediterranean Teal & Metallic Gold orbital aura
/// - Theme-adaptive Engrew logo spring entrance with subtle gold shimmer
/// - Animated tagline & sleek 3s progress bar transitioning cleanly to Login
class SplashIntroScreen extends ConsumerStatefulWidget {
  const SplashIntroScreen({super.key});

  @override
  ConsumerState<SplashIntroScreen> createState() => _SplashIntroScreenState();
}

class _SplashIntroScreenState extends ConsumerState<SplashIntroScreen>
    with TickerProviderStateMixin {
  late final AnimationController _mainCtrl;
  late final AnimationController _orbitCtrl;
  Timer? _navTimer;

  static const Color _goldLight = Color(0xFFF6DE96);
  static const Color _goldMid = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _mainCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..forward();
    _orbitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _navTimer = Timer(const Duration(milliseconds: 3000), _finishIntro);
  }

  void _finishIntro() {
    if (!mounted) return;
    ref.read(introCompletedProvider.notifier).markDone();
    final authState = ref.read(authControllerProvider);
    if (authState is AuthAuthenticated) {
      context.go(
        authState.user.mustChangePw
            ? AppRoutes.forceChangePassword
            : AppRoutes.homeForRole(authState.user.role),
      );
    } else {
      context.go(AppRoutes.login);
    }
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _mainCtrl.dispose();
    _orbitCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final logoScale = Tween<double>(begin: 0.72, end: 1.0).animate(
      CurvedAnimation(
        parent: _mainCtrl,
        curve: const Interval(0.0, 0.48, curve: Curves.easeOutBack),
      ),
    );
    final logoOpacity = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.0, 0.36, curve: Curves.easeOut),
    );
    final textFade = CurvedAnimation(
      parent: _mainCtrl,
      curve: const Interval(0.32, 0.68, curve: Curves.easeOutCubic),
    );
    final textSlide =
        Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _mainCtrl,
            curve: const Interval(0.32, 0.68, curve: Curves.easeOutCubic),
          ),
        );

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF020C11),
                    Color(0xFF062532),
                    Color(0xFF031720),
                  ]
                : const [
                    Color(0xFFF8FBFD),
                    Color(0xFFE7F3F7),
                    Color(0xFFFDFBF6),
                  ],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Rotating subtle gold & teal orbital halo
            AnimatedBuilder(
              animation: _orbitCtrl,
              builder: (_, _) => CustomPaint(
                size: const Size(310, 310),
                painter: _SplashOrbitPainter(
                  angle: _orbitCtrl.value * 2 * math.pi,
                  isDark: isDark,
                ),
              ),
            ),

            // Logo + Tagline + Progress Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: logoOpacity,
                    child: ScaleTransition(
                      scale: logoScale,
                      child: Image.asset(
                        isDark
                            ? 'assets/images/engrew_logo_mark_dark.png'
                            : 'assets/images/engrew_logo_mark.png',
                        height: 185,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  FadeTransition(
                    opacity: textFade,
                    child: SlideTransition(
                      position: textSlide,
                      child: Column(
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [_goldMid, _goldLight, _goldMid],
                            ).createShader(bounds),
                            child: Text(
                              l10n.appSubtitle,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                color: isDark
                                    ? Colors.white
                                    : EngrewColors.teal900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 26),
                          // Sleek 3-second animated gold progress bar
                          SizedBox(
                            width: 148,
                            height: 3.5,
                            child: AnimatedBuilder(
                              animation: _mainCtrl,
                              builder: (_, _) => ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: _mainCtrl.value,
                                  backgroundColor: isDark
                                      ? Colors.white.withValues(alpha: 0.14)
                                      : EngrewColors.teal800.withValues(
                                          alpha: 0.12,
                                        ),
                                  valueColor: const AlwaysStoppedAnimation(
                                    _goldMid,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashOrbitPainter extends CustomPainter {
  _SplashOrbitPainter({required this.angle, required this.isDark});

  final double angle;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.46;
    final innerR = size.width * 0.36;

    // Outer ambient ring
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..color = (isDark ? EngrewColors.teal400 : EngrewColors.teal700)
            .withValues(alpha: isDark ? 0.16 : 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Inner metallic gold sweeping arc
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final arcRect = Rect.fromCircle(center: Offset.zero, radius: innerR);
    canvas.drawArc(
      arcRect,
      0,
      math.pi * 0.85,
      false,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x00D4AF37), Color(0xFFD4AF37), Color(0xFFF6DE96)],
        ).createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      arcRect,
      math.pi * 1.15,
      math.pi * 0.45,
      false,
      Paint()
        ..color = EngrewColors.teal400.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SplashOrbitPainter old) =>
      old.angle != angle || old.isDark != isDark;
}
