import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/admin_command_repository.dart';

/// Full-parity **Liquid Glass** Admin Users, Students CRM & Teachers Manager.
///
/// Supports:
/// - Live search + role filters (`All`, `Students`, `Teachers`, `Sales/CS`, `Admins`)
/// - Create User (`POST /users`)
/// - Toggle Active/Suspended (`PATCH /users/:id`)
/// - Reset Password (`POST /users/:id/reset-password`)
/// - Grant Bonus Lesson Credits (`POST /users/:id/bonus-lesson`)
/// - Grant Store Coins (`POST /store/grant-coins`)
/// - Delete User (`DELETE /users/:id`)
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  String _roleFilter = 'ALL';
  String _search = '';

  Color _roleColor(String role) => switch (role.toUpperCase()) {
    'SUPER_ADMIN' || 'ADMIN' => const Color(0xFFA855F7),
    'TEACHER' => EngrewColors.teal500,
    'SALES' || 'CS' => const Color(0xFFF59E0B),
    _ => EngrewColors.olive500,
  };

  void _openCreateUserSheet() {
    final firstCtrl = TextEditingController();
    final lastCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'STUDENT';
    bool submitting = false;

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          margin: const EdgeInsets.all(EngrewSpacing.md),
          padding: EdgeInsets.fromLTRB(
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl,
            EngrewSpacing.xl + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          decoration: BoxDecoration(
            color: Theme.of(ctx).brightness == Brightness.dark
                ? const Color(0xFF061A22)
                : Colors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Create New User',
                  style: Theme.of(ctx).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: EngrewSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: firstCtrl,
                        decoration: const InputDecoration(
                          labelText: 'First Name',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: lastCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Last Name',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: EngrewSpacing.sm),
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone (optional)',
                  ),
                ),
                const SizedBox(height: EngrewSpacing.sm),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Initial Password (min 6 chars)',
                  ),
                ),
                const SizedBox(height: EngrewSpacing.md),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final r in const [
                      'STUDENT',
                      'TEACHER',
                      'SALES',
                      'CS',
                      'ADMIN',
                    ])
                      ChoiceChip(
                        label: Text(r),
                        selected: selectedRole == r,
                        onSelected: (_) =>
                            setModalState(() => selectedRole = r),
                      ),
                  ],
                ),
                const SizedBox(height: EngrewSpacing.lg),
                EngrewButton(
                  label: 'Create User',
                  icon: Icons.person_add_rounded,
                  variant: EngrewButtonVariant.accent,
                  isLoading: submitting,
                  onPressed: () async {
                    if (firstCtrl.text.trim().isEmpty ||
                        lastCtrl.text.trim().isEmpty ||
                        !emailCtrl.text.contains('@')) {
                      return;
                    }
                    setModalState(() => submitting = true);
                    try {
                      await ref
                          .read(adminCommandRepositoryProvider)
                          .createUser(
                            firstName: firstCtrl.text,
                            lastName: lastCtrl.text,
                            email: emailCtrl.text,
                            phone: phoneCtrl.text,
                            password: passCtrl.text,
                            role: selectedRole,
                          );
                      ref.invalidate(adminUsersProvider);
                      ref.invalidate(adminOverviewProvider);
                      if (ctx.mounted) {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('User created successfully!'),
                          ),
                        );
                      }
                    } on AppFailure catch (e) {
                      setModalState(() => submitting = false);
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openUserActionsSheet(AdminUserItem user) {
    final theme = Theme.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(EngrewSpacing.md),
        padding: const EdgeInsets.all(EngrewSpacing.lg),
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.dark
              ? const Color(0xFF061A22)
              : Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.fullName,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              '${user.email} · ${user.role}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: EngrewColors.mutedText(theme.brightness),
              ),
            ),
            const Divider(height: 24),
            if (user.role == 'STUDENT') ...[
              ListTile(
                leading: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: EngrewColors.teal400,
                ),
                title: const Text('Grant Bonus Lesson Credit (+1)'),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  try {
                    await ref
                        .read(adminCommandRepositoryProvider)
                        .grantBonusCredits(userId: user.id, credits: 1);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '+1 bonus credit granted to ${user.firstName}!',
                          ),
                        ),
                      );
                    }
                  } on AppFailure catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(e.message)));
                    }
                  }
                },
              ),
              if (user.studentId != null)
                ListTile(
                  leading: const Icon(
                    Icons.monetization_on_outlined,
                    color: Color(0xFFD4AF37),
                  ),
                  title: const Text('Grant 100 Store Coins'),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    try {
                      await ref
                          .read(adminCommandRepositoryProvider)
                          .grantCoins(studentId: user.studentId!, amount: 100);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '+100 coins gifted to ${user.firstName}!',
                            ),
                          ),
                        );
                      }
                    } on AppFailure catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(SnackBar(content: Text(e.message)));
                      }
                    }
                  },
                ),
            ],
            ListTile(
              leading: Icon(
                user.isActive
                    ? Icons.pause_circle_outline_rounded
                    : Icons.play_circle_outline_rounded,
                color: const Color(0xFFF59E0B),
              ),
              title: Text(
                user.isActive ? 'Suspend Account' : 'Reactivate Account',
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .toggleUserActive(
                        userId: user.id,
                        isActive: !user.isActive,
                      );
                  ref.invalidate(adminUsersProvider);
                } on AppFailure catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.lock_reset_rounded),
              title: const Text('Reset User Password'),
              onTap: () async {
                Navigator.of(ctx).pop();
                try {
                  final temp = await ref
                      .read(adminCommandRepositoryProvider)
                      .resetUserPassword(user.id);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          temp != null
                              ? 'Temp password: $temp'
                              : 'Password reset completed.',
                        ),
                      ),
                    );
                  }
                } on AppFailure catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_forever_outlined,
                color: Color(0xFFEF4444),
              ),
              title: const Text(
                'Delete User',
                style: TextStyle(color: Color(0xFFEF4444)),
              ),
              onTap: () async {
                Navigator.of(ctx).pop();
                final ok = await showEngrewGlassConfirmDialog(
                  context: context,
                  title: 'Delete ${user.firstName}?',
                  message:
                      'This permanently removes ${user.email} from the platform.',
                  confirmLabel: 'Delete',
                  cancelLabel: 'Cancel',
                  icon: Icons.delete_forever_rounded,
                  isDestructive: true,
                );
                if (ok != true || !mounted) return;
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .deleteUser(user.id);
                  ref.invalidate(adminUsersProvider);
                } on AppFailure catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(e.message)));
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final usersAsync = ref.watch(adminUsersProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Users & CRM'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.md),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _openCreateUserSheet,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: const Text('Add'),
            ),
          ),
        ],
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Search Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                    EngrewSpacing.lg,
                    EngrewSpacing.xs,
                  ),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    onTapOutside: (_) =>
                        FocusManager.instance.primaryFocus?.unfocus(),
                    decoration: InputDecoration(
                      hintText: 'Search by name, email, or phone...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(EngrewRadii.pill),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),

                // Role Filter Pills
                SizedBox(
                  height: 38,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: EngrewSpacing.lg,
                    ),
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final r in const [
                        ('ALL', 'All'),
                        ('STUDENT', 'Students'),
                        ('TEACHER', 'Teachers'),
                        ('SALES', 'Sales'),
                        ('CS', 'CS'),
                        ('ADMIN', 'Admins'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(r.$2),
                            selected: _roleFilter == r.$1,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              setState(() => _roleFilter = r.$1);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: EngrewSpacing.xs),

                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(adminUsersProvider);
                      await ref.read(adminUsersProvider.future);
                    },
                    child: usersAsync.when(
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (err, _) => Center(child: Text(err.toString())),
                      data: (all) {
                        final filtered = all
                            .where((u) {
                              if (_roleFilter == 'ADMIN' &&
                                  u.role != 'ADMIN' &&
                                  u.role != 'SUPER_ADMIN') {
                                return false;
                              } else if (_roleFilter != 'ALL' &&
                                  _roleFilter != 'ADMIN' &&
                                  u.role != _roleFilter) {
                                return false;
                              }
                              if (_search.trim().isNotEmpty) {
                                final q = _search.toLowerCase();
                                return u.fullName.toLowerCase().contains(q) ||
                                    u.email.toLowerCase().contains(q) ||
                                    (u.phone ?? '').toLowerCase().contains(q);
                              }
                              return true;
                            })
                            .toList(growable: false);

                        if (filtered.isEmpty) {
                          return const Center(
                            child: Text('No users match your filter.'),
                          );
                        }

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.xs,
                            EngrewSpacing.lg,
                            132,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: EngrewSpacing.sm),
                          itemBuilder: (_, idx) {
                            final u = filtered[idx];
                            final roleClr = _roleColor(u.role);
                            return LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 20,
                              padding: EdgeInsets.zero,
                              child: ListTile(
                                onTap: () => _openUserActionsSheet(u),
                                leading: EngrewAdaptiveImage(
                                  src: u.avatarUrl,
                                  size: 44,
                                  apiOrigin: apiOrigin,
                                  fallbackName: u.firstName,
                                ),
                                title: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        u.fullName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                      ),
                                    ),
                                    if (!u.isActive) ...[
                                      const SizedBox(width: 6),
                                      const Icon(
                                        Icons.block_rounded,
                                        size: 14,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ],
                                  ],
                                ),
                                subtitle: Text(
                                  [
                                    u.email,
                                    if (u.levelCode != null)
                                      'Lvl ${u.levelCode}',
                                  ].join(' · '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: EngrewColors.mutedText(
                                      theme.brightness,
                                    ),
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      EngrewRadii.pill,
                                    ),
                                    color: roleClr.withValues(alpha: 0.16),
                                  ),
                                  child: Text(
                                    u.role,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: roleClr,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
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
