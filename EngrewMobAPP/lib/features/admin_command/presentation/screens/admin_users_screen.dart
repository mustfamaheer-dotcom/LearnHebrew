import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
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
import '../widgets/admin_glass_sheet.dart';
import '../widgets/admin_student_profile_sheet.dart';

/// Full-parity **Liquid Glass** Admin Users, Students CRM & Family Manager.
///
/// Mirrors website `StudentCrmTable`, `EditStudentProfileModal`,
/// `FamilyManagementModal`, and `AddChildModal`:
/// - Live search + role filters (`All`, `Students`, `Teachers`, `Sales`, `CS`, `Admins`)
/// - Create User (`POST /users`)
/// - Edit User / Student Profile (`PATCH /users/:id`, `PUT /users/:id/profile`)
/// - Assign Package (`POST /packages/:id/assign`)
/// - Grant Bonus Lesson Credits with Session Type (`POST /users/:id/bonus-lesson`)
/// - Grant Custom Store Coins (`POST /store/grant-coins`)
/// - Family Management: View Family, Add Child, Link Student, Unlink (`GET/POST/DELETE /users/:id/*`)
/// - Toggle Active/Suspended, Reset Password, Delete User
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

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openCreateUserSheet() {
    final firstCtrl = TextEditingController();
    final lastCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'STUDENT';
    bool submitting = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Create New User',
      subtitle: 'Add a student, teacher, or staff member',
      icon: Icons.person_add_rounded,
      accentColor: EngrewColors.olive500,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: firstCtrl,
                    decoration: const InputDecoration(labelText: 'First Name'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: lastCtrl,
                    decoration: const InputDecoration(labelText: 'Last Name'),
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
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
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
                    onSelected: (_) => setModalState(() => selectedRole = r),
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
                  _showSnack(
                    'Please enter first name, last name & valid email.',
                  );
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
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('User created successfully!');
                } on AppFailure catch (e) {
                  setModalState(() => submitting = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openEditUserSheet(AdminUserItem user) {
    final firstCtrl = TextEditingController(text: user.firstName);
    final lastCtrl = TextEditingController(text: user.lastName);
    final emailCtrl = TextEditingController(text: user.email);
    final phoneCtrl = TextEditingController(text: user.phone ?? '');
    final notesCtrl = TextEditingController(text: user.notes ?? '');
    String role = user.role;
    String? selectedLevel = user.levelCode;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Edit ${user.firstName}',
      subtitle: user.email,
      icon: Icons.edit_rounded,
      accentColor: EngrewColors.teal400,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: firstCtrl,
                    decoration: const InputDecoration(labelText: 'First Name'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: lastCtrl,
                    decoration: const InputDecoration(labelText: 'Last Name'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: EngrewSpacing.md),
            Text(
              'Role',
              style: Theme.of(ctx).textTheme.labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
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
                    selected: role == r,
                    onSelected: (_) => setModalState(() => role = r),
                  ),
              ],
            ),
            if (user.role == 'STUDENT') ...[
              const SizedBox(height: EngrewSpacing.md),
              Text(
                'Hebrew Level',
                style: Theme.of(ctx).textTheme.labelMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final lvl in const [
                    'BEGINNER',
                    'ELEMENTARY',
                    'INTERMEDIATE',
                    'UPPER_INTERMEDIATE',
                    'ADVANCED',
                    'FLUENT',
                  ])
                    ChoiceChip(
                      label: Text(lvl.replaceAll('_', ' ')),
                      selected: selectedLevel == lvl,
                      onSelected: (_) =>
                          setModalState(() => selectedLevel = lvl),
                    ),
                ],
              ),
              const SizedBox(height: EngrewSpacing.sm),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Admin / CRM Notes',
                  alignLabelWithHint: true,
                ),
              ),
            ],
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Save Changes',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                setModalState(() => saving = true);
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (user.role == 'STUDENT') {
                    await repo.updateStudentProfile(user.id, {
                      'firstName': firstCtrl.text.trim(),
                      'lastName': lastCtrl.text.trim(),
                      'email': emailCtrl.text.trim(),
                      'phone': phoneCtrl.text.trim().isEmpty
                          ? null
                          : phoneCtrl.text.trim(),
                      'notes': notesCtrl.text.trim(),
                    });
                    if (selectedLevel != null &&
                        selectedLevel != user.levelCode) {
                      await repo.updateUser(user.id, {
                        'level': selectedLevel,
                        if (role != user.role) 'role': role,
                      });
                    } else if (role != user.role) {
                      await repo.updateUser(user.id, {'role': role});
                    }
                  } else {
                    await repo.updateUser(user.id, {
                      'firstName': firstCtrl.text.trim(),
                      'lastName': lastCtrl.text.trim(),
                      'email': emailCtrl.text.trim(),
                      if (phoneCtrl.text.trim().isNotEmpty)
                        'phone': phoneCtrl.text.trim(),
                      'role': role,
                    });
                  }
                  ref.invalidate(adminUsersProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Profile updated!');
                } on AppFailure catch (e) {
                  setModalState(() => saving = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAssignPackageSheet(AdminUserItem user) async {
    final studentId = user.studentId;
    if (studentId == null) {
      _showSnack('Student profile not found for this user.');
      return;
    }

    List<Map<String, dynamic>> packages = const [];
    try {
      packages = await ref
          .read(adminCommandRepositoryProvider)
          .fetchListEndpoint(ApiEndpoints.packages, wrapKey: 'packages');
    } on AppFailure catch (e) {
      _showSnack(e.message);
      return;
    }
    if (!mounted) return;
    if (packages.isEmpty) {
      _showSnack('No packages available to assign.');
      return;
    }

    String selectedPkgId = '${packages.first['id']}';
    final customCreditsCtrl = TextEditingController();
    bool assigning = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Assign Package',
      subtitle: 'Assign a lesson bundle to ${user.fullName}',
      icon: Icons.inventory_2_rounded,
      accentColor: const Color(0xFFD4AF37),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final pkg in packages)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RadioListTile<String>(
                  value: '${pkg['id']}',
                  groupValue: selectedPkgId,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: Theme.of(ctx).brightness == Brightness.dark
                      ? Colors.white.withValues(alpha: 0.05)
                      : EngrewColors.slate100,
                  title: Text(
                    '${pkg['name'] ?? 'Package'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${pkg['totalLessons'] ?? pkg['lessonsCount'] ?? 0} lessons · ${pkg['validityDays'] ?? 30} days · ${pkg['currency'] ?? 'USD'} ${pkg['price'] ?? 0}',
                  ),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedPkgId = v);
                  },
                ),
              ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: customCreditsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Custom Credits Override (optional)',
                hintText: 'Leave blank to use package default',
              ),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Assign Package',
              icon: Icons.check_circle_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: assigning,
              onPressed: () async {
                setModalState(() => assigning = true);
                try {
                  final custom = int.tryParse(customCreditsCtrl.text.trim());
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .assignPackageToStudent(
                        packageId: selectedPkgId,
                        studentId: studentId,
                        customCredits: custom,
                      );
                  ref.invalidate(adminUsersProvider);
                  ref.invalidate(adminOverviewProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Package assigned to ${user.firstName}!');
                } on AppFailure catch (e) {
                  setModalState(() => assigning = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openBonusLessonSheet(AdminUserItem user) async {
    List<Map<String, dynamic>> sessionTypes = const [];
    try {
      sessionTypes = await ref
          .read(adminCommandRepositoryProvider)
          .fetchListEndpoint(ApiEndpoints.sessionTypes);
    } on AppFailure catch (e) {
      _showSnack(e.message);
      return;
    }
    if (!mounted) return;
    if (sessionTypes.isEmpty) {
      _showSnack('No session types configured.');
      return;
    }

    String selectedTypeId = '${sessionTypes.first['id']}';
    int quantity = 1;
    final reasonCtrl = TextEditingController(text: 'Admin bonus credit');
    bool submitting = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Grant Bonus Lesson',
      subtitle: 'Add bonus credits for ${user.fullName}',
      icon: Icons.add_circle_outline_rounded,
      accentColor: EngrewColors.teal400,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Session Type',
              style: Theme.of(ctx).textTheme.labelMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final st in sessionTypes)
                  ChoiceChip(
                    label: Text(
                      '${st['labelEn'] ?? st['name']} (${st['durationMinutes'] ?? 25}m)',
                    ),
                    selected: selectedTypeId == '${st['id']}',
                    onSelected: (_) =>
                        setModalState(() => selectedTypeId = '${st['id']}'),
                  ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.md),
            Row(
              children: [
                Text(
                  'Quantity: $quantity',
                  style: Theme.of(ctx).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                IconButton(
                  onPressed: quantity > 1
                      ? () => setModalState(() => quantity--)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                IconButton(
                  onPressed: quantity < 50
                      ? () => setModalState(() => quantity++)
                      : null,
                  icon: const Icon(Icons.add_circle_outline_rounded),
                ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Grant +$quantity Lesson${quantity > 1 ? 's' : ''}',
              icon: Icons.card_giftcard_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: submitting,
              onPressed: () async {
                setModalState(() => submitting = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .grantBonusLesson(
                        userId: user.id,
                        sessionTypeId: selectedTypeId,
                        quantity: quantity,
                        reason: reasonCtrl.text.trim().isEmpty
                            ? 'Admin bonus'
                            : reasonCtrl.text.trim(),
                      );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(
                    '+$quantity bonus lesson(s) granted to ${user.firstName}!',
                  );
                } on AppFailure catch (e) {
                  setModalState(() => submitting = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openGrantCoinsSheet(AdminUserItem user) {
    final studentId = user.studentId;
    if (studentId == null) return;
    final amountCtrl = TextEditingController(text: '100');
    final reasonCtrl = TextEditingController(text: 'Admin reward');
    bool submitting = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Grant Store Coins',
      subtitle: 'Adjust coin balance for ${user.fullName}',
      icon: Icons.monetization_on_rounded,
      accentColor: const Color(0xFFD4AF37),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final preset in const [50, 100, 250, 500])
                  ActionChip(
                    label: Text('+$preset'),
                    onPressed: () =>
                        setModalState(() => amountCtrl.text = '$preset'),
                  ),
              ],
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: amountCtrl,
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              decoration: const InputDecoration(
                labelText: 'Coin Amount (negative to deduct)',
              ),
            ),
            const SizedBox(height: EngrewSpacing.sm),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(labelText: 'Reason'),
            ),
            const SizedBox(height: EngrewSpacing.lg),
            EngrewButton(
              label: 'Apply Coins',
              icon: Icons.monetization_on_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: submitting,
              onPressed: () async {
                final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
                if (amount == 0) return;
                setModalState(() => submitting = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .grantCoins(
                        studentId: studentId,
                        amount: amount,
                        reason: reasonCtrl.text.trim().isEmpty
                            ? 'Admin reward'
                            : reasonCtrl.text.trim(),
                      );
                  ref.invalidate(adminUsersProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Coins updated for ${user.firstName}!');
                } on AppFailure catch (e) {
                  setModalState(() => submitting = false);
                  _showSnack(e.message);
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openFamilySheet(AdminUserItem user) async {
    Map<String, dynamic> family = const {};
    try {
      family = await ref
          .read(adminCommandRepositoryProvider)
          .fetchFamily(user.id);
    } on AppFailure catch (e) {
      _showSnack(e.message);
      return;
    }
    if (!mounted) return;

    final allUsers = ref.read(adminUsersProvider).value ?? const [];
    final linkableStudents = allUsers
        .where(
          (u) =>
              u.role == 'STUDENT' && u.id != user.id && u.parentId != user.id,
        )
        .toList(growable: false);

    final childFirstCtrl = TextEditingController();
    final childLastCtrl = TextEditingController(text: user.lastName);
    final childPassCtrl = TextEditingController();
    String? selectedLinkId;
    bool busy = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Family Management',
      subtitle: '${user.fullName} · Parent & Child Profiles',
      icon: Icons.family_restroom_rounded,
      accentColor: EngrewColors.olive500,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final parent = family['parent'] is Map<String, dynamic>
              ? family['parent'] as Map<String, dynamic>
              : null;
          final rawChildren = family['children'] is List
              ? (family['children'] as List)
                    .whereType<Map<String, dynamic>>()
                    .toList(growable: false)
              : const <Map<String, dynamic>>[];

          Future<void> reloadFamily() async {
            final updated = await ref
                .read(adminCommandRepositoryProvider)
                .fetchFamily(user.id);
            setModalState(() => family = updated);
            ref.invalidate(adminUsersProvider);
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (parent != null) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.supervisor_account_rounded,
                    color: EngrewColors.teal400,
                  ),
                  title: Text(
                    'Parent: ${parent['firstName'] ?? ''} ${parent['lastName'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text('${parent['email'] ?? ''}'),
                  trailing: TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setModalState(() => busy = true);
                            try {
                              await ref
                                  .read(adminCommandRepositoryProvider)
                                  .unlinkFamily(user.id);
                              await reloadFamily();
                              _showSnack('Unlinked from parent.');
                            } on AppFailure catch (e) {
                              _showSnack(e.message);
                            } finally {
                              setModalState(() => busy = false);
                            }
                          },
                    child: const Text('Unlink'),
                  ),
                ),
                const Divider(),
              ],
              Text(
                'Linked Children (${rawChildren.length})',
                style: Theme.of(ctx).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              if (rawChildren.isEmpty)
                Text(
                  'No linked child accounts yet.',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: EngrewColors.mutedText(Theme.of(ctx).brightness),
                  ),
                )
              else
                for (final c in rawChildren)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.child_care_rounded,
                      color: EngrewColors.olive500,
                    ),
                    title: Text(
                      '${c['firstName'] ?? ''} ${c['lastName'] ?? ''}'.trim(),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${c['email'] ?? c['familyRole'] ?? 'CHILD'}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(
                        Icons.link_off_rounded,
                        color: Color(0xFFEF4444),
                      ),
                      onPressed: busy
                          ? null
                          : () async {
                              setModalState(() => busy = true);
                              try {
                                await ref
                                    .read(adminCommandRepositoryProvider)
                                    .unlinkFamily('${c['id']}');
                                await reloadFamily();
                                _showSnack('Child unlinked.');
                              } on AppFailure catch (e) {
                                _showSnack(e.message);
                              } finally {
                                setModalState(() => busy = false);
                              }
                            },
                    ),
                  ),
              const Divider(height: 24),
              Text(
                'Add New Child Profile',
                style: Theme.of(ctx).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: childFirstCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Child First Name',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: childLastCtrl,
                      decoration: const InputDecoration(labelText: 'Last Name'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: childPassCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (optional)',
                ),
              ),
              const SizedBox(height: 10),
              EngrewButton(
                label: 'Create & Link Child',
                icon: Icons.person_add_alt_1_rounded,
                variant: EngrewButtonVariant.accent,
                isLoading: busy,
                onPressed: () async {
                  if (childFirstCtrl.text.trim().isEmpty ||
                      childLastCtrl.text.trim().isEmpty) {
                    return;
                  }
                  setModalState(() => busy = true);
                  try {
                    await ref
                        .read(adminCommandRepositoryProvider)
                        .createChild(
                          parentId: user.id,
                          firstName: childFirstCtrl.text,
                          lastName: childLastCtrl.text,
                          password: childPassCtrl.text,
                        );
                    childFirstCtrl.clear();
                    childPassCtrl.clear();
                    await reloadFamily();
                    _showSnack('Child profile created & linked!');
                  } on AppFailure catch (e) {
                    _showSnack(e.message);
                  } finally {
                    setModalState(() => busy = false);
                  }
                },
              ),
              if (linkableStudents.isNotEmpty) ...[
                const Divider(height: 24),
                Text(
                  'Link Existing Student',
                  style: Theme.of(ctx).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedLinkId,
                  hint: const Text('Choose student to link'),
                  items: [
                    for (final s in linkableStudents)
                      DropdownMenuItem(
                        value: s.id,
                        child: Text('${s.fullName} (${s.email})'),
                      ),
                  ],
                  onChanged: (v) => setModalState(() => selectedLinkId = v),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: (busy || selectedLinkId == null)
                      ? null
                      : () async {
                          setModalState(() => busy = true);
                          try {
                            await ref
                                .read(adminCommandRepositoryProvider)
                                .linkFamily(
                                  parentId: user.id,
                                  childUserId: selectedLinkId!,
                                );
                            selectedLinkId = null;
                            await reloadFamily();
                            _showSnack('Student linked to family!');
                          } on AppFailure catch (e) {
                            _showSnack(e.message);
                          } finally {
                            setModalState(() => busy = false);
                          }
                        },
                  icon: const Icon(Icons.link_rounded),
                  label: const Text('Link Selected Student'),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  void _openUserActionsSheet(AdminUserItem user) {
    showAdminGlassSheet<void>(
      context: context,
      title: user.fullName,
      subtitle: '${user.email} · ${user.role}',
      icon: Icons.manage_accounts_rounded,
      accentColor: _roleColor(user.role),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(
              Icons.edit_outlined,
              color: EngrewColors.teal400,
            ),
            title: const Text('Edit Profile & Details'),
            onTap: () {
              Navigator.of(ctx).pop();
              _openEditUserSheet(user);
            },
          ),
          if (user.role == 'STUDENT') ...[
            ListTile(
              leading: const Icon(
                Icons.inventory_2_outlined,
                color: Color(0xFFD4AF37),
              ),
              title: const Text('Assign Lesson Package'),
              onTap: () {
                Navigator.of(ctx).pop();
                _openAssignPackageSheet(user);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.add_circle_outline_rounded,
                color: EngrewColors.teal400,
              ),
              title: const Text('Grant Bonus Lesson Credits'),
              onTap: () {
                Navigator.of(ctx).pop();
                _openBonusLessonSheet(user);
              },
            ),
            if (user.studentId != null)
              ListTile(
                leading: const Icon(
                  Icons.monetization_on_outlined,
                  color: Color(0xFFD4AF37),
                ),
                title: const Text('Grant / Adjust Store Coins'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _openGrantCoinsSheet(user);
                },
              ),
            ListTile(
              leading: const Icon(
                Icons.family_restroom_rounded,
                color: EngrewColors.olive500,
              ),
              title: const Text('Family Management (Parent / Children)'),
              onTap: () {
                Navigator.of(ctx).pop();
                _openFamilySheet(user);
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
                _showSnack(
                  user.isActive ? 'Account suspended.' : 'Account reactivated.',
                );
              } on AppFailure catch (e) {
                _showSnack(e.message);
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
                if (temp != null) {
                  await Clipboard.setData(ClipboardData(text: temp));
                }
                _showSnack(
                  temp != null
                      ? 'Temp password copied: $temp'
                      : 'Password reset completed.',
                );
              } on AppFailure catch (e) {
                _showSnack(e.message);
              }
            },
          ),
          ListTile(
            leading: const Icon(
              Icons.delete_forever_outlined,
              color: Color(0xFFEF4444),
            ),
            title: const Text(
              'Deactivate / Delete User',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
            onTap: () async {
              Navigator.of(ctx).pop();
              final ok = await showEngrewGlassConfirmDialog(
                context: context,
                title: 'Delete ${user.firstName}?',
                message: 'This deactivates ${user.email} from the platform.',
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
                _showSnack('User removed.');
              } on AppFailure catch (e) {
                _showSnack(e.message);
              }
            },
          ),
        ],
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
                                onTap: () {
                                  if (u.role.toUpperCase() == 'STUDENT') {
                                    showAdminStudentProfileSheet(
                                      context: context,
                                      user: u,
                                      onOpenActions: () =>
                                          _openUserActionsSheet(u),
                                    );
                                  } else {
                                    _openUserActionsSheet(u);
                                  }
                                },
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
                                    if (u.isParent) 'Parent',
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
