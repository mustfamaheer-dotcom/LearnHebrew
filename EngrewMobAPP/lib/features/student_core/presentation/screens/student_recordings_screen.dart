import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/drive_url_utils.dart';
import '../../../../core/utils/israel_time.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/glass/liquid_glass_surface.dart';
import '../../data/student_extras_repository.dart';

/// Recorded Sessions Library (`GET /api/v1/recorded-sessions`) with inline
/// **Liquid Glass** video playback via `WebViewWidget`.
class StudentRecordingsScreen extends ConsumerStatefulWidget {
  const StudentRecordingsScreen({super.key});

  @override
  ConsumerState<StudentRecordingsScreen> createState() =>
      _StudentRecordingsScreenState();
}

class _StudentRecordingsScreenState
    extends ConsumerState<StudentRecordingsScreen> {
  String _selectedCategory = 'ALL';

  void _openPlayerModal(RecordedSessionItem session) {
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RecordingPlayerSheet(session: session),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final async = ref.watch(recordedSessionsProvider);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Recorded Sessions'),
      ),
      body: EngrewAmbientBackdrop(
        child: SafeArea(
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () async => ref.invalidate(recordedSessionsProvider),
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text(err.toString())),
              data: (items) {
                final categories = <String>{'ALL'};
                for (final s in items) {
                  if ((s.category ?? '').isNotEmpty) {
                    categories.add(s.category!);
                  }
                }
                final filtered = _selectedCategory == 'ALL'
                    ? items
                    : items
                          .where((s) => s.category == _selectedCategory)
                          .toList(growable: false);

                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    EngrewSpacing.lg,
                    EngrewSpacing.sm,
                    EngrewSpacing.lg,
                    64,
                  ),
                  children: [
                    if (categories.length > 1) ...[
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: categories.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 8),
                          itemBuilder: (_, idx) {
                            final cat = categories.elementAt(idx);
                            final selected = cat == _selectedCategory;
                            return ChoiceChip(
                              label: Text(cat),
                              selected: selected,
                              onSelected: (_) =>
                                  setState(() => _selectedCategory = cat),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: EngrewSpacing.md),
                    ],
                    if (filtered.isEmpty)
                      LiquidGlassSurface(
                        forceGlass: true,
                        borderRadius: 24,
                        padding: const EdgeInsets.all(EngrewSpacing.xxl),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.video_library_outlined,
                              size: 44,
                              color: EngrewColors.teal400,
                            ),
                            const SizedBox(height: EngrewSpacing.sm),
                            Text(
                              'No recorded sessions yet.',
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Your teacher\'s recorded lessons will appear here automatically.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: isDark
                                    ? Colors.white60
                                    : EngrewColors.slate600,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final session in filtered)
                        Padding(
                          padding: const EdgeInsets.only(
                            bottom: EngrewSpacing.sm,
                          ),
                          child: LiquidGlassSurface(
                            forceGlass: true,
                            borderRadius: 22,
                            padding: const EdgeInsets.all(EngrewSpacing.md),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => _openPlayerModal(session),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(16),
                                      gradient: const LinearGradient(
                                        colors: [
                                          EngrewColors.teal600,
                                          EngrewColors.teal900,
                                        ],
                                      ),
                                      border: Border.all(
                                        color: const Color(0xFFD4AF37)
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 32,
                                      color: Color(0xFFF6DE96),
                                    ),
                                  ),
                                  const SizedBox(width: EngrewSpacing.md),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          session.title,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          [
                                            if (session.teacherName != null)
                                              session.teacherName!,
                                            if (session.durationMinutes != null)
                                              '${session.durationMinutes} min',
                                            if (session.recordedAt != null)
                                              IsraelTime.formatDateShort(
                                                session.recordedAt!,
                                              ),
                                          ].join(' · '),
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                color: isDark
                                                    ? Colors.white60
                                                    : EngrewColors.slate600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                            ),
                          ),
                        ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordingPlayerSheet extends StatefulWidget {
  const _RecordingPlayerSheet({required this.session});

  final RecordedSessionItem session;

  @override
  State<_RecordingPlayerSheet> createState() => _RecordingPlayerSheetState();
}

class _RecordingPlayerSheetState extends State<_RecordingPlayerSheet> {
  late final WebViewController _controller;

  String _resolvePlayableUrl(String url) {
    final driveId = DriveUrlUtils.extractDriveFileId(url);
    if (driveId != null) {
      return 'https://drive.google.com/file/d/$driveId/preview';
    }
    return url;
  }

  @override
  void initState() {
    super.initState();
    final target = _resolvePlayableUrl(widget.session.videoUrl);
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black);
    if (target.startsWith('http')) {
      _controller.loadRequest(Uri.parse(target));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.all(EngrewSpacing.md),
      padding: const EdgeInsets.all(EngrewSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF061A22) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0xFFD4AF37).withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.open_in_new_rounded),
                onPressed: () {
                  final uri = Uri.tryParse(widget.session.videoUrl);
                  if (uri != null) {
                    launchUrl(uri, mode: LaunchMode.externalApplication);
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: EngrewSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: WebViewWidget(controller: _controller),
            ),
          ),
          if ((widget.session.description ?? '').isNotEmpty) ...[
            const SizedBox(height: EngrewSpacing.md),
            Text(
              widget.session.description!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: EngrewColors.mutedText(theme.brightness),
              ),
            ),
          ],
          const SizedBox(height: EngrewSpacing.sm),
        ],
      ),
    );
  }
}
