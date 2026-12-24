import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../providers/auth_controller.dart';

/// Modern **Liquid Glass** Change Password Screen (`S09`).
///
/// Accessible anytime from Profile & Settings (and used if a user chooses to
/// rotate a temporary password).
class ForceChangePasswordScreen extends ConsumerStatefulWidget {
  const ForceChangePasswordScreen({super.key});

  @override
  ConsumerState<ForceChangePasswordScreen> createState() =>
      _ForceChangePasswordScreenState();
}

class _ForceChangePasswordScreenState
    extends ConsumerState<ForceChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool _submitting = false;
  bool _hideCurrent = true;
  bool _hideNew = true;
  bool _hideConfirm = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _newController.addListener(() => setState(() {}));
    _confirmController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(
            oldPassword: _currentController.text,
            newPassword: _newController.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).passwordChangedSuccess),
          ),
        );
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      }
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasLength = _newController.text.length >= 8;
    final matches =
        _confirmController.text.isNotEmpty &&
        _confirmController.text == _newController.text;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(l10n.changePassword),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                EngrewSpacing.lg,
                EngrewSpacing.md,
                EngrewSpacing.lg,
                EngrewSpacing.xxxl,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: EngrewSpacing.sm),

                    // Glowing Shield Hero Badge
                    Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFF6DE96),
                              Color(0xFFD4AF37),
                              EngrewColors.olive500,
                            ],
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark
                                ? const Color(0xFF0A222C)
                                : const Color(0xFFF0F8FA),
                          ),
                          child: const Icon(
                            Icons.shield_rounded,
                            size: 42,
                            color: Color(0xFFD4AF37),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.lg),

                    Text(
                      l10n.changePassword,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.xs),
                    Text(
                      'Keep your account secure with a strong personal password.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.72)
                            : EngrewColors.slate600,
                      ),
                    ),
                    const SizedBox(height: EngrewSpacing.xl),

                    if (_error != null) ...[
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 16,
                        padding: const EdgeInsets.symmetric(
                          horizontal: EngrewSpacing.md,
                          vertical: EngrewSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: theme.colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: EngrewSpacing.sm),
                            Expanded(
                              child: Text(
                                _error!,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                    ],

                    // Frosted Glass Form Card
                    LiquidGlassSurface(
                      forceGlass: true,
                      borderRadius: 26,
                      padding: const EdgeInsets.all(EngrewSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _GlassPasswordField(
                            controller: _currentController,
                            label: 'Current Password',
                            obscureText: _hideCurrent,
                            icon: Icons.key_rounded,
                            onToggleObscure: () =>
                                setState(() => _hideCurrent = !_hideCurrent),
                            validator: (v) => (v ?? '').isEmpty
                                ? l10n.passwordRequired
                                : null,
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          _GlassPasswordField(
                            controller: _newController,
                            label: 'New Password',
                            obscureText: _hideNew,
                            icon: Icons.lock_outline_rounded,
                            onToggleObscure: () =>
                                setState(() => _hideNew = !_hideNew),
                            validator: (v) => (v ?? '').length < 8
                                ? l10n.passwordTooShort
                                : null,
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          _GlassPasswordField(
                            controller: _confirmController,
                            label: 'Confirm Password',
                            obscureText: _hideConfirm,
                            icon: Icons.verified_user_outlined,
                            onToggleObscure: () =>
                                setState(() => _hideConfirm = !_hideConfirm),
                            validator: (v) => v != _newController.text
                                ? l10n.passwordsDoNotMatch
                                : null,
                          ),
                          const SizedBox(height: EngrewSpacing.lg),

                          // Compact requirement pills
                          Wrap(
                            spacing: EngrewSpacing.sm,
                            runSpacing: EngrewSpacing.xs,
                            children: [
                              _RequirementPill(
                                label: '8+ characters',
                                met: hasLength,
                              ),
                              _RequirementPill(
                                label: 'Passwords match',
                                met: matches,
                              ),
                            ],
                          ),
                          const SizedBox(height: EngrewSpacing.xl),

                          EngrewButton(
                            label: l10n.save,
                            icon: Icons.check_circle_outline_rounded,
                            variant: EngrewButtonVariant.accent,
                            isLoading: _submitting,
                            onPressed: _submit,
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
      ),
    );
  }
}

class _GlassPasswordField extends StatelessWidget {
  const _GlassPasswordField({
    required this.controller,
    required this.label,
    required this.obscureText,
    required this.icon,
    required this.onToggleObscure,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final bool obscureText;
  final IconData icon;
  final VoidCallback onToggleObscure;
  final FormFieldValidator<String> validator;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      validator: validator,
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.72),
        prefixIcon: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: EngrewColors.teal500.withValues(alpha: isDark ? 0.24 : 0.14),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isDark ? EngrewColors.teal300 : EngrewColors.teal800,
          ),
        ),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            size: 20,
          ),
          onPressed: onToggleObscure,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : EngrewColors.slate200,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: isDark
                ? Colors.white.withValues(alpha: 0.14)
                : EngrewColors.slate200,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFD4AF37), width: 1.4),
        ),
      ),
    );
  }
}

class _RequirementPill extends StatelessWidget {
  const _RequirementPill({required this.label, required this.met});

  final String label;
  final bool met;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? EngrewColors.olive400 : EngrewColors.olive700;
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.62)
        : EngrewColors.slate600;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(EngrewRadii.pill),
        color: met
            ? activeColor.withValues(alpha: isDark ? 0.16 : 0.12)
            : (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : EngrewColors.teal900.withValues(alpha: 0.05)),
        border: Border.all(
          color: met
              ? activeColor.withValues(alpha: 0.55)
              : (isDark
                    ? Colors.white.withValues(alpha: 0.14)
                    : EngrewColors.teal900.withValues(alpha: 0.14)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            met ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 14,
            color: met ? activeColor : inactiveColor,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: met ? activeColor : inactiveColor,
              fontWeight: met ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
