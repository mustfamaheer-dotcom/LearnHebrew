import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/engrew_glass_dialog.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/admin_command_repository.dart';
import '../widgets/admin_glass_sheet.dart';

/// Full-parity **Liquid Glass** Enterprise Configuration CRUD Hub
/// mirroring `EnterpriseTabsContainer.tsx`:
/// - **Levels** (Create, Edit, Toggle Active, Delete)
/// - **Languages** (Create, Edit, Toggle Active, Delete)
/// - **Session Types** (Create, Edit, Toggle Active, Delete)
/// - **Point Rules** (Edit points, description, toggle active)
/// - **Roles Matrix** (Create custom role, Edit permissions checklist, Delete non-system role)
class AdminEnterpriseConfigScreen extends ConsumerStatefulWidget {
  const AdminEnterpriseConfigScreen({super.key});

  @override
  ConsumerState<AdminEnterpriseConfigScreen> createState() =>
      _AdminEnterpriseConfigScreenState();
}

class _AdminEnterpriseConfigScreenState
    extends ConsumerState<AdminEnterpriseConfigScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  static const _levelsKey = (endpoint: ApiEndpoints.levels, wrapKey: null);
  static const _langsKey = (endpoint: ApiEndpoints.languages, wrapKey: null);
  static const _sessionsKey = (
    endpoint: ApiEndpoints.sessionTypes,
    wrapKey: null,
  );
  static const _rulesKey = (endpoint: ApiEndpoints.pointRules, wrapKey: null);

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _handleAdd() {
    switch (_tabCtrl.index) {
      case 0:
        _openLevelEditor();
      case 1:
        _openLanguageEditor();
      case 2:
        _openSessionTypeEditor();
      case 3:
        _showSnack('Tap any point rule to edit its reward value.');
      case 4:
        _openCreateRoleSheet();
    }
  }

  // ── 1. Levels CRUD ────────────────────────────────────────────────────────

  void _openLevelEditor({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final codeCtrl = TextEditingController(
      text: (existing?['code'] ?? '').toString(),
    );
    final enCtrl = TextEditingController(
      text: (existing?['labelEn'] ?? '').toString(),
    );
    final heCtrl = TextEditingController(
      text: (existing?['labelHe'] ?? '').toString(),
    );
    final orderCtrl = TextEditingController(
      text: '${existing?['sortOrder'] ?? 1}',
    );
    final colorCtrl = TextEditingController(
      text: (existing?['color'] ?? '#14B8A6').toString(),
    );
    bool isActive = existing?['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit CEFR Level' : 'New CEFR Level',
      icon: Icons.stairs_rounded,
      accentColor: EngrewColors.teal400,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isEdit) ...[
              TextField(
                controller: codeCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Level Code (e.g. A1, B2)',
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: enCtrl,
              decoration: const InputDecoration(labelText: 'Label (EN)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: heCtrl,
              decoration: const InputDecoration(labelText: 'Label (HE)'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: orderCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Sort Order'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: colorCtrl,
                    decoration: const InputDecoration(labelText: 'Hex Color'),
                  ),
                ),
              ],
            ),
            if (isEdit)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: isActive,
                onChanged: (v) => setModalState(() => isActive = v),
              ),
            const SizedBox(height: 12),
            EngrewButton(
              label: isEdit ? 'Save Level' : 'Create Level',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (enCtrl.text.trim().isEmpty ||
                    (!isEdit && codeCtrl.text.trim().isEmpty)) {
                  return;
                }
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  if (!isEdit) 'code': codeCtrl.text.trim().toUpperCase(),
                  'labelEn': enCtrl.text.trim(),
                  'labelHe': heCtrl.text.trim().isEmpty
                      ? enCtrl.text.trim()
                      : heCtrl.text.trim(),
                  'sortOrder': int.tryParse(orderCtrl.text.trim()) ?? 1,
                  'color': colorCtrl.text.trim().isEmpty
                      ? '#14B8A6'
                      : colorCtrl.text.trim(),
                  if (isEdit) 'isActive': isActive,
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updateLevel('${existing['id']}', payload);
                  } else {
                    await repo.createLevel(payload);
                  }
                  ref.invalidate(adminEndpointListProvider(_levelsKey));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(isEdit ? 'Level updated!' : 'Level created!');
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

  // ── 2. Languages CRUD ─────────────────────────────────────────────────────

  void _openLanguageEditor({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final codeCtrl = TextEditingController(
      text: (existing?['code'] ?? '').toString(),
    );
    final enCtrl = TextEditingController(
      text: (existing?['labelEn'] ?? '').toString(),
    );
    final nativeCtrl = TextEditingController(
      text: (existing?['labelNative'] ?? '').toString(),
    );
    final flagCtrl = TextEditingController(
      text: (existing?['flagEmoji'] ?? '🌐').toString(),
    );
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit Language' : 'Add Language',
      icon: Icons.translate_rounded,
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
                    controller: codeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'ISO Code (e.g. he, en, ar)',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 84,
                  child: TextField(
                    controller: flagCtrl,
                    decoration: const InputDecoration(labelText: 'Flag'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: enCtrl,
              decoration: const InputDecoration(labelText: 'English Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nativeCtrl,
              decoration: const InputDecoration(labelText: 'Native Name'),
            ),
            const SizedBox(height: 14),
            EngrewButton(
              label: isEdit ? 'Save Language' : 'Add Language',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (codeCtrl.text.trim().isEmpty ||
                    enCtrl.text.trim().isEmpty) {
                  return;
                }
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  'code': codeCtrl.text.trim().toLowerCase(),
                  'labelEn': enCtrl.text.trim(),
                  'labelNative': nativeCtrl.text.trim().isEmpty
                      ? enCtrl.text.trim()
                      : nativeCtrl.text.trim(),
                  'flagEmoji': flagCtrl.text.trim().isEmpty
                      ? '🌐'
                      : flagCtrl.text.trim(),
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updateLanguage('${existing['id']}', payload);
                  } else {
                    await repo.createLanguage(payload);
                  }
                  ref.invalidate(adminEndpointListProvider(_langsKey));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(isEdit ? 'Language updated!' : 'Language added!');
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

  // ── 3. Session Types CRUD ─────────────────────────────────────────────────

  void _openSessionTypeEditor({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(
      text: (existing?['name'] ?? '').toString(),
    );
    final durationCtrl = TextEditingController(
      text: '${existing?['durationMinutes'] ?? 25}',
    );
    final enCtrl = TextEditingController(
      text: (existing?['labelEn'] ?? '').toString(),
    );
    final heCtrl = TextEditingController(
      text: (existing?['labelHe'] ?? '').toString(),
    );
    bool isActive = existing?['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit Session Type' : 'New Session Type',
      icon: Icons.timer_rounded,
      accentColor: const Color(0xFF0EA5E9),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!isEdit) ...[
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Key Name (e.g. STANDARD_25)',
                ),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: durationCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Duration (min)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: enCtrl,
              decoration: const InputDecoration(labelText: 'Label (EN)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: heCtrl,
              decoration: const InputDecoration(labelText: 'Label (HE)'),
            ),
            if (isEdit)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Active'),
                value: isActive,
                onChanged: (v) => setModalState(() => isActive = v),
              ),
            const SizedBox(height: 12),
            EngrewButton(
              label: isEdit ? 'Save Session Type' : 'Create Session Type',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (enCtrl.text.trim().isEmpty ||
                    (!isEdit && nameCtrl.text.trim().isEmpty)) {
                  return;
                }
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  if (!isEdit) 'name': nameCtrl.text.trim(),
                  'durationMinutes':
                      int.tryParse(durationCtrl.text.trim()) ?? 25,
                  'labelEn': enCtrl.text.trim(),
                  'labelHe': heCtrl.text.trim().isEmpty
                      ? enCtrl.text.trim()
                      : heCtrl.text.trim(),
                  if (isEdit) 'isActive': isActive,
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updateSessionType('${existing['id']}', payload);
                  } else {
                    await repo.createSessionType(payload);
                  }
                  ref.invalidate(adminEndpointListProvider(_sessionsKey));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(
                    isEdit ? 'Session type updated!' : 'Session type created!',
                  );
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

  // ── 4. Point Rule Editor ──────────────────────────────────────────────────

  void _openPointRuleEditor(Map<String, dynamic> rule) {
    final ptsCtrl = TextEditingController(text: '${rule['points'] ?? 10}');
    final descCtrl = TextEditingController(
      text: (rule['description'] ?? '').toString(),
    );
    bool isActive = rule['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Edit Point Rule',
      subtitle: '${rule['eventType'] ?? rule['action'] ?? 'Rule'}',
      icon: Icons.stars_rounded,
      accentColor: const Color(0xFFD4AF37),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: ptsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'XP Points Awarded'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Rule Active'),
              value: isActive,
              onChanged: (v) => setModalState(() => isActive = v),
            ),
            const SizedBox(height: 12),
            EngrewButton(
              label: 'Save Rule',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .updatePointRule('${rule['id']}', {
                        'points': int.tryParse(ptsCtrl.text.trim()) ?? 0,
                        'isActive': isActive,
                        'description': descCtrl.text.trim(),
                      });
                  ref.invalidate(adminEndpointListProvider(_rulesKey));
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Point rule updated!');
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

  // ── 5. Roles & Permissions Matrix CRUD ────────────────────────────────────

  void _openCreateRoleSheet() {
    final matrix = ref.read(adminRolesMatrixProvider).value;
    final rawPerms = matrix?['permissions'];
    final allPerms = (rawPerms is List ? rawPerms : const [])
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);

    final nameCtrl = TextEditingController();
    final enCtrl = TextEditingController();
    final heCtrl = TextEditingController();
    final selectedPermIds = <String>{};
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Create Custom Role',
      subtitle: 'Define RBAC role & permission set',
      icon: Icons.admin_panel_settings_rounded,
      accentColor: const Color(0xFFA855F7),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Role Key (e.g. CONTENT_EDITOR)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: enCtrl,
              decoration: const InputDecoration(labelText: 'Label (EN)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: heCtrl,
              decoration: const InputDecoration(labelText: 'Label (HE)'),
            ),
            const SizedBox(height: 12),
            Text(
              'Permissions (${selectedPermIds.length} selected)',
              style: Theme.of(ctx).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            for (final p in allPerms)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${p['code'] ?? ''}'),
                subtitle: p['group'] != null ? Text('${p['group']}') : null,
                value: selectedPermIds.contains('${p['id']}'),
                onChanged: (v) {
                  setModalState(() {
                    if (v == true) {
                      selectedPermIds.add('${p['id']}');
                    } else {
                      selectedPermIds.remove('${p['id']}');
                    }
                  });
                },
              ),
            const SizedBox(height: 12),
            EngrewButton(
              label: 'Create Role',
              icon: Icons.add_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    enCtrl.text.trim().isEmpty) {
                  return;
                }
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .createRole(
                        name: nameCtrl.text,
                        labelEn: enCtrl.text,
                        labelHe: heCtrl.text.trim().isEmpty
                            ? enCtrl.text
                            : heCtrl.text,
                        permissionIds: selectedPermIds.toList(),
                      );
                  ref.invalidate(adminRolesMatrixProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Custom role created!');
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

  void _openEditRolePermissionsSheet(
    Map<String, dynamic> role,
    List<Map<String, dynamic>> allPerms,
  ) {
    final existingIds = <String>{};
    if (role['permissions'] is List) {
      for (final rp in role['permissions'] as List) {
        if (rp is Map && rp['granted'] != false) {
          final pid =
              rp['permissionId']?.toString() ??
              (rp['permission'] is Map
                  ? (rp['permission'] as Map)['id']?.toString()
                  : null);
          if (pid != null) existingIds.add(pid);
        }
      }
    }
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: '${role['labelEn'] ?? role['name']}',
      subtitle: 'Toggle RBAC permissions for ${role['name']}',
      icon: Icons.security_rounded,
      accentColor: const Color(0xFFA855F7),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final p in allPerms)
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('${p['code'] ?? ''}'),
                subtitle: p['group'] != null ? Text('${p['group']}') : null,
                value: existingIds.contains('${p['id']}'),
                onChanged: (v) {
                  setModalState(() {
                    if (v == true) {
                      existingIds.add('${p['id']}');
                    } else {
                      existingIds.remove('${p['id']}');
                    }
                  });
                },
              ),
            const SizedBox(height: 12),
            EngrewButton(
              label: 'Save Permissions (${existingIds.length})',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .updateRolePermissions(
                        '${role['id']}',
                        existingIds.toList(),
                      );
                  ref.invalidate(adminRolesMatrixProvider);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Permissions saved!');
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = ref.watch(adminCommandRepositoryProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Enterprise Config'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.sm),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _handleAdd,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Levels'),
            Tab(text: 'Languages'),
            Tab(text: 'Sessions'),
            Tab(text: 'Point Rules'),
            Tab(text: 'Roles'),
          ],
        ),
      ),
      body: SizedBox.expand(
        child: EngrewAmbientBackdrop(
          child: SafeArea(
            bottom: false,
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                // 1. Levels
                _ConfigCrudTab(
                  providerKey: _levelsKey,
                  titleOf: (m) => '${m['code']} · ${m['labelEn'] ?? ''}',
                  subtitleOf: (m) =>
                      '${m['labelHe'] ?? ''} · Order ${m['sortOrder'] ?? 0}',
                  onEdit: (m) => _openLevelEditor(existing: m),
                  onDelete: (m) async {
                    final ok = await showEngrewGlassConfirmDialog(
                      context: context,
                      title: 'Delete Level?',
                      message: 'Remove level "${m['code']}"?',
                      confirmLabel: 'Delete',
                      cancelLabel: 'Cancel',
                      icon: Icons.delete_rounded,
                      isDestructive: true,
                    );
                    if (ok != true) return;
                    try {
                      await repo.deleteLevel('${m['id']}');
                      ref.invalidate(adminEndpointListProvider(_levelsKey));
                    } on AppFailure catch (e) {
                      _showSnack(e.message);
                    }
                  },
                ),

                // 2. Languages
                _ConfigCrudTab(
                  providerKey: _langsKey,
                  titleOf: (m) =>
                      '${m['flagEmoji'] ?? '🌐'} ${m['labelEn'] ?? m['code']}',
                  subtitleOf: (m) =>
                      '${m['labelNative'] ?? ''} · Code: ${m['code']}',
                  isActiveOf: (m) => m['isActive'] != false,
                  onToggle: (m) async {
                    try {
                      await repo.toggleLanguage(
                        '${m['id']}',
                        m['isActive'] == false,
                      );
                      ref.invalidate(adminEndpointListProvider(_langsKey));
                    } on AppFailure catch (e) {
                      _showSnack(e.message);
                    }
                  },
                  onEdit: (m) => _openLanguageEditor(existing: m),
                  onDelete: (m) async {
                    final ok = await showEngrewGlassConfirmDialog(
                      context: context,
                      title: 'Delete Language?',
                      message: 'Remove "${m['labelEn']}"?',
                      confirmLabel: 'Delete',
                      cancelLabel: 'Cancel',
                      icon: Icons.delete_rounded,
                      isDestructive: true,
                    );
                    if (ok != true) return;
                    try {
                      await repo.deleteLanguage('${m['id']}');
                      ref.invalidate(adminEndpointListProvider(_langsKey));
                    } on AppFailure catch (e) {
                      _showSnack(e.message);
                    }
                  },
                ),

                // 3. Session Types
                _ConfigCrudTab(
                  providerKey: _sessionsKey,
                  titleOf: (m) => '${m['labelEn'] ?? m['name']}',
                  subtitleOf: (m) =>
                      '${m['durationMinutes'] ?? 25} min · ${m['labelHe'] ?? ''}',
                  isActiveOf: (m) => m['isActive'] != false,
                  onEdit: (m) => _openSessionTypeEditor(existing: m),
                  onDelete: (m) async {
                    final ok = await showEngrewGlassConfirmDialog(
                      context: context,
                      title: 'Delete Session Type?',
                      message: 'Remove "${m['labelEn'] ?? m['name']}"?',
                      confirmLabel: 'Delete',
                      cancelLabel: 'Cancel',
                      icon: Icons.delete_rounded,
                      isDestructive: true,
                    );
                    if (ok != true) return;
                    try {
                      await repo.deleteSessionType('${m['id']}');
                      ref.invalidate(adminEndpointListProvider(_sessionsKey));
                    } on AppFailure catch (e) {
                      _showSnack(e.message);
                    }
                  },
                ),

                // 4. Point Rules
                _ConfigCrudTab(
                  providerKey: _rulesKey,
                  titleOf: (m) => '${m['eventType'] ?? m['action'] ?? 'Rule'}'
                      .replaceAll('_', ' '),
                  subtitleOf: (m) =>
                      '+${m['points'] ?? 0} XP${m['description'] != null ? ' · ${m['description']}' : ''}',
                  isActiveOf: (m) => m['isActive'] != false,
                  onEdit: _openPointRuleEditor,
                ),

                // 5. Roles Matrix
                Consumer(
                  builder: (_, ref, _) {
                    final matrixAsync = ref.watch(adminRolesMatrixProvider);
                    return RefreshIndicator(
                      onRefresh: () async =>
                          ref.invalidate(adminRolesMatrixProvider),
                      child: matrixAsync.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (e, _) => Center(child: Text(e.toString())),
                        data: (data) {
                          final roles =
                              (data['roles'] is List
                                      ? data['roles'] as List
                                      : const [])
                                  .whereType<Map<String, dynamic>>()
                                  .toList(growable: false);
                          final perms =
                              (data['permissions'] is List
                                      ? data['permissions'] as List
                                      : const [])
                                  .whereType<Map<String, dynamic>>()
                                  .toList(growable: false);
                          if (roles.isEmpty) {
                            return const Center(
                              child: Text('No roles configured.'),
                            );
                          }
                          return ListView.separated(
                            padding: const EdgeInsets.fromLTRB(
                              EngrewSpacing.lg,
                              EngrewSpacing.md,
                              EngrewSpacing.lg,
                              132,
                            ),
                            itemCount: roles.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: EngrewSpacing.sm),
                            itemBuilder: (_, i) {
                              final r = roles[i];
                              final isSystem = r['isSystem'] == true;
                              final grantedCount = r['permissions'] is List
                                  ? (r['permissions'] as List).length
                                  : 0;
                              return LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 20,
                                padding: EdgeInsets.zero,
                                child: ListTile(
                                  onTap: () =>
                                      _openEditRolePermissionsSheet(r, perms),
                                  title: Text(
                                    '${r['labelEn'] ?? r['name']}',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${r['name']} · $grantedCount/${perms.length} permissions${isSystem ? ' · System' : ''}',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: EngrewColors.mutedText(
                                        theme.brightness,
                                      ),
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.tune_rounded, size: 18),
                                      if (!isSystem)
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                            color: Color(0xFFEF4444),
                                            size: 19,
                                          ),
                                          onPressed: () async {
                                            final ok =
                                                await showEngrewGlassConfirmDialog(
                                                  context: context,
                                                  title: 'Delete Role?',
                                                  message:
                                                      'Remove custom role "${r['name']}"?',
                                                  confirmLabel: 'Delete',
                                                  cancelLabel: 'Cancel',
                                                  icon: Icons.delete_rounded,
                                                  isDestructive: true,
                                                );
                                            if (ok != true) return;
                                            try {
                                              await repo.deleteRole(
                                                '${r['id']}',
                                              );
                                              ref.invalidate(
                                                adminRolesMatrixProvider,
                                              );
                                            } on AppFailure catch (e) {
                                              _showSnack(e.message);
                                            }
                                          },
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ConfigCrudTab extends ConsumerWidget {
  const _ConfigCrudTab({
    required this.providerKey,
    required this.titleOf,
    required this.subtitleOf,
    this.isActiveOf,
    this.onToggle,
    this.onEdit,
    this.onDelete,
  });

  final ({String endpoint, String? wrapKey}) providerKey;
  final String Function(Map<String, dynamic>) titleOf;
  final String Function(Map<String, dynamic>) subtitleOf;
  final bool Function(Map<String, dynamic>)? isActiveOf;
  final Future<void> Function(Map<String, dynamic>)? onToggle;
  final void Function(Map<String, dynamic>)? onEdit;
  final Future<void> Function(Map<String, dynamic>)? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final async = ref.watch(adminEndpointListProvider(providerKey));

    return RefreshIndicator(
      onRefresh: () async =>
          ref.invalidate(adminEndpointListProvider(providerKey)),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('No entries configured.'));
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              132,
            ),
            itemCount: items.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: EngrewSpacing.sm),
            itemBuilder: (_, i) {
              final m = items[i];
              final active = isActiveOf?.call(m) ?? true;
              return LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 18,
                padding: EdgeInsets.zero,
                child: ListTile(
                  onTap: onEdit != null ? () => onEdit!(m) : null,
                  title: Text(
                    titleOf(m),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: active
                          ? null
                          : EngrewColors.mutedText(theme.brightness),
                    ),
                  ),
                  subtitle: Text(
                    subtitleOf(m),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: EngrewColors.mutedText(theme.brightness),
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onToggle != null)
                        IconButton(
                          icon: Icon(
                            active
                                ? Icons.toggle_on_rounded
                                : Icons.toggle_off_outlined,
                            color: active
                                ? EngrewColors.liveLight
                                : Colors.grey,
                            size: 26,
                          ),
                          onPressed: () => onToggle!(m),
                        ),
                      if (onEdit != null)
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          onPressed: () => onEdit!(m),
                        ),
                      if (onDelete != null)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFEF4444),
                            size: 19,
                          ),
                          onPressed: () => onDelete!(m),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
