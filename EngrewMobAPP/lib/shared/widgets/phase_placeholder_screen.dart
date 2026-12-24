import 'package:flutter/material.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/theme/liquid_glass.dart';
import '../../l10n/app_localizations.dart';

/// Clean branded shell tab placeholder until each module's implementation phase.
class PhasePlaceholderScreen extends StatelessWidget {
  const PhasePlaceholderScreen({
    super.key,
    required this.title,
    required this.icon,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (trailing != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
              child: Center(child: trailing),
            ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(EngrewSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: EngrewColors.teal500.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(EngrewRadii.lg),
                ),
                child: Icon(icon, size: 32, color: EngrewColors.teal500),
              ),
              const SizedBox(height: EngrewSpacing.lg),
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: EngrewSpacing.xs),
              Text(
                l10n.comingInNextPhase,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
