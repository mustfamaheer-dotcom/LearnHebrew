import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/theme/liquid_glass.dart';

enum EngrewButtonVariant { primary, accent, tonal }

/// Branded primary/accent/tonal button with spring-press feedback and haptics.
class EngrewButton extends StatefulWidget {
  const EngrewButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = EngrewButtonVariant.primary,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final EngrewButtonVariant variant;
  final IconData? icon;
  final bool isLoading;

  @override
  State<EngrewButton> createState() => _EngrewButtonState();
}

class _EngrewButtonState extends State<EngrewButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = widget.onPressed != null && !widget.isLoading;

    final (bg, fg) = switch (widget.variant) {
      EngrewButtonVariant.primary => (
        theme.colorScheme.primary,
        theme.colorScheme.onPrimary,
      ),
      EngrewButtonVariant.accent => (EngrewColors.olive500, Colors.white),
      EngrewButtonVariant.tonal => (
        theme.colorScheme.primaryContainer,
        theme.colorScheme.onPrimaryContainer,
      ),
    };

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onPressed?.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(
            horizontal: EngrewSpacing.xl,
            vertical: EngrewSpacing.md,
          ),
          decoration: BoxDecoration(
            color: enabled ? bg : bg.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(EngrewRadii.md),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isLoading) ...[
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                ),
                const SizedBox(width: EngrewSpacing.sm),
              ] else if (widget.icon != null) ...[
                Icon(widget.icon, size: 19, color: fg),
                const SizedBox(width: EngrewSpacing.sm),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
