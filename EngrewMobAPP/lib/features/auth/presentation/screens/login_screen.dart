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

/// Modern, **non-scrollable**, animated **Light & Dark** Login Screen (`S07`).
///
/// Crafted cleanly around the Engrew reference identity:
/// - Fits 100% on a single viewport (zero scrolling, responsive scaling)
/// - Flowing Deep Mediterranean Teal & Metallic Gold ribbon waves
/// - Theme-adaptive Engrew logo (`Light` & `Dark` cropped marks)
/// - Frosted glass credential card with square Teal icon badges
/// - Animated gold glint sweeping across the pill `Sign In` button
/// - **`— or —`** + sleek **`Take Placement Test`** button (no social logins)
/// - Full `en` / `he` (RTL) / `ar` (RTL) + Light / Dark support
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
  late final AnimationController _shimmerCtrl;

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;
  int? _remainingAttempts;
  int _lockoutSecondsRemaining = 0;
  Timer? _lockoutTimer;

  static const Color _goldLight = Color(0xFFF6DE96);
  static const Color _goldMid = Color(0xFFD4AF37);

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _ambientCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
    _shimmerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _entranceCtrl.dispose();
    _ambientCtrl.dispose();
    _shimmerCtrl.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Animation<double> _fade(double s, double e) => CurvedAnimation(
    parent: _entranceCtrl,
    curve: Interval(s, e, curve: Curves.easeOutCubic),
  );

  Animation<Offset> _slide(double s, double e, {double y = 0.14}) =>
      Tween<Offset>(begin: Offset(0, y), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _entranceCtrl,
          curve: Interval(s, e, curve: Curves.easeOutCubic),
        ),
      );

  void _startLockoutCountdown(int seconds) {
    _lockoutTimer?.cancel();
    setState(() => _lockoutSecondsRemaining = seconds > 0 ? seconds : 900);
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
      if (mounted) setState(() => _errorMessage = e.message);
    } on UnauthorizedFailure catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _remainingAttempts = e.remainingAttempts;
        });
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = ref.watch(authControllerProvider);
    final activeLocale = ref.watch(localeProvider);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 80;
    final sessionExpired =
        authState is AuthUnauthenticated && authState.sessionExpired;
    final isLocked = _lockoutSecondsRemaining > 0;

    final bgBase = isDark ? const Color(0xFF020F15) : const Color(0xFFF6F9FB);
    final secondaryText = isDark
        ? const Color(0xFFB7CCD4)
        : const Color(0xFF334155);

    return Scaffold(
      backgroundColor: bgBase,
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
          children: [
            // Layered animated Teal & Gold wave background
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

            // Bottom decorative Graduation Cap & Books (hidden smoothly when keyboard is open)
            if (!keyboardVisible)
              PositionedDirectional(
                end: 16,
                bottom: 8,
                child: IgnorePointer(
                  child: FadeTransition(
                    opacity: _fade(0.45, 1.0),
                    child: const SizedBox(
                      width: 132,
                      height: 82,
                      child: CustomPaint(painter: _GradCapBooksPainter()),
                    ),
                  ),
                ),
              ),

            // Non-scrollable adaptive single-screen content
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final compact = box.maxHeight < 680;
                  final logoH = keyboardVisible
                      ? 58.0
                      : (compact ? 92.0 : 124.0);
                  final titleSize = compact ? 30.0 : 35.0;

                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.xl,
                    ),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 4),

                            // Compact top bar: Language & Theme controls
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _MiniGlassChip(
                                  isDark: isDark,
                                  label: activeLocale.languageCode
                                      .toUpperCase(),
                                  icon: Icons.language_rounded,
                                  onTap: () {
                                    final next =
                                        switch (activeLocale.languageCode) {
                                          'en' => 'he',
                                          'he' => 'ar',
                                          _ => 'en',
                                        };
                                    ref
                                        .read(localeProvider.notifier)
                                        .setLocaleCode(next);
                                  },
                                ),
                                const SizedBox(width: 8),
                                _MiniGlassChip(
                                  isDark: isDark,
                                  icon: isDark
                                      ? Icons.light_mode_rounded
                                      : Icons.dark_mode_rounded,
                                  onTap: () => ref
                                      .read(themeModeProvider.notifier)
                                      .setThemeMode(
                                        isDark
                                            ? ThemeMode.light
                                            : ThemeMode.dark,
                                      ),
                                ),
                              ],
                            ),

                            const Spacer(flex: 2),

                            // Adaptive Floating Engrew Logo
                            FadeTransition(
                              opacity: _fade(0.0, 0.45),
                              child: SlideTransition(
                                position: _slide(0.0, 0.45, y: -0.10),
                                child: AnimatedBuilder(
                                  animation: _ambientCtrl,
                                  builder: (_, child) {
                                    final dy = reduceMotion
                                        ? 0.0
                                        : math.sin(
                                                _ambientCtrl.value * math.pi,
                                              ) *
                                              -3.5;
                                    return Transform.translate(
                                      offset: Offset(0, dy),
                                      child: child,
                                    );
                                  },
                                  child: Center(
                                    child: AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      height: logoH,
                                      child: Image.asset(
                                        isDark
                                            ? 'assets/images/engrew_logo_mark_dark.png'
                                            : 'assets/images/engrew_logo_mark.png',
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            if (!keyboardVisible) ...[
                              const Spacer(flex: 2),
                              // "Welcome Back" Hero Typography
                              FadeTransition(
                                opacity: _fade(0.16, 0.60),
                                child: SlideTransition(
                                  position: _slide(0.16, 0.60),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        l10n.welcomeWord,
                                        style: theme.textTheme.displaySmall
                                            ?.copyWith(
                                              fontSize: titleSize,
                                              height: 1.02,
                                              fontWeight: FontWeight.w800,
                                              color: Colors.white,
                                              shadows: const [
                                                Shadow(
                                                  color: Color(0x5500161F),
                                                  blurRadius: 12,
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
                                          style: theme.textTheme.displaySmall
                                              ?.copyWith(
                                                fontSize: titleSize + 2,
                                                height: 1.06,
                                                fontWeight: FontWeight.w800,
                                                fontStyle: FontStyle.italic,
                                                color: Colors.white,
                                              ),
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      SizedBox(
                                        width: 136,
                                        height: 4,
                                        child: CustomPaint(
                                          painter: _GoldUnderlinePainter(),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 265,
                                        ),
                                        child: Text(
                                          l10n.loginSubtitle,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                fontSize: compact ? 12.5 : 13.5,
                                                color: const Color(0xFFE6F3F7),
                                                height: 1.32,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],

                            const Spacer(flex: 2),

                            // Compact inline error / lockout banner
                            if (sessionExpired) ...[
                              _CompactNotice(
                                icon: Icons.info_outline_rounded,
                                color: EngrewColors.warningLight,
                                text: l10n.sessionExpiredNotice,
                              ),
                              const SizedBox(height: 8),
                            ] else if (isLocked) ...[
                              _CompactNotice(
                                icon: Icons.lock_clock_rounded,
                                color: theme.colorScheme.error,
                                text: l10n.accountLockedSubtitle(
                                  _formatMmSs(_lockoutSecondsRemaining),
                                ),
                              ),
                              const SizedBox(height: 8),
                            ] else if (_errorMessage != null) ...[
                              _CompactNotice(
                                icon: Icons.error_outline_rounded,
                                color: theme.colorScheme.error,
                                text: _remainingAttempts != null
                                    ? '$_errorMessage (${l10n.remainingAttempts(_remainingAttempts!)})'
                                    : _errorMessage!,
                              ),
                              const SizedBox(height: 8),
                            ],

                            // Frosted Liquid Glass Login Card
                            FadeTransition(
                              opacity: _fade(0.30, 0.78),
                              child: SlideTransition(
                                position: _slide(0.30, 0.78),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(26),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                      sigmaX: 20,
                                      sigmaY: 20,
                                    ),
                                    child: Container(
                                      padding: EdgeInsets.all(
                                        compact ? 14 : 18,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(26),
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isDark
                                              ? [
                                                  const Color(0xFF0E303E)
                                                      .withValues(alpha: 0.78),
                                                  const Color(0xFF061B24)
                                                      .withValues(alpha: 0.72),
                                                ]
                                              : [
                                                  Colors.white.withValues(
                                                    alpha: 0.88,
                                                  ),
                                                  const Color(0xFFEEF5F8)
                                                      .withValues(alpha: 0.78),
                                                ],
                                        ),
                                        border: Border.all(
                                          color: isDark
                                              ? _goldMid.withValues(alpha: 0.34)
                                              : Colors.white.withValues(
                                                  alpha: 0.92,
                                                ),
                                          width: 1.2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF04222D)
                                                .withValues(
                                                  alpha: isDark ? 0.55 : 0.14,
                                                ),
                                            blurRadius: 28,
                                            offset: const Offset(0, 12),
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
                                            keyboardType:
                                                TextInputType.emailAddress,
                                            textInputAction:
                                                TextInputAction.next,
                                            autofillHints: const [
                                              AutofillHints.username,
                                            ],
                                            validator: (value) {
                                              final t = value?.trim() ?? '';
                                              if (t.isEmpty ||
                                                  !t.contains('@')) {
                                                return l10n.invalidEmail;
                                              }
                                              return null;
                                            },
                                          ),
                                          SizedBox(height: compact ? 10 : 12),
                                          _StyledAuthField(
                                            controller: _passwordController,
                                            label: l10n.passwordLabel,
                                            icon: Icons.lock_outline_rounded,
                                            isDark: isDark,
                                            obscureText: _obscurePassword,
                                            textInputAction:
                                                TextInputAction.done,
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
                                                    ? Icons
                                                          .visibility_off_outlined
                                                    : Icons.visibility_outlined,
                                                color: isDark
                                                    ? EngrewColors.teal200
                                                    : EngrewColors.teal800,
                                                size: 20,
                                              ),
                                            ),
                                            validator: (value) =>
                                                (value ?? '').isEmpty
                                                ? l10n.passwordRequired
                                                : null,
                                          ),
                                          SizedBox(height: compact ? 12 : 16),
                                          _SignatureSignInButton(
                                            label: isLocked
                                                ? _formatMmSs(
                                                    _lockoutSecondsRemaining,
                                                  )
                                                : l10n.signIn,
                                            shimmerAnimation: _shimmerCtrl,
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

                            if (!keyboardVisible) ...[
                              const Spacer(flex: 2),
                              // "— or —" + Placement Test CTA
                              FadeTransition(
                                opacity: _fade(0.48, 1.0),
                                child: SlideTransition(
                                  position: _slide(0.48, 1.0),
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Divider(
                                              color: secondaryText.withValues(
                                                alpha: 0.35,
                                              ),
                                            ),
                                          ),
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: EngrewSpacing.md,
                                            ),
                                            child: Text(
                                              l10n.orDivider,
                                              style: theme.textTheme.labelLarge
                                                  ?.copyWith(
                                                    color: secondaryText,
                                                  ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Divider(
                                              color: secondaryText.withValues(
                                                alpha: 0.35,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      _PlacementTestButton(
                                        label: l10n.takePlacementTest,
                                        isDark: isDark,
                                        onTap: () => context.push(
                                          AppRoutes.placementTest,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const Spacer(flex: 5),
                            ] else
                              const Spacer(flex: 2),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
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
    final fill = isDark ? const Color(0xFF051820) : const Color(0xFFF2F6F9);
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
        fontSize: 15,
      ),
      decoration: InputDecoration(
        hintText: label,
        hintStyle: TextStyle(
          color: isDark ? EngrewColors.slate400 : EngrewColors.slate600,
          fontSize: 14.5,
        ),
        errorStyle: const TextStyle(fontSize: 11, height: 1.0),
        filled: true,
        fillColor: fill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(
            color: isDark
                ? EngrewColors.teal700.withValues(alpha: 0.45)
                : const Color(0xFFDCE7EE),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
        ),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(5),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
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
            child: Icon(icon, color: Colors.white, size: 19),
          ),
        ),
        suffixIcon: suffixIcon,
      ),
    );
  }
}

/// Deep Teal pill Sign-In button with metallic gold shimmer sweep & chevron cap.
class _SignatureSignInButton extends StatefulWidget {
  const _SignatureSignInButton({
    required this.label,
    required this.shimmerAnimation,
    required this.isLoading,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final Animation<double> shimmerAnimation;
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
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [Color(0xFF042633), Color(0xFF0E5A73), Color(0xFF083B4D)],
            ),
            border: Border.all(color: const Color(0xFFE5C158), width: 1.7),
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
                // Subtle animated shimmer glint across the pill
                AnimatedBuilder(
                  animation: widget.shimmerAnimation,
                  builder: (_, _) {
                    final dx = (widget.shimmerAnimation.value * 2.6) - 1.3;
                    return Align(
                      alignment: Alignment(dx, 0),
                      child: Container(
                        width: 72,
                        height: 60,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              const Color(0xFFF6DE96).withValues(alpha: 0.22),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                // Swept metallic gold chevron wing on trailing edge
                PositionedDirectional(
                  end: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 64,
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadiusDirectional.only(
                        topStart: Radius.elliptical(40, 56),
                        bottomStart: Radius.elliptical(20, 56),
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
                      size: 28,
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
                            color: Color(0xFFF6DE96),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.login_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                            Container(
                              width: 1,
                              height: 18,
                              margin: const EdgeInsets.symmetric(
                                horizontal: 11,
                              ),
                              color: Colors.white.withValues(alpha: 0.38),
                            ),
                            Text(
                              widget.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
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
          ? const Color(0xFF0A2430).withValues(alpha: 0.88)
          : Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.7),
              width: 1.3,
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
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.quiz_outlined,
                color: Color(0xFFD4AF37),
                size: 21,
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? Colors.white : EngrewColors.teal900,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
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
                size: 15,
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

class _CompactNotice extends StatelessWidget {
  const _CompactNotice({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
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
        colors: [Color(0xFFF6DE96), Color(0xFFD4AF37), Color(0x00D4AF37)],
      ).createShader(Offset.zero & size)
      ..strokeWidth = 3.0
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

class _LoginWavePainter extends CustomPainter {
  _LoginWavePainter({required this.isDark, required this.phase});

  final bool isDark;
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final drift = math.sin(phase * math.pi) * 9.0;

    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(w * 0.44 + drift * 0.4, 0)
      ..quadraticBezierTo(w * 0.13, h * 0.14, w * 0.13, h * 0.25)
      ..quadraticBezierTo(w * 0.42, h * 0.30, w * 0.78, h * 0.43 + drift)
      ..quadraticBezierTo(w * 0.96, h * 0.51, w, h * 0.60)
      ..lineTo(0, h * 0.66)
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
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.66)),
    );

    final goldTrimTop = Path()
      ..moveTo(w * 0.44 + drift * 0.4, 0)
      ..quadraticBezierTo(w * 0.13, h * 0.14, w * 0.13, h * 0.25)
      ..quadraticBezierTo(w * 0.42, h * 0.30, w * 0.78, h * 0.43 + drift)
      ..quadraticBezierTo(w * 0.96, h * 0.51, w, h * 0.60);

    canvas.drawPath(
      goldTrimTop,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFF6DE96), Color(0xFFD4AF37), Color(0xFF9F7519)],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.62))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    final bottomWave = Path()
      ..moveTo(0, h * 0.87 + drift * 0.35)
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

    final goldTrimBottom = Path()
      ..moveTo(0, h * 0.87 + drift * 0.35)
      ..quadraticBezierTo(w * 0.26, h * 0.81, w * 0.58, h * 0.91 - drift * 0.3)
      ..quadraticBezierTo(w * 0.82, h * 0.98, w, h * 0.82);

    canvas.drawPath(
      goldTrimBottom,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFB88820), Color(0xFFF6DE96), Color(0xFFD4AF37)],
        ).createShader(Rect.fromLTWH(0, h * 0.80, w, h * 0.20))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6,
    );

    final leafPaint = Paint()
      ..color = (isDark ? EngrewColors.olive400 : EngrewColors.teal700)
          .withValues(alpha: isDark ? 0.14 : 0.11);
    _drawLeaf(canvas, Offset(w * 0.93, h * 0.16), 22, -0.5, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.87, h * 0.20), 18, -0.9, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.08, h * 0.81), 20, 0.7, leafPaint);
    _drawLeaf(canvas, Offset(w * 0.14, h * 0.84), 16, 1.1, leafPaint);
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

class _GradCapBooksPainter extends CustomPainter {
  const _GradCapBooksPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final book1 = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.08, h * 0.72, w * 0.84, h * 0.22),
      const Radius.circular(6),
    );
    canvas.drawRRect(book1, Paint()..color = const Color(0xFF0A3E52));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.16, h * 0.76, w * 0.70, h * 0.14),
      Paint()..color = const Color(0xFFF3ECE0),
    );

    final book2 = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.50, w * 0.72, h * 0.21),
      const Radius.circular(6),
    );
    canvas.drawRRect(book2, Paint()..color = const Color(0xFF105670));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.24, h * 0.54, w * 0.58, h * 0.13),
      Paint()..color = const Color(0xFFF7E9C4),
    );

    final crown = Path()
      ..moveTo(w * 0.30, h * 0.30)
      ..lineTo(w * 0.30, h * 0.48)
      ..quadraticBezierTo(w * 0.52, h * 0.55, w * 0.74, h * 0.48)
      ..lineTo(w * 0.74, h * 0.30)
      ..close();
    canvas.drawPath(crown, Paint()..color = const Color(0xFF04222D));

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
