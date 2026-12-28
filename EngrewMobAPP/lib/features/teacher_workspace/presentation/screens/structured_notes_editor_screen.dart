import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../../../shared/inputs/hebrew_nikud_keyboard_bar.dart';
import '../../../../shared/widgets/engrew_button.dart';
import '../../data/teacher_workspace_repository.dart';

class _VocabEntry {
  _VocabEntry({
    String hebrew = '',
    String transliteration = '',
    String english = '',
  }) : hebrewCtrl = TextEditingController(text: hebrew),
       translitCtrl = TextEditingController(text: transliteration),
       englishCtrl = TextEditingController(text: english);

  final TextEditingController hebrewCtrl;
  final TextEditingController translitCtrl;
  final TextEditingController englishCtrl;

  void dispose() {
    hebrewCtrl.dispose();
    translitCtrl.dispose();
    englishCtrl.dispose();
  }
}

class _HighlightEntry {
  _HighlightEntry({
    String text = '',
    String translation = '',
    this.color = 'emerald',
  }) : textCtrl = TextEditingController(text: text),
       translationCtrl = TextEditingController(text: translation);

  final TextEditingController textCtrl;
  final TextEditingController translationCtrl;
  String color;

  void dispose() {
    textCtrl.dispose();
    translationCtrl.dispose();
  }
}

class _AudioClipEntry {
  _AudioClipEntry({String title = '', String audioUrl = ''})
    : titleCtrl = TextEditingController(text: title),
      urlCtrl = TextEditingController(text: audioUrl);

  final TextEditingController titleCtrl;
  final TextEditingController urlCtrl;

  void dispose() {
    titleCtrl.dispose();
    urlCtrl.dispose();
  }
}

/// Teacher Structured Notes Editor (`S37`) with docked
/// [HebrewNikudKeyboardBar], full 4-section parity with web
/// `StructuredNotesEditorModal.tsx` & `StructuredNotesViewer.tsx`.
class StructuredNotesEditorScreen extends ConsumerStatefulWidget {
  const StructuredNotesEditorScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  ConsumerState<StructuredNotesEditorScreen> createState() =>
      _StructuredNotesEditorScreenState();
}

class _StructuredNotesEditorScreenState
    extends ConsumerState<StructuredNotesEditorScreen> {
  final _summaryCtrl = TextEditingController();
  final _recordingUrlCtrl = TextEditingController();
  final List<_VocabEntry> _vocab = [];
  final List<_HighlightEntry> _highlights = [];
  final List<_AudioClipEntry> _audioClips = [];

  int _tabIndex = 0;
  bool _hydrated = false;
  bool _saving = false;
  bool _showKeyboard = true;

  @override
  void dispose() {
    _summaryCtrl.dispose();
    _recordingUrlCtrl.dispose();
    for (final v in _vocab) {
      v.dispose();
    }
    for (final h in _highlights) {
      h.dispose();
    }
    for (final a in _audioClips) {
      a.dispose();
    }
    super.dispose();
  }

  void _hydrateFromLesson(TeacherLessonItem lesson) {
    if (_hydrated) return;
    _hydrated = true;
    _recordingUrlCtrl.text = lesson.recordingUrl ?? '';
    final raw = lesson.teacherNotes?.trim() ?? '';
    if (raw.isEmpty) return;
    if (raw.startsWith('{') && raw.endsWith('}')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _summaryCtrl.text = (decoded['summary'] ?? '').toString();
          final rawVocab = decoded['vocabulary'];
          if (rawVocab is List) {
            for (final item in rawVocab.whereType<Map<String, dynamic>>()) {
              _vocab.add(
                _VocabEntry(
                  hebrew: (item['hebrew'] ?? '').toString(),
                  transliteration: (item['transliteration'] ?? '').toString(),
                  english: (item['english'] ?? '').toString(),
                ),
              );
            }
          }
          final rawPhrases =
              decoded['highlightedPhrases'] ?? decoded['highlights'];
          if (rawPhrases is List) {
            for (final item in rawPhrases.whereType<Map<String, dynamic>>()) {
              _highlights.add(
                _HighlightEntry(
                  text: (item['text'] ?? '').toString(),
                  translation: (item['translation'] ?? '').toString(),
                  color: (item['color'] ?? 'emerald').toString(),
                ),
              );
            }
          }
          final rawAudio = decoded['audioClips'];
          if (rawAudio is List) {
            for (final item in rawAudio.whereType<Map<String, dynamic>>()) {
              _audioClips.add(
                _AudioClipEntry(
                  title: (item['title'] ?? '').toString(),
                  audioUrl: (item['audioUrl'] ?? '').toString(),
                ),
              );
            }
          }
          return;
        }
      } catch (_) {
        // Fallback to plain text summary
      }
    }
    _summaryCtrl.text = raw;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final vocabList = _vocab
          .where(
            (v) =>
                v.hebrewCtrl.text.trim().isNotEmpty ||
                v.englishCtrl.text.trim().isNotEmpty,
          )
          .map(
            (v) => {
              'hebrew': v.hebrewCtrl.text.trim(),
              if (v.translitCtrl.text.trim().isNotEmpty)
                'transliteration': v.translitCtrl.text.trim(),
              'english': v.englishCtrl.text.trim(),
            },
          )
          .toList(growable: false);

      final phrasesList = _highlights
          .where((h) => h.textCtrl.text.trim().isNotEmpty)
          .map(
            (h) => {
              'text': h.textCtrl.text.trim(),
              if (h.translationCtrl.text.trim().isNotEmpty)
                'translation': h.translationCtrl.text.trim(),
              'color': h.color,
            },
          )
          .toList(growable: false);

      final audioList = _audioClips
          .where(
            (a) =>
                a.titleCtrl.text.trim().isNotEmpty &&
                a.urlCtrl.text.trim().isNotEmpty,
          )
          .map(
            (a) => {
              'title': a.titleCtrl.text.trim(),
              'audioUrl': a.urlCtrl.text.trim(),
            },
          )
          .toList(growable: false);

      final payloadJson = jsonEncode({
        'summary': _summaryCtrl.text.trim(),
        'vocabulary': vocabList,
        'highlightedPhrases': phrasesList,
        'audioClips': audioList,
      });

      final recUrl = _recordingUrlCtrl.text.trim();
      await ref
          .read(teacherWorkspaceRepositoryProvider)
          .updateLessonDetails(
            lessonId: widget.lessonId,
            teacherNotes: payloadJson,
            recordingUrl: recUrl.isNotEmpty ? recUrl : null,
          );
      ref.invalidate(teacherCalendarProvider);
      ref.invalidate(teacherLessonDetailProvider(widget.lessonId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Structured notes & recording saved.')),
        );
        context.pop();
      }
    } on AppFailure catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lessonAsync = ref.watch(teacherLessonDetailProvider(widget.lessonId));

    lessonAsync.whenData((lesson) {
      if (lesson != null && !_hydrated) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && !_hydrated) {
            setState(() => _hydrateFromLesson(lesson));
          }
        });
      }
    });

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Structured Lesson Notes'),
        backgroundColor: Colors.transparent,
        actions: [
          if (_tabIndex == 0)
            IconButton(
              tooltip: _showKeyboard
                  ? 'Hide Nikud Keyboard'
                  : 'Show Nikud Keyboard',
              icon: Icon(
                _showKeyboard
                    ? Icons.keyboard_hide_rounded
                    : Icons.keyboard_rounded,
              ),
              onPressed: () => setState(() => _showKeyboard = !_showKeyboard),
            ),
        ],
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  EngrewSpacing.lg,
                  EngrewSpacing.sm,
                  EngrewSpacing.lg,
                  EngrewSpacing.sm,
                ),
                child: LiquidGlassSurface(
                  padding: const EdgeInsets.all(6),
                  borderRadius: EngrewRadii.pill,
                  child: Row(
                    children: [
                      _TabPill(
                        label: 'Summary',
                        selected: _tabIndex == 0,
                        onTap: () => setState(() => _tabIndex = 0),
                      ),
                      _TabPill(
                        label: 'Vocab (${_vocab.length})',
                        selected: _tabIndex == 1,
                        onTap: () => setState(() => _tabIndex = 1),
                      ),
                      _TabPill(
                        label: 'Phrases (${_highlights.length})',
                        selected: _tabIndex == 2,
                        onTap: () => setState(() => _tabIndex = 2),
                      ),
                      _TabPill(
                        label: 'Audio (${_audioClips.length})',
                        selected: _tabIndex == 3,
                        onTap: () => setState(() => _tabIndex = 3),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: lessonAsync.isLoading && !_hydrated
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          EngrewSpacing.lg,
                          EngrewSpacing.sm,
                          EngrewSpacing.lg,
                          EngrewSpacing.xl,
                        ),
                        children: [
                          if (_tabIndex == 0) ...[
                            LiquidGlassSurface(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Recording Link (Optional)',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: EngrewSpacing.sm),
                                  TextField(
                                    controller: _recordingUrlCtrl,
                                    keyboardType: TextInputType.url,
                                    decoration: const InputDecoration(
                                      hintText:
                                          'https://drive.google.com/file/d/...',
                                      prefixIcon: Icon(Icons.videocam_outlined),
                                    ),
                                  ),
                                  const SizedBox(height: EngrewSpacing.lg),
                                  Text(
                                    'Lesson Summary & Hebrew / Nikud Notes',
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: EngrewSpacing.sm),
                                  TextField(
                                    controller: _summaryCtrl,
                                    maxLines: 8,
                                    decoration: const InputDecoration(
                                      hintText: 'Write key takeaways, grammar points, and Hebrew examples...',
                                      alignLabelWithHint: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (_tabIndex == 1) ...[
                            ..._vocab.asMap().entries.map((entry) {
                              final i = entry.key;
                              final v = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.sm,
                                ),
                                child: LiquidGlassSurface(
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Word #${i + 1}',
                                            style: theme.textTheme.labelLarge,
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                            ),
                                            onPressed: () => setState(() {
                                              _vocab.removeAt(i).dispose();
                                            }),
                                          ),
                                        ],
                                      ),
                                      TextField(
                                        controller: v.hebrewCtrl,
                                        textDirection: TextDirection.rtl,
                                        decoration: const InputDecoration(
                                          labelText: 'Hebrew (e.g. שָׁלוֹם)',
                                        ),
                                      ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      TextField(
                                        controller: v.translitCtrl,
                                        decoration: const InputDecoration(
                                          labelText:
                                              'Transliteration (e.g. Shalom)',
                                        ),
                                      ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      TextField(
                                        controller: v.englishCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'English Meaning',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add Vocabulary Word'),
                              onPressed: () =>
                                  setState(() => _vocab.add(_VocabEntry())),
                            ),
                          ] else if (_tabIndex == 2) ...[
                            ..._highlights.asMap().entries.map((entry) {
                              final i = entry.key;
                              final h = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.sm,
                                ),
                                child: LiquidGlassSurface(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Highlighted Phrase #${i + 1}',
                                            style: theme.textTheme.labelLarge,
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                            ),
                                            onPressed: () => setState(() {
                                              _highlights.removeAt(i).dispose();
                                            }),
                                          ),
                                        ],
                                      ),
                                      TextField(
                                        controller: h.textCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Phrase (Hebrew / Target)',
                                        ),
                                      ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      TextField(
                                        controller: h.translationCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Translation / Note',
                                        ),
                                      ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      Wrap(
                                        spacing: 8,
                                        children:
                                            const [
                                              'emerald',
                                              'cyan',
                                              'purple',
                                              'amber',
                                            ].map((c) {
                                              return ChoiceChip(
                                                label: Text(c),
                                                selected: h.color == c,
                                                onSelected: (_) =>
                                                    setState(() => h.color = c),
                                              );
                                            }).toList(),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add Highlighted Phrase'),
                              onPressed: () => setState(
                                () => _highlights.add(_HighlightEntry()),
                              ),
                            ),
                          ] else ...[
                            ..._audioClips.asMap().entries.map((entry) {
                              final i = entry.key;
                              final a = entry.value;
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: EngrewSpacing.sm,
                                ),
                                child: LiquidGlassSurface(
                                  child: Column(
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Audio Clip #${i + 1}',
                                            style: theme.textTheme.labelLarge,
                                          ),
                                          const Spacer(),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline_rounded,
                                            ),
                                            onPressed: () => setState(() {
                                              _audioClips.removeAt(i).dispose();
                                            }),
                                          ),
                                        ],
                                      ),
                                      TextField(
                                        controller: a.titleCtrl,
                                        decoration: const InputDecoration(
                                          labelText: 'Clip Title',
                                        ),
                                      ),
                                      const SizedBox(height: EngrewSpacing.sm),
                                      TextField(
                                        controller: a.urlCtrl,
                                        keyboardType: TextInputType.url,
                                        decoration: const InputDecoration(
                                          labelText: 'Audio URL (Drive / MP3)',
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.add_rounded),
                              label: const Text('Add Audio Clip'),
                              onPressed: () => setState(
                                () => _audioClips.add(_AudioClipEntry()),
                              ),
                            ),
                          ],
                          const SizedBox(height: EngrewSpacing.lg),
                          EngrewButton(
                            label: l10n.save,
                            icon: Icons.save_outlined,
                            isLoading: _saving,
                            onPressed: _save,
                          ),
                        ],
                      ),
              ),
              if (_tabIndex == 0 && _showKeyboard)
                SafeArea(
                  top: false,
                  child: HebrewNikudKeyboardBar(controller: _summaryCtrl),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? EngrewColors.teal600 : EngrewColors.teal800)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(EngrewRadii.pill),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: selected
                  ? Colors.white
                  : (isDark ? Colors.white70 : EngrewColors.slate600),
            ),
          ),
        ),
      ),
    );
  }
}
