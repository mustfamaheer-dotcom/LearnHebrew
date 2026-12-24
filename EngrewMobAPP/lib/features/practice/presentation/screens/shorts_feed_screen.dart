import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/engrew_colors.dart';
import '../../../../core/theme/liquid_glass.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/media/engrew_adaptive_image.dart';
import '../../domain/entities/practice_models.dart';
import '../providers/practice_providers.dart';

/// 9:16 Vertical Learn-in-Shorts Theater (`S19`).
///
/// Pre-renders lightweight cached thumbnails for instant 120 FPS vertical
/// swipes with optimistic Like/Save toggles and view tracking.
class ShortsFeedScreen extends ConsumerStatefulWidget {
  const ShortsFeedScreen({super.key});

  @override
  ConsumerState<ShortsFeedScreen> createState() => _ShortsFeedScreenState();
}

class _ShortsFeedScreenState extends ConsumerState<ShortsFeedScreen> {
  final Map<String, PracticeShortItem> _optimistic = {};
  final Set<String> _viewedIds = {};

  void _trackView(String id) {
    if (_viewedIds.add(id)) {
      ref.read(practiceRepositoryProvider).trackShortView(id);
    }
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
    final localeCode = ref.watch(localeProvider).languageCode;
    final apiOrigin = ref.watch(appEnvironmentProvider).apiOrigin;
    final shortsAsync = ref.watch(shortsFeedProvider);

    return Scaffold(
      backgroundColor: EngrewColors.slate950,
      body: shortsAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Colors.white)),
        error: (err, _) => Center(
          child: Text(
            err.toString(),
            style: const TextStyle(color: Colors.white70),
          ),
        ),
        data: (shorts) {
          if (shorts.isEmpty) {
            return Center(
              child: Text(
                l10n.shortsEmpty,
                style: const TextStyle(color: Colors.white70),
              ),
            );
          }

          return PageView.builder(
            scrollDirection: Axis.vertical,
            itemCount: shorts.length,
            onPageChanged: (index) => _trackView(shorts[index].id),
            itemBuilder: (context, index) {
              final rawItem = shorts[index];
              final item = _optimistic[rawItem.id] ?? rawItem;
              final thumb = item.resolvedThumbnail;

              return Stack(
                fit: StackFit.expand,
                children: [
                  if (thumb != null)
                    EngrewAdaptiveImage(
                      src: thumb,
                      size: MediaQuery.sizeOf(context).width,
                      apiOrigin: apiOrigin,
                      fallbackName: item.title,
                      borderRadius: BorderRadius.zero,
                    )
                  else
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [EngrewColors.teal900, EngrewColors.slate950],
                        ),
                      ),
                    ),
                  // Gradient scrim for text legibility
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x44000000),
                          Colors.transparent,
                          Color(0xCC020617),
                        ],
                      ),
                    ),
                  ),
                  const Center(
                    child: Icon(
                      Icons.play_circle_fill_rounded,
                      color: Colors.white70,
                      size: 72,
                    ),
                  ),
                  // Right-side action rail
                  PositionedDirectional(
                    end: EngrewSpacing.md,
                    bottom: 120,
                    child: Column(
                      children: [
                        _RailButton(
                          icon: item.isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: item.isLiked ? Colors.redAccent : Colors.white,
                          label: '${item.likeCount}',
                          onTap: () => _toggleLike(item),
                        ),
                        const SizedBox(height: EngrewSpacing.md),
                        _RailButton(
                          icon: item.isSaved
                              ? Icons.bookmark_rounded
                              : Icons.bookmark_border_rounded,
                          color: item.isSaved
                              ? EngrewColors.olive400
                              : Colors.white,
                          label: l10n.shortsSave,
                          onTap: () => _toggleSave(item),
                        ),
                      ],
                    ),
                  ),
                  // Title & level metadata
                  PositionedDirectional(
                    start: EngrewSpacing.lg,
                    end: 84,
                    bottom: 112,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (item.levelCode != null)
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: EngrewColors.olive500.withValues(
                                alpha: 0.85,
                              ),
                              borderRadius: BorderRadius.circular(
                                EngrewRadii.pill,
                              ),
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
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if ((item.description ?? '').isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            item.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({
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
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
