import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../providers/family_controller.dart';

/// Compact Family Profile Switcher Pill (`S10`) displayed in the Student header
/// when the household has 2+ linked profiles (Parent / Child / Spouse).
class FamilyProfileSwitcherPill extends ConsumerWidget {
  const FamilyProfileSwitcherPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final familyAsync = ref.watch(familyOverviewProvider);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;

    if (authState is! AuthAuthenticated) return const SizedBox.shrink();

    return familyAsync.maybeWhen(
      data: (overview) {
        if (!overview.hasFamily) return const SizedBox.shrink();
        final active = authState.user;
        final theme = Theme.of(context);

        return Material(
          color: theme.colorScheme.primaryContainer.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(EngrewRadii.pill),
          child: InkWell(
            borderRadius: BorderRadius.circular(EngrewRadii.pill),
            onTap: () => _openSwitcherSheet(context, ref, active.id),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 10, 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EngrewAdaptiveImage(
                    src: active.avatarUrl,
                    size: 26,
                    apiOrigin: apiOrigin,
                    fallbackName: active.firstName,
                  ),
                  const SizedBox(width: 6),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 90),
                    child: Text(
                      active.firstName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ],
              ),
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  Future<void> _openSwitcherSheet(
    BuildContext context,
    WidgetRef ref,
    String activeUserId,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => _FamilySwitcherSheet(activeUserId: activeUserId),
    );
  }
}

class _FamilySwitcherSheet extends ConsumerStatefulWidget {
  const _FamilySwitcherSheet({required this.activeUserId});

  final String activeUserId;

  @override
  ConsumerState<_FamilySwitcherSheet> createState() =>
      _FamilySwitcherSheetState();
}

class _FamilySwitcherSheetState extends ConsumerState<_FamilySwitcherSheet> {
  String? _switchingId;
  String? _errorText;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final overview = ref.watch(familyOverviewProvider).value;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          EngrewSpacing.lg,
          0,
          EngrewSpacing.lg,
          EngrewSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.familyAccountsTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: 2),
            Text(l10n.switchProfileHint, style: theme.textTheme.bodyMedium),
            if (_errorText != null) ...[
              const SizedBox(height: EngrewSpacing.sm),
              Text(
                _errorText!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: EngrewSpacing.md),
            for (final member in overview?.members ?? const [])
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: EngrewSpacing.sm,
                  vertical: 2,
                ),
                leading: EngrewAdaptiveImage(
                  src: member.avatarUrl,
                  size: 42,
                  apiOrigin: apiOrigin,
                  fallbackName: member.firstName,
                ),
                title: Text(
                  member.fullName,
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  [
                    if (member.familyRole != null) member.familyRole!,
                    if (member.levelCode != null) member.levelCode!,
                  ].join(' · '),
                  style: theme.textTheme.labelSmall,
                ),
                trailing: _switchingId == member.id
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : member.id == widget.activeUserId
                    ? Chip(
                        label: Text(l10n.activeBadge),
                        backgroundColor: EngrewColors.olive500.withValues(
                          alpha: 0.18,
                        ),
                        side: BorderSide.none,
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap:
                    (_switchingId != null || member.id == widget.activeUserId)
                    ? null
                    : () => _handleSwitch(member.id),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSwitch(String targetUserId) async {
    setState(() {
      _switchingId = targetUserId;
      _errorText = null;
    });
    try {
      await ref.read(familySwitchActionProvider)(targetUserId);
      if (mounted) Navigator.of(context).pop();
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() {
          _errorText = e.message;
          _switchingId = null;
        });
      }
    }
  }
}
