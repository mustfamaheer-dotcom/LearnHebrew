import 'package:flutter/material.dart';

import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';

/// Shared iOS 26 Liquid Glass modal bottom sheet shell for Admin Command flows.
///
/// Always uses `useRootNavigator: true`, handles keyboard insets + bottom safe
/// area, and adapts cleanly between Light and Dark mode.
Future<T?> showAdminGlassSheet<T>({
  required BuildContext context,
  required String title,
  String? subtitle,
  IconData icon = Icons.tune_rounded,
  Color? accentColor,
  required Widget Function(BuildContext sheetContext) builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final isDark = theme.brightness == Brightness.dark;
      final accent = accentColor ?? EngrewColors.teal400;
      final bottomPad =
          MediaQuery.viewInsetsOf(ctx).bottom +
          MediaQuery.viewPaddingOf(ctx).bottom;

      return SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.88,
          ),
          margin: const EdgeInsets.fromLTRB(
            EngrewSpacing.md,
            0,
            EngrewSpacing.md,
            EngrewSpacing.md,
          ),
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.md,
            EngrewSpacing.xl,
            EngrewSpacing.xl + bottomPad,
          ),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF061A22) : Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.16)
                  : EngrewColors.teal900.withValues(alpha: 0.12),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.16),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(99),
                    color: isDark ? Colors.white24 : EngrewColors.slate200,
                  ),
                ),
              ),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      color: accent.withValues(alpha: 0.16),
                    ),
                    child: Icon(icon, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (subtitle != null && subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: EngrewColors.mutedText(theme.brightness),
                            ),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: EngrewSpacing.md),
              Flexible(child: SingleChildScrollView(child: builder(ctx))),
            ],
          ),
        ),
      );
    },
  );
}
