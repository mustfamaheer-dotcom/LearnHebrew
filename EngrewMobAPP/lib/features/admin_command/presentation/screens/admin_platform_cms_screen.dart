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

/// Full-parity **Liquid Glass** Platform Settings, Legal Pages CMS & Teacher
/// Videos Manager mirroring `PlatformSettingsNavModal.tsx`, `LegalPagesEditor.tsx`,
/// and `TeacherVideosTab.tsx`.
class AdminPlatformCmsScreen extends ConsumerStatefulWidget {
  const AdminPlatformCmsScreen({super.key});

  @override
  ConsumerState<AdminPlatformCmsScreen> createState() =>
      _AdminPlatformCmsScreenState();
}

class _AdminPlatformCmsScreenState
    extends ConsumerState<AdminPlatformCmsScreen> {
  bool _loading = true;
  bool _savingGeneral = false;
  bool _savingLegal = false;

  String _currency = 'ILS';
  final _p25Ctrl = TextEditingController(text: '25');
  final _p40Ctrl = TextEditingController(text: '40');
  final _p55Ctrl = TextEditingController(text: '55');
  final _reminderMinCtrl = TextEditingController(text: '30');
  bool _enableSoundChime = true;

  // Landing Page CMS
  Map<String, dynamic> _landingConfig = const {};
  final _heroTitleEnCtrl = TextEditingController();
  final _heroSubEnCtrl = TextEditingController();
  final _announceEnCtrl = TextEditingController();

  // Legal Pages CMS
  Map<String, dynamic> _legalConfig = <String, dynamic>{};
  String _selectedPolicy = 'terms';
  String _selectedLang = 'en';
  final _legalTitleCtrl = TextEditingController();
  final _legalBodyCtrl = TextEditingController();

  // Teacher Videos
  List<Map<String, dynamic>> _videos = const [];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  @override
  void dispose() {
    _p25Ctrl.dispose();
    _p40Ctrl.dispose();
    _p55Ctrl.dispose();
    _reminderMinCtrl.dispose();
    _heroTitleEnCtrl.dispose();
    _heroSubEnCtrl.dispose();
    _announceEnCtrl.dispose();
    _legalTitleCtrl.dispose();
    _legalBodyCtrl.dispose();
    super.dispose();
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final repo = ref.read(adminCommandRepositoryProvider);
    try {
      final results = await Future.wait([
        repo.fetchSetting(ApiEndpoints.settingsCurrency),
        repo.fetchSetting(ApiEndpoints.settingsSessionPricing),
        repo.fetchSetting(ApiEndpoints.settingsNotificationConfig),
        repo.fetchSetting(ApiEndpoints.settingsLandingPage),
        repo.fetchSetting(ApiEndpoints.settingsLegalPages),
        repo.fetchSetting(ApiEndpoints.settingsTeacherVideos),
      ]);

      final curr = results[0];
      final pricing = results[1]['pricing'] is Map<String, dynamic>
          ? results[1]['pricing'] as Map<String, dynamic>
          : results[1];
      final notif = results[2]['config'] is Map<String, dynamic>
          ? results[2]['config'] as Map<String, dynamic>
          : results[2];
      final landing = results[3]['config'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(
              results[3]['config'] as Map<String, dynamic>,
            )
          : <String, dynamic>{};
      final legal = results[4]['config'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(
              results[4]['config'] as Map<String, dynamic>,
            )
          : <String, dynamic>{};
      final rawVideos = results[5]['videos'] is List
          ? (results[5]['videos'] as List)
                .whereType<Map<String, dynamic>>()
                .toList(growable: false)
          : const <Map<String, dynamic>>[];

      if (!mounted) return;
      setState(() {
        _currency = (curr['currency'] ?? 'ILS').toString() == 'USD'
            ? 'USD'
            : 'ILS';
        _p25Ctrl.text = '${pricing['25'] ?? 25}';
        _p40Ctrl.text = '${pricing['40'] ?? 40}';
        _p55Ctrl.text = '${pricing['55'] ?? 55}';
        _reminderMinCtrl.text = '${notif['lessonReminderMinutes'] ?? 30}';
        _enableSoundChime = notif['enableSoundChime'] != false;
        _landingConfig = landing;
        _heroTitleEnCtrl.text = (landing['heroTitleEn'] ?? '').toString();
        _heroSubEnCtrl.text = (landing['heroSubtitleEn'] ?? '').toString();
        _announceEnCtrl.text = (landing['announcementEn'] ?? '').toString();
        _legalConfig = legal;
        _videos = rawVideos;
        _loading = false;
      });
      _syncLegalFields();
    } on AppFailure catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _showSnack(e.message);
      }
    }
  }

  void _syncLegalFields() {
    final policyMap = _legalConfig[_selectedPolicy] is Map
        ? Map<String, dynamic>.from(_legalConfig[_selectedPolicy] as Map)
        : <String, dynamic>{};
    final langMap = policyMap[_selectedLang] is Map
        ? Map<String, dynamic>.from(policyMap[_selectedLang] as Map)
        : <String, dynamic>{};
    _legalTitleCtrl.text = (langMap['title'] ?? '').toString();
    _legalBodyCtrl.text = (langMap['intro'] ?? langMap['body'] ?? '')
        .toString();
  }

  Future<void> _savePlatformGeneral() async {
    setState(() => _savingGeneral = true);
    final repo = ref.read(adminCommandRepositoryProvider);
    try {
      await Future.wait([
        repo.updateSetting(ApiEndpoints.settingsCurrency, {
          'currency': _currency,
        }),
        repo.updateSetting(ApiEndpoints.settingsSessionPricing, {
          'pricing': {
            '25': double.tryParse(_p25Ctrl.text.trim()) ?? 25,
            '40': double.tryParse(_p40Ctrl.text.trim()) ?? 40,
            '55': double.tryParse(_p55Ctrl.text.trim()) ?? 55,
            'currency': _currency,
          },
        }),
        repo.updateSetting(ApiEndpoints.settingsNotificationConfig, {
          'config': {
            'lessonReminderMinutes':
                int.tryParse(_reminderMinCtrl.text.trim()) ?? 30,
            'enableSoundChime': _enableSoundChime,
          },
        }),
        repo.updateSetting(ApiEndpoints.settingsLandingPage, {
          ..._landingConfig,
          'heroTitleEn': _heroTitleEnCtrl.text.trim(),
          'heroSubtitleEn': _heroSubEnCtrl.text.trim(),
          'announcementEn': _announceEnCtrl.text.trim(),
        }),
      ]);
      _showSnack('Platform settings & landing CMS saved!');
    } on AppFailure catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() => _savingGeneral = false);
    }
  }

  Future<void> _saveLegalPage() async {
    setState(() => _savingLegal = true);
    final policyMap = _legalConfig[_selectedPolicy] is Map
        ? Map<String, dynamic>.from(_legalConfig[_selectedPolicy] as Map)
        : <String, dynamic>{};
    final langMap = policyMap[_selectedLang] is Map
        ? Map<String, dynamic>.from(policyMap[_selectedLang] as Map)
        : <String, dynamic>{};
    langMap['title'] = _legalTitleCtrl.text.trim();
    langMap['intro'] = _legalBodyCtrl.text.trim();
    policyMap[_selectedLang] = langMap;
    _legalConfig[_selectedPolicy] = policyMap;

    try {
      await ref
          .read(adminCommandRepositoryProvider)
          .updateSetting(ApiEndpoints.settingsLegalPages, _legalConfig);
      _showSnack('Legal policy published!');
    } on AppFailure catch (e) {
      _showSnack(e.message);
    } finally {
      if (mounted) setState(() => _savingLegal = false);
    }
  }

  void _openAddTeacherVideoSheet() {
    final nameCtrl = TextEditingController();
    final titleCtrl = TextEditingController();
    final urlCtrl = TextEditingController();
    final specialtyCtrl = TextEditingController();
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'Add Teacher Intro Video',
      subtitle: 'Featured on landing page carousel',
      icon: Icons.video_library_rounded,
      accentColor: const Color(0xFFEC4899),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Teacher Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Video Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(labelText: 'Video URL (MP4)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: specialtyCtrl,
              decoration: const InputDecoration(labelText: 'Specialty'),
            ),
            const SizedBox(height: 14),
            EngrewButton(
              label: 'Add Video',
              icon: Icons.add_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    urlCtrl.text.trim().isEmpty) {
                  return;
                }
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .createTeacherVideo({
                        'teacherName': nameCtrl.text.trim(),
                        'title': titleCtrl.text.trim().isEmpty
                            ? 'Teacher Introduction'
                            : titleCtrl.text.trim(),
                        'videoUrl': urlCtrl.text.trim(),
                        'specialtyEn': specialtyCtrl.text.trim(),
                      });
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  await _loadAll();
                  _showSnack('Teacher video added!');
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
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Platform Settings & CMS'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'General & CMS'),
              Tab(text: 'Legal Pages'),
              Tab(text: 'Teacher Videos'),
            ],
          ),
        ),
        body: SizedBox.expand(
          child: EngrewAmbientBackdrop(
            child: SafeArea(
              bottom: false,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : TabBarView(
                      children: [
                        // Tab 1: Currency, Pricing, Reminders, Landing CMS
                        ListView(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.md,
                            EngrewSpacing.lg,
                            132,
                          ),
                          children: [
                            LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 22,
                              padding: const EdgeInsets.all(EngrewSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Default Currency & Session Pricing',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      ChoiceChip(
                                        label: const Text('ILS (₪)'),
                                        selected: _currency == 'ILS',
                                        onSelected: (_) =>
                                            setState(() => _currency = 'ILS'),
                                      ),
                                      const SizedBox(width: 8),
                                      ChoiceChip(
                                        label: const Text('USD (\$)'),
                                        selected: _currency == 'USD',
                                        onSelected: (_) =>
                                            setState(() => _currency = 'USD'),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _p25Ctrl,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: '25m Price',
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _p40Ctrl,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: '40m Price',
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: TextField(
                                          controller: _p55Ctrl,
                                          keyboardType: TextInputType.number,
                                          decoration: const InputDecoration(
                                            labelText: '55m Price',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 24),
                                  Text(
                                    'Lesson Reminders',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _reminderMinCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Minutes Before Lesson',
                                    ),
                                  ),
                                  SwitchListTile.adaptive(
                                    contentPadding: EdgeInsets.zero,
                                    title: const Text('Enable Sound Chime'),
                                    value: _enableSoundChime,
                                    onChanged: (v) =>
                                        setState(() => _enableSoundChime = v),
                                  ),
                                  const Divider(height: 24),
                                  Text(
                                    'Landing Page Hero & Announcement',
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _heroTitleEnCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Hero Title (EN)',
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _heroSubEnCtrl,
                                    maxLines: 2,
                                    decoration: const InputDecoration(
                                      labelText: 'Hero Subtitle (EN)',
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextField(
                                    controller: _announceEnCtrl,
                                    maxLines: 2,
                                    decoration: const InputDecoration(
                                      labelText: 'Announcement Banner (EN)',
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  EngrewButton(
                                    label: 'Save All Settings',
                                    icon: Icons.save_rounded,
                                    variant: EngrewButtonVariant.accent,
                                    isLoading: _savingGeneral,
                                    onPressed: _savePlatformGeneral,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Tab 2: Legal Pages CMS
                        ListView(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.md,
                            EngrewSpacing.lg,
                            132,
                          ),
                          children: [
                            LiquidGlassSurface(
                              forceGlass: true,
                              borderRadius: 22,
                              padding: const EdgeInsets.all(EngrewSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final p in const [
                                        ('terms', 'Terms'),
                                        ('privacy', 'Privacy'),
                                        ('refund', 'Refunds'),
                                        ('cookies', 'Cookies'),
                                        ('accessibility', 'Accessibility'),
                                      ])
                                        ChoiceChip(
                                          label: Text(p.$2),
                                          selected: _selectedPolicy == p.$1,
                                          onSelected: (_) {
                                            setState(
                                              () => _selectedPolicy = p.$1,
                                            );
                                            _syncLegalFields();
                                          },
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      for (final lg in const [
                                        ('en', 'EN'),
                                        ('he', 'עב'),
                                        ('ar', 'عر'),
                                      ])
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          child: ChoiceChip(
                                            label: Text(lg.$2),
                                            selected: _selectedLang == lg.$1,
                                            onSelected: (_) {
                                              setState(
                                                () => _selectedLang = lg.$1,
                                              );
                                              _syncLegalFields();
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  TextField(
                                    controller: _legalTitleCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Policy Title',
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _legalBodyCtrl,
                                    maxLines: 7,
                                    decoration: const InputDecoration(
                                      labelText: 'Policy Content / Intro',
                                      alignLabelWithHint: true,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  EngrewButton(
                                    label: 'Save & Publish Policy',
                                    icon: Icons.publish_rounded,
                                    variant: EngrewButtonVariant.accent,
                                    isLoading: _savingLegal,
                                    onPressed: _saveLegalPage,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // Tab 3: Teacher Intro Videos
                        ListView(
                          padding: const EdgeInsets.fromLTRB(
                            EngrewSpacing.lg,
                            EngrewSpacing.md,
                            EngrewSpacing.lg,
                            132,
                          ),
                          children: [
                            EngrewButton(
                              label: 'Add Teacher Intro Video',
                              icon: Icons.video_call_rounded,
                              variant: EngrewButtonVariant.accent,
                              onPressed: _openAddTeacherVideoSheet,
                            ),
                            const SizedBox(height: EngrewSpacing.md),
                            for (final v in _videos) ...[
                              LiquidGlassSurface(
                                forceGlass: true,
                                borderRadius: 20,
                                padding: const EdgeInsets.all(EngrewSpacing.md),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        color: const Color(0xFFEC4899)
                                            .withValues(alpha: 0.16),
                                      ),
                                      child: const Icon(
                                        Icons.play_circle_fill_rounded,
                                        color: Color(0xFFEC4899),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${v['teacherName'] ?? 'Teacher'}',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w800,
                                                ),
                                          ),
                                          Text(
                                            '${v['title'] ?? ''}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: EngrewColors.mutedText(
                                                    theme.brightness,
                                                  ),
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Color(0xFFEF4444),
                                      ),
                                      onPressed: () async {
                                        final ok =
                                            await showEngrewGlassConfirmDialog(
                                              context: context,
                                              title: 'Remove Video?',
                                              message:
                                                  'Delete "${v['teacherName']}" intro video?',
                                              confirmLabel: 'Delete',
                                              cancelLabel: 'Cancel',
                                              icon: Icons.delete_rounded,
                                              isDestructive: true,
                                            );
                                        if (ok != true) return;
                                        try {
                                          await ref
                                              .read(
                                                adminCommandRepositoryProvider,
                                              )
                                              .deleteTeacherVideo('${v['id']}');
                                          await _loadAll();
                                          _showSnack('Video removed.');
                                        } on AppFailure catch (e) {
                                          _showSnack(e.message);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: EngrewSpacing.sm),
                            ],
                          ],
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
