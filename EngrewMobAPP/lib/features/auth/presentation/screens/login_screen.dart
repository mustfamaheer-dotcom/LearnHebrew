import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../providers/auth_controller.dart';

/// Unified Login screen (`S07`) for all 6 Engrew roles featuring:
/// - Remaining login attempts warning (`HTTP 401 remainingAttempts`)
/// - Live ticking 15-minute account lockout countdown (`HTTP 429 retryAfterSeconds`)
/// - Password visibility toggle & OS autofill hints
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _submitting = false;
  String? _errorMessage;
  int? _remainingAttempts;
  int _lockoutSecondsRemaining = 0;
  Timer? _lockoutTimer;

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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
    final sessionExpired =
        authState is AuthUnauthenticated && authState.sessionExpired;
    final isLocked = _lockoutSecondsRemaining > 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n.backToExplore,
          onPressed: () => context.go(AppRoutes.explore),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(EngrewSpacing.lg),
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/images/engrew_logo.png',
                        width: 68,
                        height: 68,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  const SizedBox(height: EngrewSpacing.lg),
                  Text(
                    l10n.loginTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.displaySmall,
                  ),
                  const SizedBox(height: EngrewSpacing.xs),
                  Text(
                    l10n.loginSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: EngrewSpacing.xl),

                  if (sessionExpired) ...[
                    _NoticeBanner(
                      icon: Icons.info_outline_rounded,
                      color: isDark
                          ? EngrewColors.warningDark
                          : EngrewColors.warningLight,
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

                  LiquidGlassSurface(
                    borderRadius: EngrewRadii.xl,
                    padding: const EdgeInsets.all(EngrewSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.username],
                          decoration: InputDecoration(
                            labelText: l10n.emailLabel,
                            prefixIcon: const Icon(Icons.mail_outline_rounded),
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty || !trimmed.contains('@')) {
                              return l10n.invalidEmail;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: l10n.passwordLabel,
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if ((value ?? '').isEmpty) {
                              return l10n.passwordRequired;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: EngrewSpacing.xl),
                        EngrewButton(
                          label: isLocked
                              ? _formatMmSs(_lockoutSecondsRemaining)
                              : l10n.signIn,
                          icon: isLocked
                              ? Icons.lock_clock_rounded
                              : Icons.login_rounded,
                          isLoading: _submitting,
                          onPressed: isLocked ? null : _submit,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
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
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(EngrewSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(EngrewRadii.md),
        border: Border.all(color: color.withValues(alpha: 0.4)),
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
                  style: theme.textTheme.labelLarge?.copyWith(color: color),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: theme.textTheme.bodyMedium),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
