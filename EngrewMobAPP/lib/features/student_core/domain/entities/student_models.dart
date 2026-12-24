/// Core Student domain models mapped cleanly from the verified backend
/// responses of `/students/:id/dashboard`, `/students/:id/lessons`,
/// `/students/:id/transactions`, and `/teachers`.
final class SessionBalanceItem {
  const SessionBalanceItem({
    required this.sessionTypeId,
    required this.durationMinutes,
    required this.labelEn,
    required this.labelHe,
    required this.balance,
    this.expiresAt,
  });

  final String sessionTypeId;
  final int durationMinutes;
  final String labelEn;
  final String labelHe;
  final int balance;
  final DateTime? expiresAt;

  String labelForLocale(String languageCode) =>
      languageCode == 'he' && labelHe.isNotEmpty ? labelHe : labelEn;

  factory SessionBalanceItem.fromJson(Map<String, dynamic> json) {
    final type = json['sessionType'] is Map<String, dynamic>
        ? json['sessionType'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final duration = (type['durationMinutes'] as num?)?.toInt() ?? 25;
    return SessionBalanceItem(
      sessionTypeId: (json['sessionTypeId'] ?? type['id'] ?? '').toString(),
      durationMinutes: duration,
      labelEn: (type['labelEn'] ?? '$duration min').toString(),
      labelHe: (type['labelHe'] ?? '$duration דק׳').toString(),
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      expiresAt: json['expiresAt'] is String
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
    );
  }
}

final class LessonSummary {
  const LessonSummary({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.scheduledAt,
    required this.durationMinutes,
    required this.status,
    this.teacherAvatarUrl,
    this.zoomLink,
    this.recordingUrl,
    this.teacherNotes,
  });

  final String id;
  final String teacherId;
  final String teacherName;
  final String? teacherAvatarUrl;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String status;
  final String? zoomLink;
  final String? recordingUrl;
  final String? teacherNotes;

  factory LessonSummary.fromJson(Map<String, dynamic> json) {
    final teacher = json['teacher'] is Map<String, dynamic>
        ? json['teacher'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final teacherUser = teacher['user'] is Map<String, dynamic>
        ? teacher['user'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final name =
        '${teacherUser['firstName'] ?? ''} ${teacherUser['lastName'] ?? ''}'
            .trim();

    return LessonSummary(
      id: (json['id'] ?? '').toString(),
      teacherId: (json['teacherId'] ?? teacher['id'] ?? '').toString(),
      teacherName: name.isEmpty ? 'Instructor' : name,
      teacherAvatarUrl: teacherUser['avatarUrl']?.toString(),
      scheduledAt:
          DateTime.tryParse((json['scheduledAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 25,
      status: (json['status'] ?? 'SCHEDULED').toString(),
      zoomLink: json['zoomLink']?.toString(),
      recordingUrl: json['recordingUrl']?.toString(),
      teacherNotes: json['teacherNotes']?.toString(),
    );
  }
}

final class HomeworkSummary {
  const HomeworkSummary({
    required this.id,
    required this.title,
    required this.status,
    this.dueDate,
    this.score,
    this.percentage,
  });

  final String id;
  final String title;
  final String status;
  final DateTime? dueDate;
  final int? score;
  final double? percentage;

  bool get isPending => status == 'PENDING';

  factory HomeworkSummary.fromJson(Map<String, dynamic> json) {
    final template = json['template'] is Map<String, dynamic>
        ? json['template'] as Map<String, dynamic>
        : null;
    return HomeworkSummary(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? template?['title'] ?? 'Homework').toString(),
      status: (json['status'] ?? 'PENDING').toString(),
      dueDate: json['dueDate'] is String
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      score: (json['score'] as num?)?.toInt(),
      percentage: (json['percentage'] as num?)?.toDouble(),
    );
  }
}

final class StudentDashboardData {
  const StudentDashboardData({
    required this.totalPoints,
    required this.coins,
    required this.streakDays,
    required this.upcomingLessons,
    required this.recentHomework,
    required this.sessionBalances,
    this.levelCode,
    this.fromCache = false,
  });

  final int totalPoints;
  final int coins;
  final int streakDays;
  final String? levelCode;
  final List<LessonSummary> upcomingLessons;
  final List<HomeworkSummary> recentHomework;
  final List<SessionBalanceItem> sessionBalances;
  final bool fromCache;

  LessonSummary? get nextLesson =>
      upcomingLessons.isNotEmpty ? upcomingLessons.first : null;

  List<HomeworkSummary> get pendingHomework =>
      recentHomework.where((h) => h.isPending).toList(growable: false);

  factory StudentDashboardData.fromJson(
    Map<String, dynamic> json, {
    bool fromCache = false,
  }) {
    final student = json['student'] is Map<String, dynamic>
        ? json['student'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final levelModel = student['levelModel'] is Map<String, dynamic>
        ? student['levelModel'] as Map<String, dynamic>
        : null;

    final rawUpcoming = json['upcomingLessons'];
    final rawHomework = json['recentHomework'];
    final rawBalances = json['sessionBalances'];

    return StudentDashboardData(
      totalPoints: (student['totalPoints'] as num?)?.toInt() ?? 0,
      coins: (student['coins'] as num?)?.toInt() ?? 0,
      streakDays: (student['streakDays'] as num?)?.toInt() ?? 0,
      levelCode:
          levelModel?['code']?.toString() ?? student['level']?.toString(),
      upcomingLessons: rawUpcoming is List
          ? rawUpcoming
                .whereType<Map<String, dynamic>>()
                .map(LessonSummary.fromJson)
                .toList(growable: false)
          : const [],
      recentHomework: rawHomework is List
          ? rawHomework
                .whereType<Map<String, dynamic>>()
                .map(HomeworkSummary.fromJson)
                .toList(growable: false)
          : const [],
      sessionBalances: rawBalances is List
          ? rawBalances
                .whereType<Map<String, dynamic>>()
                .map(SessionBalanceItem.fromJson)
                .toList(growable: false)
          : const [],
      fromCache: fromCache,
    );
  }
}

final class WalletTransactionItem {
  const WalletTransactionItem({
    required this.id,
    required this.title,
    required this.type,
    required this.deltaLabel,
    required this.isCredit,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String type;
  final String deltaLabel;
  final bool isCredit;
  final DateTime createdAt;

  factory WalletTransactionItem.fromJson(Map<String, dynamic> json) {
    final delta = (json['delta'] ?? json['amount'] ?? 0) as num;
    final positive = delta >= 0;
    final isSession = json.containsKey('delta');
    return WalletTransactionItem(
      id: (json['id'] ?? '').toString(),
      title: (json['description'] ?? json['reason'] ?? json['type'] ?? 'Entry')
          .toString(),
      type: (json['reason'] ?? json['type'] ?? 'TRANSACTION').toString(),
      deltaLabel: isSession
          ? '${positive ? '+' : ''}${delta.toInt()} lesson'
          : '${positive ? '+' : ''}${delta.toStringAsFixed(2)}',
      isCredit: positive,
      createdAt:
          DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now().toUtc(),
    );
  }
}

final class WalletOverview {
  const WalletOverview({
    required this.deposited,
    required this.spent,
    required this.refunded,
    required this.transactions,
  });

  final num deposited;
  final num spent;
  final num refunded;
  final List<WalletTransactionItem> transactions;

  factory WalletOverview.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawTx = json['transactions'];
    return WalletOverview(
      deposited: (summary['totalDeposited'] as num?) ?? 0,
      spent: (summary['totalSpent'] as num?) ?? 0,
      refunded: (summary['totalRefunded'] as num?) ?? 0,
      transactions: rawTx is List
          ? rawTx
                .whereType<Map<String, dynamic>>()
                .map(WalletTransactionItem.fromJson)
                .toList(growable: false)
          : const [],
    );
  }
}

final class TeacherOpenSlot {
  const TeacherOpenSlot({
    required this.id,
    required this.teacherId,
    required this.teacherName,
    required this.startTime,
    required this.dayOfWeek,
    this.date,
    this.teacherAvatarUrl,
  });

  final String id;
  final String teacherId;
  final String teacherName;
  final String? teacherAvatarUrl;
  final String startTime;
  final int dayOfWeek;
  final DateTime? date;
}
