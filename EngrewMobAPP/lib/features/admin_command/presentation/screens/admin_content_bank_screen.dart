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

/// Full-parity **Liquid Glass** Content & Learning Bank CRUD Hub:
/// - **Shorts**: Create, Edit, Toggle Active, Delete
/// - **Games**: Create, Edit, Toggle Active, Delete, Reset Leaderboard Season
/// - **Homework Templates**: Create (with inline Q&A builder), Toggle Active, Delete
/// - **Store Items**: Create, Edit, Toggle Active, Delete
/// - **Level Exams**: Create, Open for Student, Delete
class AdminContentBankScreen extends ConsumerStatefulWidget {
  const AdminContentBankScreen({super.key});

  @override
  ConsumerState<AdminContentBankScreen> createState() =>
      _AdminContentBankScreenState();
}

class _AdminContentBankScreenState extends ConsumerState<AdminContentBankScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  static const _shortsKey = (
    endpoint: ApiEndpoints.shortsAdminAll,
    wrapKey: 'shorts',
  );
  static const _gamesKey = (endpoint: ApiEndpoints.games, wrapKey: 'games');
  static const _hwKey = (
    endpoint: ApiEndpoints.homeworkTemplates,
    wrapKey: 'templates',
  );
  static const _storeKey = (endpoint: ApiEndpoints.storeItems, wrapKey: null);
  static const _examsKey = (
    endpoint: ApiEndpoints.levelExams,
    wrapKey: 'exams',
  );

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

  void _invalidateTab(int idx) {
    switch (idx) {
      case 0:
        ref.invalidate(adminEndpointListProvider(_shortsKey));
      case 1:
        ref.invalidate(adminEndpointListProvider(_gamesKey));
      case 2:
        ref.invalidate(adminEndpointListProvider(_hwKey));
      case 3:
        ref.invalidate(adminEndpointListProvider(_storeKey));
      case 4:
        ref.invalidate(adminEndpointListProvider(_examsKey));
    }
  }

  void _handleCreateForCurrentTab() {
    switch (_tabCtrl.index) {
      case 0:
        _openShortEditor();
      case 1:
        _openGameEditor();
      case 2:
        _openHomeworkEditor();
      case 3:
        _openStoreItemEditor();
      case 4:
        _openExamEditor();
    }
  }

  // ── 1. Shorts CRUD ────────────────────────────────────────────────────────

  void _openShortEditor({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(
      text: (existing?['title'] ?? '').toString(),
    );
    final videoCtrl = TextEditingController(
      text: (existing?['videoUrl'] ?? '').toString(),
    );
    final thumbCtrl = TextEditingController(
      text: (existing?['thumbnailUrl'] ?? '').toString(),
    );
    final descCtrl = TextEditingController(
      text: (existing?['description'] ?? '').toString(),
    );
    String levelCode = (existing?['levelCode'] ?? 'A1').toString();
    String track = (existing?['languageTrack'] ?? 'ALL').toString();
    bool isActive = existing?['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit Practice Short' : 'New Practice Short',
      subtitle: 'Short-form Hebrew learning reel',
      icon: Icons.play_circle_fill_rounded,
      accentColor: const Color(0xFFEC4899),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: videoCtrl,
              decoration: const InputDecoration(
                labelText: 'Video URL (MP4 / YouTube)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: thumbCtrl,
              decoration: const InputDecoration(
                labelText: 'Thumbnail URL (optional)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final l in const ['A1', 'A2', 'B1', 'B2', 'C1'])
                  ChoiceChip(
                    label: Text(l),
                    selected: levelCode == l,
                    onSelected: (_) => setModalState(() => levelCode = l),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final t in const ['ALL', 'HEBREW', 'ENGLISH', 'ARABIC'])
                  ChoiceChip(
                    label: Text(t),
                    selected: track == t,
                    onSelected: (_) => setModalState(() => track = t),
                  ),
              ],
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Published (Active)'),
              value: isActive,
              onChanged: (v) => setModalState(() => isActive = v),
            ),
            const SizedBox(height: 12),
            EngrewButton(
              label: isEdit ? 'Save Short' : 'Create Short',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    videoCtrl.text.trim().isEmpty) {
                  return;
                }
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  'title': titleCtrl.text.trim(),
                  'videoUrl': videoCtrl.text.trim(),
                  if (thumbCtrl.text.trim().isNotEmpty)
                    'thumbnailUrl': thumbCtrl.text.trim(),
                  if (descCtrl.text.trim().isNotEmpty)
                    'description': descCtrl.text.trim(),
                  'levelCode': levelCode,
                  'languageTrack': track,
                  'isActive': isActive,
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updateShort('${existing['id']}', payload);
                  } else {
                    await repo.createShort(payload);
                  }
                  _invalidateTab(0);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(isEdit ? 'Short updated!' : 'Short created!');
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

  // ── 2. Games CRUD ─────────────────────────────────────────────────────────

  void _openGameEditor({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(
      text: (existing?['title'] ?? '').toString(),
    );
    final titleHeCtrl = TextEditingController(
      text: (existing?['titleHe'] ?? '').toString(),
    );
    final descCtrl = TextEditingController(
      text: (existing?['description'] ?? '').toString(),
    );
    final pointsCtrl = TextEditingController(
      text: '${existing?['pointsReward'] ?? 20}',
    );
    String gameType = (existing?['gameType'] ?? 'FLASHCARD').toString();
    String level = (existing?['level'] ?? 'BEGINNER').toString();
    String targetLang = (existing?['targetLanguage'] ?? 'he').toString();
    bool isActive = existing?['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit Practice Game' : 'New Practice Game',
      subtitle: 'Interactive vocabulary, flashcards & quizzes',
      icon: Icons.sports_esports_rounded,
      accentColor: EngrewColors.teal400,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Title (EN)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: titleHeCtrl,
              decoration: const InputDecoration(labelText: 'Title (HE)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: pointsCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Points Reward'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in const [
                  'FLASHCARD',
                  'QUIZ',
                  'MATCHING',
                  'FILL_BLANK',
                  'WORD_SCRAMBLE',
                  'SENTENCE_BUILDER',
                ])
                  ChoiceChip(
                    label: Text(t.replaceAll('_', ' ')),
                    selected: gameType == t,
                    onSelected: (_) => setModalState(() => gameType = t),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final l in const [
                  'BEGINNER',
                  'ELEMENTARY',
                  'INTERMEDIATE',
                  'UPPER_INTERMEDIATE',
                  'ADVANCED',
                  'FLUENT',
                ])
                  ChoiceChip(
                    label: Text(l.replaceAll('_', ' ')),
                    selected: level == l,
                    onSelected: (_) => setModalState(() => level = l),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final lg in const ['he', 'en', 'ar'])
                  ChoiceChip(
                    label: Text(lg.toUpperCase()),
                    selected: targetLang == lg,
                    onSelected: (_) => setModalState(() => targetLang = lg),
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
              label: isEdit ? 'Save Game' : 'Create Game',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  'title': titleCtrl.text.trim(),
                  'titleHe': titleHeCtrl.text.trim().isEmpty
                      ? titleCtrl.text.trim()
                      : titleHeCtrl.text.trim(),
                  if (descCtrl.text.trim().isNotEmpty)
                    'description': descCtrl.text.trim(),
                  'gameType': gameType,
                  'level': level,
                  'targetLanguage': targetLang,
                  'pointsReward': int.tryParse(pointsCtrl.text.trim()) ?? 20,
                  if (!isEdit)
                    'configJson': {
                      'items': [
                        {'front': 'שלום', 'back': 'Hello / Peace'},
                      ],
                    },
                  if (isEdit) 'isActive': isActive,
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updateGame('${existing['id']}', payload);
                  } else {
                    await repo.createGame(payload);
                  }
                  _invalidateTab(1);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(isEdit ? 'Game updated!' : 'Game created!');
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

  // ── 3. Homework Template CRUD ─────────────────────────────────────────────

  void _openHomeworkEditor() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final promptCtrl = TextEditingController();
    final answerCtrl = TextEditingController();
    final passingCtrl = TextEditingController(text: '70');
    String levelCode = 'A1';
    String qType = 'SHORT_ANSWER';
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'New Homework Template',
      subtitle: 'Reusable interactive assignment for teachers',
      icon: Icons.assignment_rounded,
      accentColor: EngrewColors.olive500,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Template Title'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final l in const ['A1', 'A2', 'B1', 'B2', 'C1'])
                  ChoiceChip(
                    label: Text(l),
                    selected: levelCode == l,
                    onSelected: (_) => setModalState(() => levelCode = l),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passingCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Passing Score %'),
            ),
            const Divider(height: 22),
            Text(
              'Starter Question',
              style: Theme.of(ctx).textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                for (final t in const [
                  'SHORT_ANSWER',
                  'TRUE_FALSE',
                  'MULTIPLE_CHOICE',
                ])
                  ChoiceChip(
                    label: Text(t.replaceAll('_', ' ')),
                    selected: qType == t,
                    onSelected: (_) => setModalState(() => qType = t),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: promptCtrl,
              decoration: const InputDecoration(labelText: 'Question Prompt'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: answerCtrl,
              decoration: InputDecoration(
                labelText: qType == 'TRUE_FALSE'
                    ? 'Correct Answer (true / false)'
                    : 'Correct Answer',
              ),
            ),
            const SizedBox(height: 14),
            EngrewButton(
              label: 'Create Template',
              icon: Icons.add_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty ||
                    promptCtrl.text.trim().isEmpty ||
                    answerCtrl.text.trim().isEmpty) {
                  _showSnack('Title, question prompt & answer are required.');
                  return;
                }
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .createHomeworkTemplate({
                        'title': titleCtrl.text.trim(),
                        if (descCtrl.text.trim().isNotEmpty)
                          'description': descCtrl.text.trim(),
                        'levelCode': levelCode,
                        'targetTrack': 'ALL',
                        'passingPercentage':
                            int.tryParse(passingCtrl.text.trim()) ?? 70,
                        'isActive': true,
                        'questions': [
                          {
                            'id': 'q-1',
                            'order': 1,
                            'type': qType,
                            'prompt': promptCtrl.text.trim(),
                            if (qType == 'MULTIPLE_CHOICE')
                              'options': [
                                answerCtrl.text.trim(),
                                'Option B',
                                'Option C',
                              ],
                            'correctAnswer': answerCtrl.text.trim(),
                            'points': 1,
                          },
                        ],
                      });
                  _invalidateTab(2);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Homework template created!');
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

  // ── 4. Store Item CRUD ────────────────────────────────────────────────────

  void _openStoreItemEditor({Map<String, dynamic>? existing}) {
    final isEdit = existing != null;
    final nameEnCtrl = TextEditingController(
      text: (existing?['nameEn'] ?? '').toString(),
    );
    final nameHeCtrl = TextEditingController(
      text: (existing?['nameHe'] ?? '').toString(),
    );
    final nameArCtrl = TextEditingController(
      text: (existing?['nameAr'] ?? '').toString(),
    );
    final costCtrl = TextEditingController(
      text: '${existing?['coinCost'] ?? 100}',
    );
    String type = (existing?['type'] ?? 'AVATAR_FRAME').toString();
    String rarity = (existing?['rarity'] ?? 'COMMON').toString();
    bool isActive = existing?['isActive'] != false;
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: isEdit ? 'Edit Store Item' : 'New Store Item',
      subtitle: 'Avatar frame or nickname style reward',
      icon: Icons.storefront_rounded,
      accentColor: const Color(0xFFD4AF37),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: nameEnCtrl,
              decoration: const InputDecoration(labelText: 'Name (EN)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameHeCtrl,
              decoration: const InputDecoration(labelText: 'Name (HE)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: nameArCtrl,
              decoration: const InputDecoration(labelText: 'Name (AR)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: costCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Coin Cost'),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: [
                for (final t in const ['AVATAR_FRAME', 'NICKNAME'])
                  ChoiceChip(
                    label: Text(t.replaceAll('_', ' ')),
                    selected: type == t,
                    onSelected: (_) => setModalState(() => type = t),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final r in const ['COMMON', 'RARE', 'EPIC', 'LEGENDARY'])
                  ChoiceChip(
                    label: Text(r),
                    selected: rarity == r,
                    onSelected: (_) => setModalState(() => rarity = r),
                  ),
              ],
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active in Store'),
              value: isActive,
              onChanged: (v) => setModalState(() => isActive = v),
            ),
            const SizedBox(height: 12),
            EngrewButton(
              label: isEdit ? 'Save Item' : 'Create Store Item',
              icon: Icons.save_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (nameEnCtrl.text.trim().isEmpty) return;
                setModalState(() => saving = true);
                final payload = <String, dynamic>{
                  'type': type,
                  'rarity': rarity,
                  'coinCost': int.tryParse(costCtrl.text.trim()) ?? 100,
                  'nameEn': nameEnCtrl.text.trim(),
                  'nameHe': nameHeCtrl.text.trim().isEmpty
                      ? nameEnCtrl.text.trim()
                      : nameHeCtrl.text.trim(),
                  'nameAr': nameArCtrl.text.trim().isEmpty
                      ? nameEnCtrl.text.trim()
                      : nameArCtrl.text.trim(),
                  'isActive': isActive,
                };
                try {
                  final repo = ref.read(adminCommandRepositoryProvider);
                  if (isEdit) {
                    await repo.updateStoreItem('${existing['id']}', payload);
                  } else {
                    await repo.createStoreItem(payload);
                  }
                  _invalidateTab(3);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack(isEdit ? 'Store item updated!' : 'Item created!');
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

  // ── 5. Level Exam CRUD ────────────────────────────────────────────────────

  Future<void> _openExamEditor() async {
    List<Map<String, dynamic>> levels = const [];
    try {
      levels = await ref
          .read(adminCommandRepositoryProvider)
          .fetchListEndpoint(ApiEndpoints.levels);
    } on AppFailure catch (e) {
      _showSnack(e.message);
      return;
    }
    if (!mounted) return;
    if (levels.isEmpty) {
      _showSnack('Create a CEFR level first before adding an exam.');
      return;
    }

    String levelId = '${levels.first['id']}';
    final titleCtrl = TextEditingController();
    final titleHeCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: '70');
    final qPromptCtrl = TextEditingController();
    final qAnswerCtrl = TextEditingController();
    bool saving = false;

    showAdminGlassSheet<void>(
      context: context,
      title: 'New Level Advancement Exam',
      subtitle: 'CEFR mastery assessment',
      icon: Icons.school_rounded,
      accentColor: const Color(0xFFA855F7),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 6,
              children: [
                for (final l in levels)
                  ChoiceChip(
                    label: Text('${l['code'] ?? l['labelEn']}'),
                    selected: levelId == '${l['id']}',
                    onSelected: (_) =>
                        setModalState(() => levelId = '${l['id']}'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Exam Title (EN)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: titleHeCtrl,
              decoration: const InputDecoration(labelText: 'Exam Title (HE)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: passCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Passing Score %'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: qPromptCtrl,
              decoration: const InputDecoration(labelText: 'Sample Question'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: qAnswerCtrl,
              decoration: const InputDecoration(labelText: 'Correct Answer'),
            ),
            const SizedBox(height: 14),
            EngrewButton(
              label: 'Create Level Exam',
              icon: Icons.add_rounded,
              variant: EngrewButtonVariant.accent,
              isLoading: saving,
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty) return;
                setModalState(() => saving = true);
                try {
                  await ref
                      .read(adminCommandRepositoryProvider)
                      .createLevelExam({
                        'levelId': levelId,
                        'title': titleCtrl.text.trim(),
                        'titleHe': titleHeCtrl.text.trim().isEmpty
                            ? titleCtrl.text.trim()
                            : titleHeCtrl.text.trim(),
                        'passingScore':
                            int.tryParse(passCtrl.text.trim()) ?? 70,
                        'questions': [
                          {
                            'id': 'ex-q1',
                            'prompt': qPromptCtrl.text.trim().isEmpty
                                ? 'Translate "Shalom"'
                                : qPromptCtrl.text.trim(),
                            'options': [
                              qAnswerCtrl.text.trim().isEmpty
                                  ? 'Hello'
                                  : qAnswerCtrl.text.trim(),
                              'Goodbye',
                              'Thanks',
                            ],
                            'correctAnswer': qAnswerCtrl.text.trim().isEmpty
                                ? 'Hello'
                                : qAnswerCtrl.text.trim(),
                          },
                        ],
                      });
                  _invalidateTab(4);
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  _showSnack('Level exam created!');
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

  Future<void> _confirmDelete({
    required String title,
    required String name,
    required Future<void> Function() onConfirm,
  }) async {
    final ok = await showEngrewGlassConfirmDialog(
      context: context,
      title: title,
      message: 'Permanently delete "$name"?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      icon: Icons.delete_forever_rounded,
      isDestructive: true,
    );
    if (ok != true) return;
    try {
      await onConfirm();
      _showSnack('Deleted "$name".');
    } on AppFailure catch (e) {
      _showSnack(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(adminCommandRepositoryProvider);
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Content & Learning Bank'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: EngrewSpacing.sm),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: EngrewColors.olive500,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: _handleCreateForCurrentTab,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabCtrl,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Shorts'),
            Tab(text: 'Games'),
            Tab(text: 'Homework'),
            Tab(text: 'Store'),
            Tab(text: 'Exams'),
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
                // 1. Shorts
                _CrudListTab(
                  providerKey: _shortsKey,
                  emptyLabel: 'No shorts uploaded yet.',
                  icon: Icons.play_circle_fill_rounded,
                  color: const Color(0xFFEC4899),
                  titleOf: (m) => '${m['title'] ?? 'Short'}',
                  subtitleOf: (m) =>
                      '${m['levelCode'] ?? 'ALL'} · ${m['languageTrack'] ?? 'ALL'} · ${m['viewCount'] ?? 0} views',
                  isActiveOf: (m) => m['isActive'] != false,
                  onEdit: (m) => _openShortEditor(existing: m),
                  onToggle: (m) async {
                    await repo.updateShort('${m['id']}', {
                      'isActive': m['isActive'] == false,
                    });
                    _invalidateTab(0);
                  },
                  onDelete: (m) => _confirmDelete(
                    title: 'Delete Short?',
                    name: '${m['title'] ?? 'Short'}',
                    onConfirm: () async {
                      await repo.deleteShort('${m['id']}');
                      _invalidateTab(0);
                    },
                  ),
                ),

                // 2. Games
                _CrudListTab(
                  providerKey: _gamesKey,
                  emptyLabel: 'No games configured yet.',
                  icon: Icons.sports_esports_rounded,
                  color: EngrewColors.teal400,
                  headerAction: OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showEngrewGlassConfirmDialog(
                        context: context,
                        title: 'Reset Leaderboard Season?',
                        message: 'Finalize the current season and award league badges to top students?',
                        confirmLabel: 'Reset Season',
                        cancelLabel: 'Cancel',
                        icon: Icons.emoji_events_rounded,
                      );
                      if (ok != true) return;
                      try {
                        await repo.resetLeaderboardSeason();
                        _showSnack('Leaderboard season finalized!');
                      } on AppFailure catch (e) {
                        _showSnack(e.message);
                      }
                    },
                    icon: const Icon(Icons.emoji_events_outlined, size: 18),
                    label: const Text('Finalize & Reset Leaderboard Season'),
                  ),
                  titleOf: (m) => '${m['title'] ?? 'Game'}',
                  subtitleOf: (m) =>
                      '${'${m['gameType'] ?? ''}'.replaceAll('_', ' ')} · ${m['level'] ?? ''} · +${m['pointsReward'] ?? 0} XP',
                  isActiveOf: (m) => m['isActive'] != false,
                  onEdit: (m) => _openGameEditor(existing: m),
                  onToggle: (m) async {
                    await repo.updateGame('${m['id']}', {
                      'isActive': m['isActive'] == false,
                    });
                    _invalidateTab(1);
                  },
                  onDelete: (m) => _confirmDelete(
                    title: 'Delete Game?',
                    name: '${m['title'] ?? 'Game'}',
                    onConfirm: () async {
                      await repo.deleteGame('${m['id']}');
                      _invalidateTab(1);
                    },
                  ),
                ),

                // 3. Homework Templates
                _CrudListTab(
                  providerKey: _hwKey,
                  emptyLabel: 'No homework templates yet.',
                  icon: Icons.assignment_rounded,
                  color: EngrewColors.olive500,
                  titleOf: (m) => '${m['title'] ?? 'Template'}',
                  subtitleOf: (m) {
                    final qs = m['questions'] is List
                        ? (m['questions'] as List).length
                        : 0;
                    return '${m['levelCode'] ?? 'A1'} · $qs Qs · Pass ${m['passingPercentage'] ?? 70}%';
                  },
                  isActiveOf: (m) => m['isActive'] != false,
                  onToggle: (m) async {
                    await repo.updateHomeworkTemplate('${m['id']}', {
                      'isActive': m['isActive'] == false,
                    });
                    _invalidateTab(2);
                  },
                  onDelete: (m) => _confirmDelete(
                    title: 'Delete Template?',
                    name: '${m['title'] ?? 'Template'}',
                    onConfirm: () async {
                      await repo.deleteHomeworkTemplate('${m['id']}');
                      _invalidateTab(2);
                    },
                  ),
                ),

                // 4. Store Items
                _CrudListTab(
                  providerKey: _storeKey,
                  emptyLabel: 'No store items yet.',
                  icon: Icons.storefront_rounded,
                  color: const Color(0xFFD4AF37),
                  titleOf: (m) => '${m['nameEn'] ?? m['name'] ?? 'Item'}',
                  subtitleOf: (m) =>
                      '${m['rarity'] ?? 'COMMON'} · ${m['coinCost'] ?? 0} Coins · ${'${m['type'] ?? ''}'.replaceAll('_', ' ')}',
                  isActiveOf: (m) => m['isActive'] != false,
                  onEdit: (m) => _openStoreItemEditor(existing: m),
                  onToggle: (m) async {
                    await repo.updateStoreItem('${m['id']}', {
                      'isActive': m['isActive'] == false,
                    });
                    _invalidateTab(3);
                  },
                  onDelete: (m) => _confirmDelete(
                    title: 'Delete Store Item?',
                    name: '${m['nameEn'] ?? 'Item'}',
                    onConfirm: () async {
                      await repo.deleteStoreItem('${m['id']}');
                      _invalidateTab(3);
                    },
                  ),
                ),

                // 5. Level Exams
                _CrudListTab(
                  providerKey: _examsKey,
                  emptyLabel: 'No level exams configured.',
                  icon: Icons.school_rounded,
                  color: const Color(0xFFA855F7),
                  titleOf: (m) => '${m['title'] ?? 'Level Exam'}',
                  subtitleOf: (m) {
                    final lvl = m['level'] is Map
                        ? (m['level'] as Map)['code']
                        : '';
                    final count = m['_count'] is Map
                        ? (m['_count'] as Map)['studentAttempts'] ?? 0
                        : 0;
                    return '$lvl · Pass ${m['passingScore'] ?? 70}% · $count attempts';
                  },
                  onDelete: (m) => _confirmDelete(
                    title: 'Delete Exam?',
                    name: '${m['title'] ?? 'Exam'}',
                    onConfirm: () async {
                      await repo.deleteLevelExam('${m['id']}');
                      _invalidateTab(4);
                    },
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

class _CrudListTab extends ConsumerWidget {
  const _CrudListTab({
    required this.providerKey,
    required this.emptyLabel,
    required this.icon,
    required this.color,
    required this.titleOf,
    required this.subtitleOf,
    this.isActiveOf,
    this.onEdit,
    this.onToggle,
    this.onDelete,
    this.headerAction,
  });

  final ({String endpoint, String? wrapKey}) providerKey;
  final String emptyLabel;
  final IconData icon;
  final Color color;
  final String Function(Map<String, dynamic>) titleOf;
  final String Function(Map<String, dynamic>) subtitleOf;
  final bool Function(Map<String, dynamic>)? isActiveOf;
  final void Function(Map<String, dynamic>)? onEdit;
  final Future<void> Function(Map<String, dynamic>)? onToggle;
  final Future<void> Function(Map<String, dynamic>)? onDelete;
  final Widget? headerAction;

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
            return ListView(
              padding: const EdgeInsets.all(EngrewSpacing.xl),
              children: [
                if (headerAction != null) ...[
                  headerAction!,
                  const SizedBox(height: EngrewSpacing.md),
                ],
                Center(child: Text(emptyLabel)),
              ],
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              EngrewSpacing.lg,
              EngrewSpacing.md,
              EngrewSpacing.lg,
              132,
            ),
            itemCount: items.length + (headerAction != null ? 1 : 0),
            separatorBuilder: (_, _) =>
                const SizedBox(height: EngrewSpacing.sm),
            itemBuilder: (_, idx) {
              if (headerAction != null && idx == 0) return headerAction!;
              final item = items[headerAction != null ? idx - 1 : idx];
              final active = isActiveOf?.call(item) ?? true;
              return LiquidGlassSurface(
                forceGlass: true,
                borderRadius: 20,
                padding: const EdgeInsets.symmetric(
                  horizontal: EngrewSpacing.md,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: color.withValues(alpha: active ? 0.16 : 0.06),
                      ),
                      child: Icon(
                        icon,
                        color: active ? color : Colors.grey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            titleOf(item),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: active
                                  ? null
                                  : EngrewColors.mutedText(theme.brightness),
                            ),
                          ),
                          Text(
                            subtitleOf(item),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: EngrewColors.mutedText(theme.brightness),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (onToggle != null)
                      IconButton(
                        tooltip: active ? 'Deactivate' : 'Activate',
                        icon: Icon(
                          active
                              ? Icons.toggle_on_rounded
                              : Icons.toggle_off_outlined,
                          color: active ? EngrewColors.liveLight : Colors.grey,
                          size: 26,
                        ),
                        onPressed: () => onToggle!(item),
                      ),
                    if (onEdit != null)
                      IconButton(
                        tooltip: 'Edit',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => onEdit!(item),
                      ),
                    if (onDelete != null)
                      IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: Color(0xFFEF4444),
                          size: 19,
                        ),
                        onPressed: () => onDelete!(item),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
