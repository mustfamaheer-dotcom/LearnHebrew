import '../../../../core/constants/permission_codes.dart';

/// Authenticated Engrew user mapped cleanly from `/auth/login`, `/auth/me`,
/// `/auth/profile`, and `/students/family/switch/:targetUserId`.
final class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.languagePref = 'en',
    this.avatarUrl,
    this.phone,
    this.isParent = false,
    this.parentId,
    this.familyRole,
    this.mustChangePw = false,
    this.isActive = true,
    this.studentProfileId,
    this.teacherProfileId,
    this.studentLevelCode,
    this.studentTotalPoints = 0,
    this.studentCoins = 0,
    this.studentStreakDays = 0,
    this.permissions = const [],
  });

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final UserRole role;
  final String languagePref;
  final String? avatarUrl;
  final String? phone;
  final bool isParent;
  final String? parentId;
  final String? familyRole;
  final bool mustChangePw;
  final bool isActive;
  final String? studentProfileId;
  final String? teacherProfileId;
  final String? studentLevelCode;
  final int studentTotalPoints;
  final int studentCoins;
  final int studentStreakDays;
  final List<String> permissions;

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? email : combined;
  }

  /// Canonical UUID to use on `/api/v1/students/:id/*` endpoints.
  String get studentLookupId => studentProfileId ?? id;

  bool hasPermission(String code) {
    if (role.isAdminTier) return true;
    return permissions.contains(code);
  }

  AuthUser copyWith({
    String? firstName,
    String? lastName,
    String? languagePref,
    String? avatarUrl,
    bool? mustChangePw,
    List<String>? permissions,
  }) {
    return AuthUser(
      id: id,
      email: email,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      role: role,
      languagePref: languagePref ?? this.languagePref,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      phone: phone,
      isParent: isParent,
      parentId: parentId,
      familyRole: familyRole,
      mustChangePw: mustChangePw ?? this.mustChangePw,
      isActive: isActive,
      studentProfileId: studentProfileId,
      teacherProfileId: teacherProfileId,
      studentLevelCode: studentLevelCode,
      studentTotalPoints: studentTotalPoints,
      studentCoins: studentCoins,
      studentStreakDays: studentStreakDays,
      permissions: permissions ?? this.permissions,
    );
  }

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final student = json['studentProfile'] is Map<String, dynamic>
        ? json['studentProfile'] as Map<String, dynamic>
        : null;
    final teacher = json['teacherProfile'] is Map<String, dynamic>
        ? json['teacherProfile'] as Map<String, dynamic>
        : null;
    final levelModel = student?['levelModel'] is Map<String, dynamic>
        ? student!['levelModel'] as Map<String, dynamic>
        : null;
    final rawPermissions = json['permissions'];

    return AuthUser(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      role: UserRole.fromApi(json['role']?.toString()),
      languagePref: (json['languagePref'] ?? 'en').toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      phone: json['phone']?.toString(),
      isParent: json['isParent'] == true,
      parentId: json['parentId']?.toString(),
      familyRole: json['familyRole']?.toString(),
      mustChangePw: json['mustChangePw'] == true,
      isActive: json['isActive'] != false,
      studentProfileId: student?['id']?.toString(),
      teacherProfileId: teacher?['id']?.toString(),
      studentLevelCode:
          levelModel?['code']?.toString() ?? student?['level']?.toString(),
      studentTotalPoints: (student?['totalPoints'] as num?)?.toInt() ?? 0,
      studentCoins: (student?['coins'] as num?)?.toInt() ?? 0,
      studentStreakDays: (student?['streakDays'] as num?)?.toInt() ?? 0,
      permissions: rawPermissions is List
          ? rawPermissions.map((e) => e.toString()).toList(growable: false)
          : const [],
    );
  }
}

/// Result returned from `POST /api/v1/auth/login`.
final class LoginResult {
  const LoginResult({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AuthUser user;
  final String accessToken;
  final String refreshToken;
}
