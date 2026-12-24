import '../../../../core/utils/drive_url_utils.dart';

/// Vertical Learn-in-Shorts video item from `GET /api/v1/shorts`.
final class PracticeShortItem {
  const PracticeShortItem({
    required this.id,
    required this.title,
    required this.videoUrl,
    this.titleHe,
    this.titleAr,
    this.description,
    this.thumbnailUrl,
    this.googleDriveId,
    this.levelCode,
    this.likeCount = 0,
    this.viewCount = 0,
    this.isLiked = false,
    this.isSaved = false,
  });

  final String id;
  final String title;
  final String? titleHe;
  final String? titleAr;
  final String? description;
  final String videoUrl;
  final String? thumbnailUrl;
  final String? googleDriveId;
  final String? levelCode;
  final int likeCount;
  final int viewCount;
  final bool isLiked;
  final bool isSaved;

  String localizedTitle(String languageCode) {
    if (languageCode == 'he' && (titleHe ?? '').isNotEmpty) return titleHe!;
    if (languageCode == 'ar' && (titleAr ?? '').isNotEmpty) return titleAr!;
    return title;
  }

  String? get resolvedThumbnail {
    if ((thumbnailUrl ?? '').isNotEmpty) return thumbnailUrl;
    if ((googleDriveId ?? '').isNotEmpty) {
      return DriveUrlUtils.toDriveThumbnailUrl(googleDriveId);
    }
    return DriveUrlUtils.toDriveThumbnailUrl(videoUrl);
  }

  PracticeShortItem copyWith({bool? isLiked, bool? isSaved, int? likeCount}) {
    return PracticeShortItem(
      id: id,
      title: title,
      titleHe: titleHe,
      titleAr: titleAr,
      description: description,
      videoUrl: videoUrl,
      thumbnailUrl: thumbnailUrl,
      googleDriveId: googleDriveId,
      levelCode: levelCode,
      likeCount: likeCount ?? this.likeCount,
      viewCount: viewCount,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }

  factory PracticeShortItem.fromJson(Map<String, dynamic> json) {
    final interaction = json['interaction'] is Map<String, dynamic>
        ? json['interaction'] as Map<String, dynamic>
        : null;
    final interactions = json['interactions'];
    final firstInteraction =
        interaction ??
        (interactions is List && interactions.isNotEmpty
            ? interactions.first as Map<String, dynamic>?
            : null);

    return PracticeShortItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Short').toString(),
      titleHe: json['titleHe']?.toString(),
      titleAr: json['titleAr']?.toString(),
      description: json['description']?.toString(),
      videoUrl: (json['videoUrl'] ?? '').toString(),
      thumbnailUrl: json['thumbnailUrl']?.toString(),
      googleDriveId: json['googleDriveId']?.toString(),
      levelCode: json['levelCode']?.toString(),
      likeCount: (json['likeCount'] as num?)?.toInt() ?? 0,
      viewCount: (json['viewCount'] as num?)?.toInt() ?? 0,
      isLiked: firstInteraction?['isLiked'] == true,
      isSaved: firstInteraction?['isSaved'] == true,
    );
  }
}

/// Interactive game catalog entry from `GET /api/v1/games`.
final class GameItem {
  const GameItem({
    required this.id,
    required this.title,
    required this.titleHe,
    required this.gameType,
    required this.levelCode,
    required this.pointsReward,
    required this.configJson,
    this.targetLanguage = 'he',
    this.description,
  });

  final String id;
  final String title;
  final String titleHe;
  final String gameType;
  final String levelCode;
  final int pointsReward;
  final String targetLanguage;
  final String? description;
  final Map<String, dynamic> configJson;

  String localizedTitle(String languageCode) =>
      languageCode == 'he' && titleHe.isNotEmpty ? titleHe : title;

  /// Extracts flashcard-style pairs cleanly from varying `configJson` schemas.
  List<FlashcardEntry> extractFlashcards() {
    final raw =
        configJson['cards'] ?? configJson['items'] ?? configJson['pairs'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(FlashcardEntry.fromJson)
        .toList(growable: false);
  }

  factory GameItem.fromJson(Map<String, dynamic> json) {
    final rawCfg = json['configJson'];
    return GameItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? 'Game').toString(),
      titleHe: (json['titleHe'] ?? json['title'] ?? '').toString(),
      gameType: (json['gameType'] ?? 'FLASHCARD').toString(),
      levelCode:
          (json['levelModel'] is Map
                  ? (json['levelModel'] as Map)['code']
                  : json['level'])
              ?.toString() ??
          'A1',
      targetLanguage: (json['targetLanguage'] ?? 'he').toString(),
      pointsReward: (json['pointsReward'] as num?)?.toInt() ?? 20,
      description: json['description']?.toString(),
      configJson: rawCfg is Map<String, dynamic>
          ? rawCfg
          : const <String, dynamic>{},
    );
  }
}

final class FlashcardEntry {
  const FlashcardEntry({
    required this.front,
    required this.back,
    this.transliteration,
  });

  final String front;
  final String back;
  final String? transliteration;

  factory FlashcardEntry.fromJson(Map<String, dynamic> json) {
    return FlashcardEntry(
      front: (json['front'] ?? json['hebrew'] ?? json['word'] ?? '').toString(),
      back:
          (json['back'] ??
                  json['english'] ??
                  json['meaning'] ??
                  json['translation'] ??
                  '')
              .toString(),
      transliteration: (json['transliteration'] ?? json['pronunciation'])
          ?.toString(),
    );
  }
}

/// Gamification store cosmetic entry from `GET /api/v1/store/items`.
final class StoreCosmeticItem {
  const StoreCosmeticItem({
    required this.id,
    required this.type,
    required this.rarity,
    required this.coinCost,
    required this.nameEn,
    required this.nameHe,
    required this.nameAr,
    this.descriptionEn,
    this.badgeIcon,
    this.borderColor,
    this.glowColor,
    this.nicknameColor,
  });

  final String id;
  final String type; // AVATAR_FRAME | NICKNAME
  final String rarity; // COMMON | RARE | EPIC | LEGENDARY
  final int coinCost;
  final String nameEn;
  final String nameHe;
  final String nameAr;
  final String? descriptionEn;
  final String? badgeIcon;
  final String? borderColor;
  final String? glowColor;
  final String? nicknameColor;

  String localizedName(String languageCode) {
    if (languageCode == 'he' && nameHe.isNotEmpty) return nameHe;
    if (languageCode == 'ar' && nameAr.isNotEmpty) return nameAr;
    return nameEn;
  }

  factory StoreCosmeticItem.fromJson(Map<String, dynamic> json) {
    return StoreCosmeticItem(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'AVATAR_FRAME').toString(),
      rarity: (json['rarity'] ?? 'COMMON').toString(),
      coinCost: (json['coinCost'] as num?)?.toInt() ?? 0,
      nameEn: (json['nameEn'] ?? '').toString(),
      nameHe: (json['nameHe'] ?? json['nameEn'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['nameEn'] ?? '').toString(),
      descriptionEn: json['descriptionEn']?.toString(),
      badgeIcon: json['nicknameBadgeIcon']?.toString(),
      borderColor: json['frameBorderColor']?.toString(),
      glowColor: json['frameGlowColor']?.toString(),
      nicknameColor: (json['nicknameTextColor'] ?? json['nicknameColor'])
          ?.toString(),
    );
  }
}

final class LeaderboardEntry {
  const LeaderboardEntry({
    required this.rank,
    required this.name,
    required this.points,
    this.studentId,
    this.avatarUrl,
    this.levelCode,
    this.streakDays = 0,
    this.lifetimePoints = 0,
  });

  final int rank;
  final String name;
  final int points;
  final String? studentId;
  final String? avatarUrl;
  final String? levelCode;
  final int streakDays;
  final int lifetimePoints;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json, int index) {
    final user = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final nestedName =
        '${user['firstName'] ?? json['firstName'] ?? ''} ${user['lastName'] ?? json['lastName'] ?? ''}'
            .trim();
    final directName = (json['name'] ?? '').toString().trim();
    final resolvedName = directName.isNotEmpty
        ? directName
        : (nestedName.isNotEmpty ? nestedName : 'Learner');
    final rawPoints =
        json['totalPoints'] ?? json['periodPoints'] ?? json['points'] ?? 0;
    final rawLifetime = json['lifetimePoints'] ?? rawPoints;

    return LeaderboardEntry(
      rank: (json['rank'] as num?)?.toInt() ?? (index + 1),
      studentId: json['studentId']?.toString(),
      name: resolvedName,
      points: rawPoints is num ? rawPoints.toInt() : 0,
      lifetimePoints: rawLifetime is num ? rawLifetime.toInt() : 0,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      avatarUrl: (json['avatarUrl'] ?? user['avatarUrl'])?.toString(),
      levelCode: json['level']?.toString(),
    );
  }
}
