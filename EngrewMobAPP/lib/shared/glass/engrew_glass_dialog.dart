import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/theme/liquid_glass.dart';

/// Displays an **iOS 26 Liquid Glass** modal dialog with a blurred backdrop,
/// smooth spring scale-in animation, glowing icon badge, frosted capsule surface,
/// and side-by-side modern pill action buttons.
Future<bool?> showEngrewGlassConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  IconData icon = Icons.info_outline_rounded,
  bool isDestructive = false,
}) {
  return showEngrewGlassDialog<bool>(
    context: context,
    title: title,
    message: message,
    icon: icon,
    isDestructive: isDestructive,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
    onConfirm: (ctx) => Navigator.of(ctx).pop(true),
  );
}

/// Generic **Liquid Glass** dialog supporting optional custom body widgets
/// (such as a password verification field for account deletion).
Future<T?> showEngrewGlassDialog<T>({
  required BuildContext context,
  required String title,
  String? message,
  Widget? content,
  required String confirmLabel,
  required String cancelLabel,
  required void Function(BuildContext dialogContext) onConfirm,
  IconData icon = Icons.info_outline_rounded,
  bool isDestructive = false,
}) {
  HapticFeedback.lightImpact();

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: cancelLabel,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 240),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return _EngrewGlassDialogShell(
        title: title,
        message: message,
        content: content,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        icon: icon,
        isDestructive: isDestructive,
        onConfirm: () {
          HapticFeedback.selectionClick();
          onConfirm(ctx);
        },
        onCancel: () => Navigator.of(ctx).pop(),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      return BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: 10 * animation.value,
          sigmaY: 10 * animation.value,
        ),
        child: FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

class _EngrewGlassDialogShell extends StatelessWidget {
  const _EngrewGlassDialogShell({
    required this.title,
    this.message,
    this.content,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.icon,
    required this.isDestructive,
    required this.onConfirm,
    required this.onCancel,
  });

  final String title;
  final String? message;
  final Widget? content;
  final String confirmLabel;
  final String cancelLabel;
  final IconData icon;
  final bool isDestructive;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDestructive
        ? const Color(0xFFEF4444)
        : const Color(0xFFD4AF37);

    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl + bottomInset,
          ),
          child: Material(
            color: Colors.transparent,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isDark
                            ? const [Color(0xD90E2733), Color(0xE6061820)]
                            : const [Color(0xEAFFFFFF), Color(0xDCF0F7F9)],
                      ),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.22)
                            : Colors.white.withValues(alpha: 0.9),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.52 : 0.16,
                          ),
                          blurRadius: 34,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Glowing Icon Badge
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: accentColor.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            border: Border.all(
                              color: accentColor.withValues(alpha: 0.45),
                              width: 1.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: accentColor.withValues(alpha: 0.24),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Icon(icon, size: 28, color: accentColor),
                        ),
                        const SizedBox(height: EngrewSpacing.lg),

                        // Title
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),

                        // Subtitle Message
                        if (message != null && message!.isNotEmpty) ...[
                          const SizedBox(height: EngrewSpacing.sm),
                          Text(
                            message!,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.72)
                                  : EngrewColors.slate600,
                              height: 1.4,
                            ),
                          ),
                        ],

                        // Optional Custom Body (e.g., password input)
                        if (content != null) ...[
                          const SizedBox(height: EngrewSpacing.lg),
                          content!,
                        ],

                        const SizedBox(height: EngrewSpacing.xl),

                        // Modern Equal-Width Pill Buttons
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    shape: const StadiumBorder(),
                                    side: BorderSide(
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : EngrewColors.slate200,
                                    ),
                                    backgroundColor: isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.white.withValues(alpha: 0.7),
                                  ),
                                  onPressed: onCancel,
                                  child: Text(
                                    cancelLabel,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? Colors.white.withValues(alpha: 0.88)
                                          : EngrewColors.slate600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: SizedBox(
                                height: 48,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    gradient: LinearGradient(
                                      colors: isDestructive
                                          ? const [
                                              Color(0xFFEF4444),
                                              Color(0xFFDC2626),
                                            ]
                                          : const [
                                              EngrewColors.teal600,
                                              EngrewColors.olive500,
                                            ],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: accentColor.withValues(
                                          alpha: 0.34,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      foregroundColor: Colors.white,
                                      shape: const StadiumBorder(),
                                    ),
                                    onPressed: onConfirm,
                                    child: Text(
                                      confirmLabel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
