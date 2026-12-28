import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../core/utils/drive_url_utils.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/glass/engrew_ambient_backdrop.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../../student_core/data/student_extras_repository.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// Functional 9:16 Vertical Learn-in-Shorts / Reels Theater (`S19`).
///
/// Features:
/// - **Live inline playback** via single-pooled `WebViewWidget` (WKWebView)
///   supporting Google Drive `/preview`, YouTube embeds, and direct MP4 `<video>`
/// - Uncropped `BoxFit.contain` thumbnail previews (zero clipped titles!)
/// - Translucent **Liquid Glass** Like, Save, and Open-External action rail
/// - Safe clearance above the floating Liquid Glass tab bar
class ShortsFeedScreen extends ConsumerStatefulWidget {
  const ShortsFeedScreen({super.key});

  @override
  ConsumerState<ShortsFeedScreen> createState() => _ShortsFeedScreenState();
}

class _ShortsFeedScreenState extends ConsumerState<ShortsFeedScreen> {
  final Map<String, PracticeShortItem> _optimistic = {};
  final Set<String> _viewedIds = {};
  String _selectedTrack = 'ALL'; // ALL | AR_HE | AR_EN
  bool _showNotes = false;
  String? _playingShortId;
  WebViewController? _webController;
  bool _playerLoading = false;

  void _trackView(String id) {
    if (_viewedIds.add(id)) {
      ref.read(practiceRepositoryProvider).trackShortView(id);
    }
  }

  void _stopPlayback() {
    if (_playingShortId != null || _webController != null) {
      setState(() {
        _playingShortId = null;
        _webController = null;
        _playerLoading = false;
      });
    }
  }

  String _resolveEmbedUrl(PracticeShortItem item) {
    final ytId = DriveUrlUtils.extractYoutubeId(item.videoUrl);
    if (ytId != null) {
      return 'https://www.youtube.com/embed/$ytId?autoplay=1&playsinline=1&rel=0';
    }
    final drivePreview = DriveUrlUtils.toDrivePreviewUrl(
      (item.googleDriveId ?? '').isNotEmpty
          ? item.googleDriveId
          : item.videoUrl,
    );
    if (drivePreview != null) {
      return drivePreview;
    }
    return item.videoUrl;
  }

  void _startPlayback(PracticeShortItem item) {
    HapticFeedback.lightImpact();
    _trackView(item.id);

    final targetUrl = _resolveEmbedUrl(item);
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF020C11))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _playerLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _playerLoading = false);
          },
        ),
      );

    if (DriveUrlUtils.isDirectVideoUrl(item.videoUrl)) {
      final safeUrl = item.videoUrl.replaceAll('"', '');
      controller.loadHtmlString('''
<!DOCTYPE html>
<html>
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<style>
  html, body { margin: 0; padding: 0; background: #020C11; height: 100%; display: flex; align-items: center; justify-content: center; overflow: hidden; }
  video { width: 100%; height: 100%; object-fit: contain; }
</style>
</head>
<body>
  <video src="$safeUrl" controls autoplay playsinline></video>
</body>
</html>
''');
    } else {
      final uri = Uri.tryParse(targetUrl);
      if (uri != null) {
        controller.loadRequest(uri);
      }
    }

    setState(() {
      _playingShortId = item.id;
      _webController = controller;
      _playerLoading = true;
    });
  }

  Future<void> _toggleLike(PracticeShortItem item) async {
    HapticFeedback.lightImpact();
    final nextLiked = !item.isLiked;
    final nextCount = (item.likeCount + (nextLiked ? 1 : -1)).clamp(0, 999999);
    setState(() {
      _optimistic[item.id] = item.copyWith(
        isLiked: nextLiked,
        likeCount: nextCount,
      );
    });
    try {
      await ref
          .read(practiceRepositoryProvider)
          .interactWithShort(shortId: item.id, isLiked: nextLiked);
    } catch (_) {
      if (mounted) setState(() => _optimistic[item.id] = item);
    }
  }

  Future<void> _toggleSave(PracticeShortItem item) async {
    HapticFeedback.selectionClick();
    final nextSaved = !item.isSaved;
    setState(() => _optimistic[item.id] = item.copyWith(isSaved: nextSaved));
    try {
      await ref
          .read(practiceRepositoryProvider)
          .interactWithShort(shortId: item.id, isSaved: nextSaved);
    } catch (_) {
      if (mounted) setState(() => _optimistic[item.id] = item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final localeCode = ref.watch(localeProvider).languageCode;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final shortsAsync = _selectedTrack == 'ALL'
        ? ref.watch(shortsFeedProvider)
        : ref.watch(
            filteredShortsProvider((
              levelCode: 'ALL',
              languageTrack: _selectedTrack,
              tracks: null,
            )),
          );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: EngrewAmbientBackdrop(
        child: shortsAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(
              color: EngrewColors.goldAccent(theme.brightness),
            ),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(EngrewSpacing.xl),
              child: Text(
                err.toString(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: EngrewColors.mutedText(theme.brightness),
                ),
              ),
            ),
          ),
          data: (shorts) {
            if (shorts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.shortsEmpty,
                      style: TextStyle(
                        color: EngrewColors.mutedText(theme.brightness),
                      ),
                    ),
                    if (_selectedTrack != 'ALL') ...[
                      const SizedBox(height: EngrewSpacing.md),
                      FilledButton(
                        onPressed: () => setState(() => _selectedTrack = 'ALL'),
                        child: const Text('Explore All Shorts'),
                      ),
                    ],
                  ],
                ),
              );
            }

            return PageView.builder(
              scrollDirection: Axis.vertical,
              itemCount: shorts.length,
              onPageChanged: (index) {
                _stopPlayback();
                setState(() => _showNotes = false);
                _trackView(shorts[index].id);
              },
              itemBuilder: (context, index) {
                final rawItem = shorts[index];
                final item = _optimistic[rawItem.id] ?? rawItem;
                final thumb = item.resolvedThumbnail;
                final isPlaying =
                    _playingShortId == item.id && _webController != null;

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    // Live inline video OR crisp uncropped thumbnail preview
                    if (isPlaying)
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 52, bottom: 165),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              WebViewWidget(controller: _webController!),
                              if (_playerLoading)
                                const Center(
                                  child: CircularProgressIndicator(
                                    color: Color(0xFFD4AF37),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    else ...[
                      if (thumb != null)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 84,
                            ),
                            child: EngrewAdaptiveImage(
                              src: thumb,
                              size: MediaQuery.sizeOf(context).width,
                              apiOrigin: apiOrigin,
                              fallbackName: item.title,
                              fit: BoxFit.contain,
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),
                      // Center Liquid Glass Play Button
                      Center(
                        child: GestureDetector(
                          onTap: () => _startPlayback(item),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                              child: Container(
                                width: 78,
                                height: 78,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xCC0E5A73),
                                      Color(0xCC04222D),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: const Color(0xFFE5C158),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFD4AF37)
                                          .withValues(alpha: 0.35),
                                      blurRadius: 24,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.play_arrow_rounded,
                                  color: Colors.white,
                                  size: 46,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],

                    // Top translucent header pill + Track switcher
                    PositionedDirectional(
                      top: 0,
                      start: EngrewSpacing.lg,
                      end: EngrewSpacing.lg,
                      child: SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _GlassPillBadge(
                                icon: Icons.play_circle_filled_rounded,
                                label:
                                    '${index + 1} / ${shorts.length} · ${l10n.navShorts}',
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (final tr in const [
                                    ('ALL', 'All'),
                                    ('AR_HE', 'HE'),
                                    ('AR_EN', 'EN'),
                                  ])
                                    Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          _stopPlayback();
                                          setState(
                                            () => _selectedTrack = tr.$1,
                                          );
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            color: _selectedTrack == tr.$1
                                                ? EngrewColors.teal700
                                                : (isDark
                                                      ? Colors.black.withValues(
                                                          alpha: 0.42,
                                                        )
                                                      : Colors.white.withValues(
                                                          alpha: 0.85,
                                                        )),
                                          ),
                                          child: Text(
                                            tr.$2,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              color: _selectedTrack == tr.$1
                                                  ? Colors.white
                                                  : (isDark
                                                        ? Colors.white
                                                        : EngrewColors.teal900),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  if (isPlaying) ...[
                                    const SizedBox(width: 6),
                                    _GlassPillBadge(
                                      icon: Icons.close_rounded,
                                      label: 'Stop',
                                      onTap: _stopPlayback,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Right-side Liquid Glass Action Rail
                    PositionedDirectional(
                      end: EngrewSpacing.md,
                      bottom: 120,
                      child: Column(
                        children: [
                          _GlassRailButton(
                            icon: item.isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: item.isLiked
                                ? Colors.redAccent
                                : (isDark
                                      ? Colors.white
                                      : EngrewColors.teal900),
                            label: '${item.likeCount}',
                            onTap: () => _toggleLike(item),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          _GlassRailButton(
                            icon: item.isSaved
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            color: item.isSaved
                                ? EngrewColors.goldAccent(theme.brightness)
                                : (isDark
                                      ? Colors.white
                                      : EngrewColors.teal900),
                            label: l10n.shortsSave,
                            onTap: () => _toggleSave(item),
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          if ((item.localizedDescription(localeCode) ?? '')
                              .isNotEmpty) ...[
                            _GlassRailButton(
                              icon: _showNotes
                                  ? Icons.info_rounded
                                  : Icons.info_outline_rounded,
                              color: _showNotes
                                  ? EngrewColors.teal400
                                  : (isDark
                                        ? Colors.white
                                        : EngrewColors.teal900),
                              label: 'Notes',
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _showNotes = !_showNotes);
                              },
                            ),
                            const SizedBox(height: EngrewSpacing.md),
                          ],
                          _GlassRailButton(
                            icon: Icons.share_outlined,
                            color: isDark ? Colors.white : EngrewColors.teal900,
                            label: 'Share',
                            onTap: () async {
                              await Clipboard.setData(
                                ClipboardData(text: item.videoUrl),
                              );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Video link copied!'),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: EngrewSpacing.md),
                          _GlassRailButton(
                            icon: Icons.open_in_new_rounded,
                            color: isDark ? Colors.white : EngrewColors.teal900,
                            label: 'Open',
                            onTap: () {
                              final uri = Uri.tryParse(item.videoUrl);
                              if (uri != null) {
                                launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    // Bottom Liquid Glass Metadata Card
                    PositionedDirectional(
                      start: EngrewSpacing.md,
                      end: 84,
                      bottom: 112,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                          child: Container(
                            padding: const EdgeInsets.all(EngrewSpacing.md),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              color: isDark
                                  ? const Color(0x8804222D)
                                  : Colors.white.withValues(alpha: 0.88),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.2)
                                    : EngrewColors.teal900.withValues(
                                        alpha: 0.14,
                                      ),
                              ),
                              boxShadow: isDark
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: EngrewColors.teal900.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 16,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (item.levelCode != null)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: EngrewColors.olive500.withValues(
                                        alpha: 0.9,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      item.levelCode!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                Text(
                                  item.localizedTitle(localeCode),
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.white
                                        : EngrewColors.slate900,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if ((item.localizedDescription(localeCode) ??
                                        '')
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    item.localizedDescription(localeCode)!,
                                    maxLines: _showNotes ? 8 : 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isDark
                                          ? Colors.white70
                                          : EngrewColors.slate600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _GlassPillBadge extends StatelessWidget {
  const _GlassPillBadge({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.black.withValues(alpha: 0.42)
                  : Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.22)
                    : EngrewColors.teal900.withValues(alpha: 0.14),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  color: EngrewColors.goldText(Theme.of(context).brightness),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: isDark ? Colors.white : EngrewColors.teal900,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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

class _GlassRailButton extends StatelessWidget {
  const _GlassRailButton({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0x8804222D)
                      : Colors.white.withValues(alpha: 0.88),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.25)
                        : EngrewColors.teal900.withValues(alpha: 0.16),
                  ),
                  boxShadow: isDark
                      ? null
                      : [
                          BoxShadow(
                            color: EngrewColors.teal900.withValues(alpha: 0.12),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Icon(icon, color: color, size: 24),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: isDark ? Colors.white : EngrewColors.teal900,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              shadows: isDark
                  ? const [Shadow(color: Colors.black, blurRadius: 6)]
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
