import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../providers/auth_controller.dart';

/// Signature animated Login Screen (`S07`) faithfully crafted from the
/// Engrew brand design:
/// - Flowing Deep Mediterranean Teal & Metallic Gold ribbon waves
/// - Subtle drifting olive botanical leaves & graduation cap + books artwork
/// - Theme-adaptive Engrew logo (`Light` & `Dark` cropped transparent marks)
/// - Frosted glass credential card with square Teal icon badges
/// - Pill `Sign In` CTA with shimmering gold trim & swept gold chevron
/// - `— or —` divider replacing social icons with **`Take Placement Test`**
/// - Full Light & Dark mode support + live `429` lockout countdown
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AnimationController _entranceCtrl;
  late final AnimationController _ambientCtrl;

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;
  int? _remainingAttempts;
  int _lockoutSecondsRemaining = 0;
  Timer? _lockoutTimer;

  static const Color _goldLight = Color(0xFFF3D78A);
  static const Color _goldMid = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..forward();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _entranceCtrl.dispose();
    _ambientCtrl.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Animation<double> _staggerFade(double start, double end) {
    return CurvedAnimation(
      parent: _entranceCtrl,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Animation<Offset> _staggerSlide(double start, double end, {double y = 0.14}) {
    return Tween<Offset>(begin: Offset(0, y), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: Interval(start, end, curve: Curves.easeOutCubic),
      ),
    );
  }

  void _startLockoutCountdown(int seconds) {
    _lockoutTimer?.cancel();
    setState(() {
      _lockoutSecondsRemaining = seconds > 0 ? seconds : 900;
    });
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_lockoutSecondsRemaining <= 1) {
        timer.cancel();
        setState(() {
          _lockoutSecondsRemaining = 0;
          _errorMessage = null;
        });
      } else {
        setState(() => _lockoutSecondsRemaining--);
      }
    });
  }

  String _formatMmSs(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _submit() async {
    if (_lockoutSecondsRemaining > 0) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _errorMessage = null;
      _remainingAttempts = null;
    });

    try {
      await ref
          .read(authControllerProvider.notifier)
          .login(
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on LockoutFailure catch (e) {
      _startLockoutCountdown(e.retryAfterSeconds);
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } on UnauthorizedFailure catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _remainingAttempts = e.remainingAttempts;
        });
      }
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authControllerProvider);
    final activeLocale = ref.watch(localeProvider);
    final sessionExpired =
        authState is AuthUnauthenticated && authState.sessionExpired;
    final isLocked = _lockoutSecondsRemaining > 0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final bgBase = isDark ? const Color(0xFF021118) : const Color(0xFFF6F9FB);
    final secondaryText = isDark
        ? const Color(0xFFB7CCD4)
        : const Color(0xFF334155);

    return Scaffold(
      backgroundColor: bgBase,
      body: Stack(
        children: [
          // Animated organic Teal & Gold wave background
          Positioned.fill(
            child: AnimatedBuilder(
              animation: _ambientCtrl,
              builder: (_, _) => CustomPaint(
                painter: _LoginWavePainter(
                  isDark: isDark,
                  phase: reduceMotion ? 0 : _ambientCtrl.value,
                ),
              ),
            ),
          ),

          // Foreground Scrollable Content
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: EngrewSpacing.xl),
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: EngrewSpacing.sm),

                      // Subtle top controls: Locale cycle & Theme toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _MiniGlassChip(
                            isDark: isDark,
                            label: activeLocale.languageCode.toUpperCase(),
                            icon: Icons.language_rounded,
                            onTap: () {
                              final next = switch (activeLocale.languageCode) {
                                'en' => 'he',
                                'he' => 'ar',
                                _ => 'en',
                              };
                              ref
                                  .read(localeProvider.notifier)
                                  .setLocaleCode(next);
                            },
                          ),
                          const SizedBox(width: EngrewSpacing.sm),
                          _MiniGlassChip(
                            isDark: isDark,
                            icon: isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            onTap: () {
                              ref
                                  .read(themeModeProvider.notifier)
                                  .setThemeMode(
                                    isDark ? ThemeMode.light : ThemeMode.dark,
                                  );
                            },
                          ),
                        ],
                      ),

                      const SizedBox(height: EngrewSpacing.sm),

                      // Adaptive Engrew Logo Mark (gently floating)
                      FadeTransition(
                        opacity: _staggerFade(0.0, 0.45),
                        child: SlideTransition(
                          position: _staggerSlide(0.0, 0.45, y: -0.10),
                          child: AnimatedBuilder(
                            animation: _ambientCtrl,
                            builder: (_, child) {
                              final dy = reduceMotion
                                  ? 0.0
                                  : math.sin(_ambientCtrl.value * math.pi) *
                                        -4.0;
                              return Transform.translate(
                                offset: Offset(0, dy),
                                child: child,
                              );
                            },
                            child: Center(
                              child: Image.asset(
                                isDark
                                    ? 'assets/images/engrew_logo_mark_dark.png'
                                    : 'assets/images/engrew_logo_mark.png',
                                height: 142,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: EngrewSpacing.md),

                      // "Welcome Back" Hero Typography
                      FadeTransition(
                        opacity: _staggerFade(0.18, 0.62),
                        child: SlideTransition(
                          position: _staggerSlide(0.18, 0.62),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.welcomeWord,
                                style: theme.textTheme.displaySmall?.copyWith(
                                  fontSize: 38,
                                  height: 1.05,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0x5500161F),
                                      blurRadius: 14,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                              ),
                              ShaderMask(
                                shaderCallback: (bounds) =>
                                    const LinearGradient(
                                      colors: [
                                        _goldLight,
                                        _goldMid,
                                        _goldLight,
                                      ],
                                    ).createShader(bounds),
                                child: Text(
                                  l10n.backWord,
                                  style: theme.textTheme.displaySmall?.copyWith(
                                    fontSize: 40,
                                    height: 1.08,
                                    fontWeight: FontWeight.w800,
                                    fontStyle: FontStyle.italic,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              SizedBox(
                                width: 150,
                                height: 5,
                                child: CustomPaint(
                                  painter: _GoldUnderlinePainter(),
                                ),
                              ),
                              const SizedBox(height: EngrewSpacing.sm),
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 270,
                                ),
                                child: Text(
                                  l10n.loginSubtitle,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFFE6F3F7),
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: EngrewSpacing.xl),

                      // Notices (Session Expired / Lockout / Error)
                      if (sessionExpired) ...[
                        _NoticeBanner(
                          icon: Icons.info_outline_rounded,
                          color: EngrewColors.warningLight,
                          title: l10n.sessionExpiredNotice,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                      ],
                      if (isLocked) ...[
                        _NoticeBanner(
                          icon: Icons.lock_clock_rounded,
                          color: theme.colorScheme.error,
                          title: l10n.accountLockedTitle,
                          subtitle: l10n.accountLockedSubtitle(
                            _formatMmSs(_lockoutSecondsRemaining),
                          ),
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                      ] else if (_errorMessage != null) ...[
                        _NoticeBanner(
                          icon: Icons.error_outline_rounded,
                          color: theme.colorScheme.error,
                          title: _errorMessage!,
                          subtitle: _remainingAttempts != null
                              ? l10n.remainingAttempts(_remainingAttempts!)
                              : null,
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                      ],

                      // Frosted Glass Credential Card
                      FadeTransition(
                        opacity: _staggerFade(0.32, 0.80),
                        child: SlideTransition(
                          position: _staggerSlide(0.32, 0.80),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                              child: Container(
                                padding: const EdgeInsets.all(EngrewSpacing.lg),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(28),
                                  color: isDark
                                      ? const Color(0xFF0A2430)
                                            .withValues(alpha: 0.72)
                                      : Colors.white.withValues(alpha: 0.82),
                                  border: Border.all(
                                    color: isDark
                                        ? _goldMid.withValues(alpha: 0.28)
                                        : Colors.white.withValues(alpha: 0.88),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(
                                        0xFF04222D,
                                      ).withValues(alpha: isDark ? 0.55 : 0.14),
                                      blurRadius: 30,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _StyledAuthField(
                                      controller: _emailController,
                                      label: l10n.emailLabel,
                                      icon: Icons.mail_outline_rounded,
                                      isDark: isDark,
                                      keyboardType: TextInputType.emailAddress,
                                      textInputAction: TextInputAction.next,
                                      autofillHints: const [
                                        AutofillHints.username,
                                      ],
                                      validator: (value) {
                                        final t = value?.trim() ?? '';
                                        if (t.isEmpty || !t.contains('@')) {
                                          return l10n.invalidEmail;
                                        }
                                        return null;
                                      },
                                    ),
                                    const SizedBox(height: EngrewSpacing.md),
                                    _StyledAuthField(
                                      controller: _passwordController,
                                      label: l10n.passwordLabel,
                                      icon: Icons.lock_outline_rounded,
                                      isDark: isDark,
                                      obscureText: _obscurePassword,
                                      textInputAction: TextInputAction.done,
                                      autofillHints: const [
                                        AutofillHints.password,
                                      ],
                                      onFieldSubmitted: (_) => _submit(),
                                      suffixIcon: IconButton(
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_off_outlined
                                              : Icons.visibility_outlined,
                                          color: isDark
                                              ? EngrewColors.teal200
                                              : EngrewColors.teal800,
                                        ),
                                      ),
                                      validator: (value) =>
                                          (value ?? '').isEmpty
                                          ? l10n.passwordRequired
                                          : null,
                                    ),
                                    const SizedBox(height: EngrewSpacing.lg),
                                    _SignatureSignInButton(
                                      label: isLocked
                                          ? _formatMmSs(
                                              _lockoutSecondsRemaining,
                                            )
                                          : l10n.signIn,
                                      isLoading: _submitting,
                                      enabled: !isLocked && !_submitting,
                                      onTap: _submit,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: EngrewSpacing.xl),

                      // "— or —" + Placement Test CTA (replaces social logins)
                      FadeTransition(
                        opacity: _staggerFade(0.50, 1.0),
                        child: SlideTransition(
                          position: _staggerSlide(0.50, 1.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                      color: secondaryText.withValues(
                                        alpha: 0.35,
                                      ),
                                      thickness: 1,
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: EngrewSpacing.md,
                                    ),
                                    child: Text(
                                      l10n.orDivider,
                                      style: theme.textTheme.labelLarge
                                          ?.copyWith(color: secondaryText),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                      color: secondaryText.withValues(
                                        alpha: 0.35,
                                      ),
                                      thickness: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: EngrewSpacing.md),
                              _PlacementTestButton(
                                label: l10n.takePlacementTest,
                                isDark: isDark,
                                onTap: () =>
                                    context.push(AppRoutes.placementTest),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Space for decorative graduation cap & books wave
                      const SizedBox(height: 116),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Decorative Graduation Cap & Stacked Books Vector Emblem (bottom end)
          PositionedDirectional(
            end: 18,
            bottom: 10,
            child: IgnorePointer(
              child: FadeTransition(
                opacity: _staggerFade(0.45, 1.0),
                child: const SizedBox(
                  width: 148,
                  height: 92,
                  child: CustomPaint(painter: _GradCapBooksPainter()),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StyledAuthField extends StatelessWidget {
  const _StyledAuthField({
    required this.controller,
    required this.label,
    required this.icon,
    required this.isDark,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.suffixIcon,
    this.validator,
    this.onFieldSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool isDark;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    final fill = isDark ? const Color(0xFF061B24) : const Color(0xFFF1F5F8);
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      validator: validator,
      onFieldSubmitted: onFieldSubmitted,
      style: TextStyle(
        color: isDark ? Colors.white : EngrewColors.slate900,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: TextStyle(
          color: isDark ? EngrewColors.slate400 : EngrewColors.slate600,
        ),
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? EngrewColors.teal700.withValues(alpha: 0.45)
                : const Color(0xFFE2EBF0),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(6),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [EngrewColors.teal700, EngrewColors.teal950],
              ),
              boxShadow: [
                BoxShadow(
                  color: EngrewColors.teal950.withValues(alpha: 0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Deep Teal pill Sign-In button with metallic gold border & swept chevron cap.
class _SignatureSignInButton extends StatefulWidget {
  const _SignatureSignInButton({
    required this.label,
    required this.isLoading,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool isLoading;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_SignatureSignInButton> createState() => _SignatureSignInButtonState();
}

class _SignatureSignInButtonState extends State<_SignatureSignInButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.enabled
          ? () => setState(() => _pressed = false)
          : null,
      onTap: widget.enabled
          ? () {
              HapticFeedback.mediumImpact();
              widget.onTap();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF042633), Color(0xFF0E5A73), Color(0xFF083B4D)],
            ),
            border: Border.all(color: const Color(0xFFE5C158), width: 1.8),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.30),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: EngrewColors.teal950.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Swept metallic gold chevron wing on the trailing edge
                PositionedDirectional(
                  end: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 68,
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadiusDirectional.only(
                        topStart: Radius.elliptical(42, 60),
                        bottomStart: Radius.elliptical(22, 60),
                      ),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFFF6DE96),
                          Color(0xFFD9B24C),
                          Color(0xFFB88820),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFF04222D),
                      size: 30,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 42),
                  child: widget.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFFF3D78A),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.login_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                            Container(
                              width: 1,
                              height: 20,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              color: Colors.white.withValues(alpha: 0.4),
                            ),
                            Text(
                              widget.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlacementTestButton extends StatelessWidget {
  const _PlacementTestButton({
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark
          ? const Color(0xFF0A2430).withValues(alpha: 0.85)
          : Colors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(18),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.65),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: EngrewColors.teal950.withValues(alpha: 0.12),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.quiz_outlined,
                color: Color(0xFFD4AF37),
                size: 22,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  color: isDark ? Colors.white : EngrewColors.teal900,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: isDark ? EngrewColors.olive300 : EngrewColors.teal700,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniGlassChip extends StatelessWidget {
  const _MiniGlassChip({
    required this.isDark,
    required this.icon,
    required this.onTap,
    this.label,
  });

  final bool isDark;
  final IconData icon;
  final String? label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark
          ? Colors.white.withValues(alpha: 0.10)
          : EngrewColors.teal900.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: label != null ? 10 : 8,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isDark ? Colors.white : EngrewColors.teal900,
              ),
              if (label != null) ...[
                const SizedBox(width: 4),
                Text(
                  label!,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : EngrewColors.teal900,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(EngrewSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(EngrewRadii.md),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: EngrewSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700),
                ),
                if (subtitle != null) Text(subtitle!),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GoldUnderlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFF3D78A), Color(0xFFD4AF37), Color(0x00D4AF37)],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 3.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.75)
      ..quadraticBezierTo(size.width * 0.45, 0, size.width, size.height * 0.65);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Flowing organic Teal & Metallic Gold waves matching the uploaded design,
/// adapting gracefully to both Light and Dark mobile themes.
class _LoginWavePainter extends CustomPainter {
  _LoginWavePainter({required this.isDark, required this.phase});

  final bool isDark;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final drift = math.sin(phase * math.pi) * 10.0;

    // Top-left sweeping Teal ribbon behind Welcome Back
    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.46 + drift * 0.5, 0)
      ..quadraticBezierTo(w * 0.14, h * 0.14, w * 0.14, h * 0.25)
      ..quadraticBezierTo(w * 0.42, h * 0.30, w * 0.78, h * 0.44 + drift)
      ..quadraticBezierTo(w * 0.96, h * 0.52, w, h * 0.62)
      ..lineTo(0, h * 0.68)
      ..close();

    canvas.drawPath(
      topWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF063242), Color(0xFF0D5970), Color(0xFF031B24)]
              : const [Color(0xFF03232E), Color(0xFF0C4E63), Color(0xFF156E87)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.68)),
    );

    // Metallic Gold trim tracing the top diagonal wave
    final goldTrimTop = Path()
      ..moveTo(w * 0.46 + drift * 0.5, 0)
      ..quadraticBezierTo(w * 0.14, h * 0.14, w * 0.14, h * 0.25)
      ..quadraticBezierTo(w * 0.42, h * 0.30, w * 0.78, h * 0.44 + drift)
      ..quadraticBezierTo(w * 0.96, h * 0.52, w, h * 0.62);

    canvas.drawPath(
      goldTrimTop,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF3D78A), Color(0xFFD4AF37), Color(0xFF9F7519)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.65))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    // Bottom flowing Teal wave
    final bottomWave = Path()
      ..moveTo(0, h * 0.87 + drift * 0.4)
      ..quadraticBezierTo(w * 0.26, h * 0.81, w * 0.58, h * 0.91 - drift * 0.3)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      bottomWave,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF0A495C), Color(0xFF04222D)]
              : const [Color(0xFF0E5A70), Color(0xFF04222D)],
        ).createShader(Rect.fromLTWH(0, h * 0.80, w, h * 0.20)),
    );

    // Bottom Gold accent ribbon
    final goldTrimBottom = Path()
      ..moveTo(0, h * 0.87 + drift * 0.4)
      ..quadraticBezierTo(w * 0.26, h * 0.81, w * 0.58, h * 0.91 - drift * 0.3)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w, h * 0.82);

    canvas.drawPath(
      goldTrimBottom,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFB88820), Color(0xFFF6DE96), Color(0xFFD4AF37)],
        ).createShader(Rect.fromLTWH(0, h * 0.80, w, h * 0.20))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8,
    );

    // Subtle olive leaf silhouettes in top-right & bottom-left
    final leafPaint = Paint()
      ..color = (isDark ? EngrewColors.olive400 : EngrewColors.teal700)
          .withValues(alpha: isDark ? 0.14 : 0.11);
    _drawLeaf(canvas, Offset(w * 0.93, h * 0.16), 24, -0.5, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.87, h * 0.20), 20, -0.9, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.08, h * 0.81), 22, 0.7, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.14, h * 0.84), 18, 1.1, leafPaint);
  }

  void _drawLeaf(
    Canvas canvas,
    Offset center,
    double size,
    double angle,
    Paint paint,
  ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final p = Path()
      ..moveTo(0, -size)
      ..quadraticBezierTo(size * 0.55, 0, 0, size)
      ..quadraticBezierTo(-size * 0.55, 0, 0, -size);
    canvas.drawPath(p, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LoginWavePainter old) =>
      old.isDark != isDark || old.phase != phase;
}

/// Clean stylized Graduation Cap & Stacked Books emblem matching the reference.
class _GradCapBooksPainter extends CustomPainter {
  const _GradCapBooksPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Lower book
    final book1 = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.72, w * 0.84, h * 0.22),
      const Radius.circular(6),
    );
    canvas.drawRRect(book1, Paint()..color = const Color(0xFF0A3E52));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.16, h * 0.76, w * 0.70, h * 0.14),
      Paint()..color = const Color(0xFFF3ECE0),
    );

    // Upper book
    final book2 = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.50, w * 0.72, h * 0.21),
      const Radius.circular(6),
    );
    canvas.drawRRect(book2, Paint()..color = const Color(0xFF105670));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, h * 0.54, w * 0.58, h * 0.13),
      Paint()..color = const Color(0xFFF7E9C4),
    );

    // Cap crown
    final crown = Path()
      ..moveTo(w * 0.30, h * 0.30)
      ..lineTo(w * 0.30, h * 0.48)
      ..quadraticBezierTo(w * 0.52, h * 0.55, w * 0.74, h * 0.48)
      ..lineTo(w * 0.74, h * 0.30)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFF04222D));

    // Mortarboard diamond top
    final board = Path()
      ..moveTo(w * 0.52, h * 0.06)
      ..lineTo(w * 0.92, h * 0.22)
      ..lineTo(w * 0.52, h * 0.37)
      ..lineTo(w * 0.12, h * 0.22)
      ..close();
    canvas.drawPath(
      board,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF0E5A73), Color(0xFF04222D)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.4)),
    );
    canvas.drawPath(
      board,
      Paint()
        ..color = const Color(0xFFD4AF37).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Metallic Gold tassel
    final tasselPaint = Paint()
      ..color = const Color(0xFFE5C158)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.52, h * 0.21),
      Offset(w * 0.78, h * 0.29),
      tasselPaint,
    );
    canvas.drawLine(
      Offset(w * 0.78, h * 0.29),
      Offset(w * 0.78, h * 0.56),
      tasselPaint,
    );
    canvas.drawCircle(
      Offset(w * 0.78, h * 0.59),
      4.5,
      Paint()..color = const Color(0xFFD4AF37),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
