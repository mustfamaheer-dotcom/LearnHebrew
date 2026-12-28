/// Immutable data models for Sales & Customer Success (CS) CRM features.
library;

final class FreeTrialStats {
  const FreeTrialStats({
    this.total = 0,
    this.scheduled = 0,
    this.completed = 0,
    this.converted = 0,
    this.noShow = 0,
    this.cancelled = 0,
    this.conversionRate = 0,
  });

  final int total;
  final int scheduled;
  final int completed;
  final int converted;
  final int noShow;
  final int cancelled;
  final int conversionRate;

  factory FreeTrialStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const FreeTrialStats();
    return FreeTrialStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      scheduled: (json['scheduled'] as num?)?.toInt() ?? 0,
      completed: (json['completed'] as num?)?.toInt() ?? 0,
      converted: (json['converted'] as num?)?.toInt() ?? 0,
      noShow: (json['noShow'] as num?)?.toInt() ?? 0,
      cancelled: (json['cancelled'] as num?)?.toInt() ?? 0,
      conversionRate: (json['conversionRate'] as num?)?.toInt() ?? 0,
    );
  }
}

final class FreeTrialItem {
  const FreeTrialItem({
    required this.id,
    required this.studentName,
    required this.studentPhone,
    required this.targetLanguage,
    required this.status,
    required this.scheduledAt,
    this.studentEmail,
    this.nativeLanguage,
    this.levelEstimate,
    this.studentId,
    this.teacherId,
    this.teacherName,
    this.durationMinutes = 25,
    this.meetingLink,
    this.source,
    this.notes,
    this.teacherFeedback,
    this.createdByName,
    this.createdByRole,
  });

  final String id;
  final String studentName;
  final String? studentEmail;
  final String studentPhone;
  final String? nativeLanguage;
  final String targetLanguage;
  final String? levelEstimate;
  final String? studentId;
  final String? teacherId;
  final String? teacherName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String? meetingLink;
  final String status;
  final String? source;
  final String? notes;
  final String? teacherFeedback;
  final String? createdByName;
  final String? createdByRole;

  factory FreeTrialItem.fromJson(Map<String, dynamic> json) {
    final teacher = json['teacher'] is Map<String, dynamic>
        ? json['teacher'] as Map<String, dynamic>
        : null;
    final teacherUser = teacher?['user'] is Map<String, dynamic>
        ? teacher!['user'] as Map<String, dynamic>
        : null;
    final createdBy = json['createdBy'] is Map<String, dynamic>
        ? json['createdBy'] as Map<String, dynamic>
        : null;

    final tFirst = (teacherUser?['firstName'] ?? '').toString().trim();
    final tLast = (teacherUser?['lastName'] ?? '').toString().trim();
    final teacherFull = '$tFirst $tLast'.trim();

    final cFirst = (createdBy?['firstName'] ?? '').toString().trim();
    final cLast = (createdBy?['lastName'] ?? '').toString().trim();
    final creatorFull = '$cFirst $cLast'.trim();

    return FreeTrialItem(
      id: (json['id'] ?? '').toString(),
      studentName: (json['studentName'] ?? 'Lead').toString(),
      studentEmail: json['studentEmail']?.toString(),
      studentPhone: (json['studentPhone'] ?? '').toString(),
      nativeLanguage: json['nativeLanguage']?.toString(),
      targetLanguage: (json['targetLanguage'] ?? 'en').toString(),
      levelEstimate: json['levelEstimate']?.toString(),
      studentId: json['studentId']?.toString(),
      teacherId: json['teacherId']?.toString(),
      teacherName: teacherFull.isEmpty ? null : teacherFull,
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      meetingLink: json['meetingLink']?.toString(),
      status: (json['status'] ?? 'SCHEDULED').toString(),
      source: json['source']?.toString(),
      notes: json['notes']?.toString(),
      teacherFeedback: json['teacherFeedback']?.toString(),
      createdByName: creatorFull.isEmpty ? null : creatorFull,
      createdByRole: createdBy?['role']?.toString(),
    );
  }
}

final class FreeTrialsResponse {
  const FreeTrialsResponse({required this.trials, required this.stats});

  final List<FreeTrialItem> trials;
  final FreeTrialStats stats;
}

final class CrmSessionBalance {
  const CrmSessionBalance({
    required this.id,
    required this.balance,
    required this.sessionTypeName,
    required this.durationMinutes,
    this.sessionTypeId,
    this.expiresAt,
  });

  final String id;
  final int balance;
  final String? sessionTypeId;
  final String sessionTypeName;
  final int durationMinutes;
  final DateTime? expiresAt;

  bool get isExpiringSoon {
    if (balance <= 0 || expiresAt == null) return false;
    final diff = expiresAt!.difference(DateTime.now().toUtc());
    return diff.inDays <= 7;
  }

  factory CrmSessionBalance.fromJson(Map<String, dynamic> json) {
    final st = json['sessionType'] is Map<String, dynamic>
        ? json['sessionType'] as Map<String, dynamic>
        : null;
    final duration = (st?['durationMinutes'] as num?)?.toInt() ?? 25;
    return CrmSessionBalance(
      id: (json['id'] ?? '').toString(),
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      sessionTypeId: (json['sessionTypeId'] ?? st?['id'])?.toString(),
      sessionTypeName: (st?['name'] ?? '${duration}m').toString(),
      durationMinutes: duration,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'].toString())
          : null,
    );
  }
}

final class CrmStudentItem {
  const CrmStudentItem({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    this.avatarUrl,
    this.isActive = true,
    this.isParent = false,
    this.parentId,
    this.familyRole,
    this.childrenCount = 0,
    this.nativeLanguageId,
    this.nativeLanguageLabel,
    this.learningLanguageId,
    this.learningLanguageLabel,
    this.studentProfileId,
    this.levelLabel,
    this.levelCode,
    this.totalPoints = 0,
    this.streakDays = 0,
    this.sessionBalances = const [],
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final bool isActive;
  final bool isParent;
  final String? parentId;
  final String? familyRole;
  final int childrenCount;
  final String? nativeLanguageId;
  final String? nativeLanguageLabel;
  final String? learningLanguageId;
  final String? learningLanguageLabel;
  final String? studentProfileId;
  final String? levelLabel;
  final String? levelCode;
  final int totalPoints;
  final int streakDays;
  final List<CrmSessionBalance> sessionBalances;

  String get fullName {
    final name = '$firstName $lastName'.trim();
    return name.isEmpty ? email : name;
  }

  String get studentLookupId => studentProfileId ?? id;

  int get totalRemainingSessions =>
      sessionBalances.fold(0, (sum, b) => sum + b.balance);

  bool get hasExpiringBalance => sessionBalances.any((b) => b.isExpiringSoon);

  DateTime? get nearestExpiry {
    final dates = sessionBalances
        .where((b) => b.balance > 0 && b.expiresAt != null)
        .map((b) => b.expiresAt!)
        .toList();
    if (dates.isEmpty) return null;
    dates.sort();
    return dates.first;
  }

  bool get hasFamily => isParent || parentId != null || childrenCount > 0;

  factory CrmStudentItem.fromJson(Map<String, dynamic> json) {
    final sp = json['studentProfile'] is Map<String, dynamic>
        ? json['studentProfile'] as Map<String, dynamic>
        : null;
    final levelModel = sp?['levelModel'] is Map<String, dynamic>
        ? sp!['levelModel'] as Map<String, dynamic>
        : null;
    final nativeLang = json['nativeLanguage'] is Map<String, dynamic>
        ? json['nativeLanguage'] as Map<String, dynamic>
        : null;
    final learningLang = json['learningLanguage'] is Map<String, dynamic>
        ? json['learningLanguage'] as Map<String, dynamic>
        : null;
    final count = json['_count'] is Map<String, dynamic>
        ? json['_count'] as Map<String, dynamic>
        : null;
    final rawBalances = sp?['sessionBalances'];

    return CrmStudentItem(
      id: (json['id'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      isActive: json['isActive'] != false,
      isParent: json['isParent'] == true,
      parentId: json['parentId']?.toString(),
      familyRole: json['familyRole']?.toString(),
      childrenCount: (count?['children'] as num?)?.toInt() ?? 0,
      nativeLanguageId: json['nativeLanguageId']?.toString(),
      nativeLanguageLabel:
          nativeLang?['labelEn']?.toString() ??
          nativeLang?['labelNative']?.toString(),
      learningLanguageId: json['learningLanguageId']?.toString(),
      learningLanguageLabel:
          learningLang?['labelEn']?.toString() ??
          learningLang?['labelNative']?.toString(),
      studentProfileId: sp?['id']?.toString(),
      levelLabel:
          levelModel?['labelEn']?.toString() ?? sp?['level']?.toString(),
      levelCode: levelModel?['code']?.toString() ?? sp?['level']?.toString(),
      totalPoints: (sp?['totalPoints'] as num?)?.toInt() ?? 0,
      streakDays: (sp?['streakDays'] as num?)?.toInt() ?? 0,
      sessionBalances: rawBalances is List
          ? rawBalances
                .whereType<Map<String, dynamic>>()
                .map(CrmSessionBalance.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

final class CrmPaymentItem {
  const CrmPaymentItem({
    required this.id,
    required this.studentName,
    required this.studentEmail,
    required this.packageName,
    required this.status,
    required this.createdAt,
    this.screenshotUrl,
    this.notes,
    this.createdByName,
  });

  final String id;
  final String studentName;
  final String studentEmail;
  final String packageName;
  final String status;
  final DateTime createdAt;
  final String? screenshotUrl;
  final String? notes;
  final String? createdByName;

  factory CrmPaymentItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : null;
    final user = student?['user'] is Map<String, dynamic>
        ? student!['user'] as Map<String, dynamic>
        : null;
    final pkg = json['package'] is Map<String, dynamic>
        ? json['package'] as Map<String, dynamic>
        : null;
    final creator = json['createdBy'] is Map<String, dynamic>
        ? json['createdBy'] as Map<String, dynamic>
        : null;

    final first = (user?['firstName'] ?? '').toString().trim();
    final last = (user?['lastName'] ?? '').toString().trim();
    final cFirst = (creator?['firstName'] ?? '').toString().trim();
    final cLast = (creator?['lastName'] ?? '').toString().trim();

    return CrmPaymentItem(
      id: (json['id'] ?? '').toString(),
      studentName: '$first $last'.trim().isEmpty
          ? 'Student'
          : '$first $last'.trim(),
      studentEmail: (user?['email'] ?? '').toString(),
      packageName: (pkg?['name'] ?? 'Package').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      screenshotUrl: json['screenshotUrl']?.toString(),
      notes: json['notes']?.toString(),
      createdByName: '$cFirst $cLast'.trim().isEmpty
          ? null
          : '$cFirst $cLast'.trim(),
    );
  }
}

final class CrmPackageItem {
  const CrmPackageItem({
    required this.id,
    required this.name,
    required this.price,
    required this.currency,
    required this.totalLessons,
    required this.validityDays,
    this.description,
    this.originalPrice,
    this.onSale = false,
    this.isPopular = false,
    this.sessionItemsSummary,
  });

  final String id;
  final String name;
  final String? description;
  final double price;
  final double? originalPrice;
  final String currency;
  final int totalLessons;
  final int validityDays;
  final bool onSale;
  final bool isPopular;
  final String? sessionItemsSummary;

  String get currencySymbol => currency.toUpperCase() == 'ILS' ? '₪' : '\$';

  factory CrmPackageItem.fromJson(Map<String, dynamic> json) {
    final rawItems = json['sessionItems'];
    String? summary;
    if (rawItems is List && rawItems.isNotEmpty) {
      final parts = rawItems
          .whereType<Map<String, dynamic>>()
          .map((item) {
            final qty = (item['quantity'] as num?)?.toInt() ?? 0;
            final st = item['sessionType'] is Map<String, dynamic>
                ? item['sessionType'] as Map<String, dynamic>
                : null;
            final label = (st?['name'] ?? '${st?['durationMinutes'] ?? 25}m')
                .toString();
            return '${qty}x $label';
          })
          .where((s) => s.isNotEmpty)
          .toList();
      if (parts.isNotEmpty) summary = parts.join(' + ');
    }

    return CrmPackageItem(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Package').toString(),
      description: json['description']?.toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0,
      originalPrice: (json['originalPrice'] as num?)?.toDouble(),
      currency: (json['currency'] ?? 'USD').toString(),
      totalLessons: (json['totalLessons'] as num?)?.toInt() ?? 0,
      validityDays: (json['validityDays'] as num?)?.toInt() ?? 30,
      onSale: json['onSale'] == true,
      isPopular: json['isPopular'] == true,
      sessionItemsSummary: summary,
    );
  }
}

final class CrmTeacherItem {
  const CrmTeacherItem({
    required this.id,
    required this.userId,
    required this.fullName,
    this.defaultZoomLink,
    this.avatarUrl,
  });

  final String id;
  final String userId;
  final String fullName;
  final String? defaultZoomLink;
  final String? avatarUrl;

  factory CrmTeacherItem.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : null;
    final first = (user?['firstName'] ?? '').toString().trim();
    final last = (user?['lastName'] ?? '').toString().trim();
    return CrmTeacherItem(
      id: (json['id'] ?? '').toString(),
      userId: (user?['id'] ?? json['userId'] ?? '').toString(),
      fullName: '$first $last'.trim().isEmpty
          ? 'Teacher'
          : '$first $last'.trim(),
      defaultZoomLink: json['defaultZoomLink']?.toString(),
      avatarUrl: user?['avatarUrl']?.toString(),
    );
  }
}

final class CrmTeacherSlot {
  const CrmTeacherSlot({
    required this.id,
    required this.dayOfWeek,
    required this.startTime,
    required this.durationMinutes,
    this.endTime,
    this.slotType = 'REGULAR',
    this.zoomLink,
  });

  final String id;
  final int dayOfWeek;
  final String startTime;
  final String? endTime;
  final int durationMinutes;
  final String slotType;
  final String? zoomLink;

  factory CrmTeacherSlot.fromJson(Map<String, dynamic> json) {
    return CrmTeacherSlot(
      id: (json['id'] ?? '').toString(),
      dayOfWeek: (json['dayOfWeek'] as num?)?.toInt() ?? 0,
      startTime: (json['startTime'] ?? '09:00').toString(),
      endTime: json['endTime']?.toString(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      slotType: (json['slotType'] ?? 'REGULAR').toString(),
      zoomLink: json['zoomLink']?.toString(),
    );
  }
}

final class CrmLessonItem {
  const CrmLessonItem({
    required this.id,
    required this.studentName,
    required this.teacherName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
    this.attendanceStatus,
    this.zoomLink,
    this.teacherNotes,
  });

  final String id;
  final String studentName;
  final String teacherName;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;
  final String? attendanceStatus;
  final String? zoomLink;
  final String? teacherNotes;

  factory CrmLessonItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : null;
    final sUser = student?['user'] is Map<String, dynamic>
        ? student!['user'] as Map<String, dynamic>
        : null;
    final teacher = json['teacher'] is Map<String, dynamic>
        ? json['teacher'] as Map<String, dynamic>
        : null;
    final tUser = teacher?['user'] is Map<String, dynamic>
        ? teacher!['user'] as Map<String, dynamic>
        : null;

    final sName = '${sUser?['firstName'] ?? ''} ${sUser?['lastName'] ?? ''}'
        .trim();
    final tName = '${tUser?['firstName'] ?? ''} ${tUser?['lastName'] ?? ''}'
        .trim();

    return CrmLessonItem(
      id: (json['id'] ?? '').toString(),
      studentName: sName.isEmpty ? 'Student' : sName,
      teacherName: tName.isEmpty ? 'Teacher' : tName,
      scheduledAt:
          DateTime.tryParse(
            (json['scheduledAt'] ?? json['startTime'] ?? '').toString(),
          ) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      status: (json['status'] ?? 'SCHEDULED').toString(),
      attendanceStatus: json['attendanceStatus']?.toString(),
      zoomLink: json['zoomLink']?.toString(),
      teacherNotes: json['teacherNotes']?.toString(),
    );
  }
}

final class CrmSurveyItem {
  const CrmSurveyItem({
    required this.id,
    required this.studentName,
    required this.teacherName,
    required this.rating,
    required this.createdAt,
    this.comment,
  });

  final String id;
  final String studentName;
  final String teacherName;
  final int rating;
  final String? comment;
  final DateTime createdAt;

  bool get isLocked =>
      DateTime.now().toUtc().difference(createdAt.toUtc()).inDays > 7;

  factory CrmSurveyItem.fromJson(Map<String, dynamic> json) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : null;
    final sUser = student?['user'] is Map<String, dynamic>
        ? student!['user'] as Map<String, dynamic>
        : null;
    final teacher = json['teacher'] is Map<String, dynamic>
        ? json['teacher'] as Map<String, dynamic>
        : null;
    final tUser = teacher?['user'] is Map<String, dynamic>
        ? teacher!['user'] as Map<String, dynamic>
        : null;

    final sName = '${sUser?['firstName'] ?? ''} ${sUser?['lastName'] ?? ''}'
        .trim();
    final tName = '${tUser?['firstName'] ?? ''} ${tUser?['lastName'] ?? ''}'
        .trim();

    return CrmSurveyItem(
      id: (json['id'] ?? '').toString(),
      studentName: sName.isEmpty ? 'Student' : sName,
      teacherName: tName.isEmpty ? 'Teacher' : tName,
      rating:
          (json['overallRating'] as num?)?.toInt() ??
          (json['rating'] as num?)?.toInt() ??
          5,
      comment: (json['comments'] ?? json['comment'])?.toString(),
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

final class CrmLanguageOption {
  const CrmLanguageOption({
    required this.id,
    required this.code,
    required this.labelEn,
    this.labelNative,
    this.flagEmoji,
  });

  final String id;
  final String code;
  final String labelEn;
  final String? labelNative;
  final String? flagEmoji;

  factory CrmLanguageOption.fromJson(Map<String, dynamic> json) {
    return CrmLanguageOption(
      id: (json['id'] ?? '').toString(),
      code: (json['code'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['code'] ?? '').toString(),
      labelNative: json['labelNative']?.toString(),
      flagEmoji: json['flagEmoji']?.toString(),
    );
  }
}

final class CrmLevelOption {
  const CrmLevelOption({required this.id, required this.labelEn, this.code});

  final String id;
  final String labelEn;
  final String? code;

  factory CrmLevelOption.fromJson(Map<String, dynamic> json) {
    return CrmLevelOption(
      id: (json['id'] ?? '').toString(),
      labelEn: (json['labelEn'] ?? json['code'] ?? 'Level').toString(),
      code: json['code']?.toString(),
    );
  }
}

final class CrmSessionTypeOption {
  const CrmSessionTypeOption({
    required this.id,
    required this.name,
    required this.durationMinutes,
  });

  final String id;
  final String name;
  final int durationMinutes;

  factory CrmSessionTypeOption.fromJson(Map<String, dynamic> json) {
    final duration = (json['durationMinutes'] as num?)?.toInt() ?? 25;
    return CrmSessionTypeOption(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '${duration}m Session').toString(),
      durationMinutes: duration,
    );
  }
}

final class CrmFamilyMember {
  const CrmFamilyMember({
    required this.id,
    required this.fullName,
    required this.email,
    this.phone,
    this.familyRole,
    this.isParent = false,
    this.totalRemainingSessions = 0,
  });

  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String? familyRole;
  final bool isParent;
  final int totalRemainingSessions;

  factory CrmFamilyMember.fromJson(Map<String, dynamic> json) {
    final first = (json['firstName'] ?? '').toString().trim();
    final last = (json['lastName'] ?? '').toString().trim();
    final sp = json['studentProfile'] is Map<String, dynamic>
        ? json['studentProfile'] as Map<String, dynamic>
        : null;
    final rawBalances = sp?['sessionBalances'];
    int total = 0;
    if (rawBalances is List) {
      for (final b in rawBalances.whereType<Map<String, dynamic>>()) {
        total += (b['balance'] as num?)?.toInt() ?? 0;
      }
    }
    return CrmFamilyMember(
      id: (json['id'] ?? '').toString(),
      fullName: '$first $last'.trim().isEmpty
          ? (json['email'] ?? 'Member').toString()
          : '$first $last'.trim(),
      email: (json['email'] ?? '').toString(),
      phone: json['phone']?.toString(),
      familyRole: json['familyRole']?.toString(),
      isParent: json['isParent'] == true,
      totalRemainingSessions: total,
    );
  }
}

final class CrmFamilyInfo {
  const CrmFamilyInfo({
    required this.hasFamily,
    required this.parentId,
    this.parent,
    this.children = const [],
  });

  final bool hasFamily;
  final String parentId;
  final CrmFamilyMember? parent;
  final List<CrmFamilyMember> children;

  factory CrmFamilyInfo.fromJson(Map<String, dynamic> json) {
    final rawParent = json['parent'];
    final rawChildren = json['children'];
    return CrmFamilyInfo(
      hasFamily: json['hasFamily'] == true,
      parentId: (json['parentId'] ?? '').toString(),
      parent: rawParent is Map<String, dynamic>
          ? CrmFamilyMember.fromJson(rawParent)
          : null,
      children: rawChildren is List
          ? rawChildren
                .whereType<Map<String, dynamic>>()
                .map(CrmFamilyMember.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}
