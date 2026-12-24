import '../../../auth/domain/entities/auth_user.dart';

/// Represents a linked Parent / Child / Spouse profile inside a household.
final class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    this.familyRole,
    this.avatarUrl,
    this.levelCode,
    this.isParent = false,
  });

  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String? familyRole;
  final String? avatarUrl;
  final String? levelCode;
  final bool isParent;

  String get fullName {
    final combined = '$firstName $lastName'.trim();
    return combined.isEmpty ? email : combined;
  }

  factory FamilyMember.fromJson(Map<String, dynamic> json) {
    final student = json['studentProfile'] is Map<String, dynamic>
        ? json['studentProfile'] as Map<String, dynamic>
        : null;
    final levelModel = student?['levelModel'] is Map<String, dynamic>
        ? student!['levelModel'] as Map<String, dynamic>
        : null;

    return FamilyMember(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      firstName: (json['firstName'] ?? '').toString(),
      lastName: (json['lastName'] ?? '').toString(),
      familyRole: json['familyRole']?.toString(),
      avatarUrl: json['avatarUrl']?.toString(),
      levelCode:
          levelModel?['code']?.toString() ?? student?['level']?.toString(),
      isParent: json['isParent'] == true,
    );
  }
}

final class FamilyOverview {
  const FamilyOverview({
    required this.hasFamily,
    this.parentId,
    this.members = const [],
  });

  final bool hasFamily;
  final String? parentId;
  final List<FamilyMember> members;

  static const FamilyOverview empty = FamilyOverview(hasFamily: false);

  factory FamilyOverview.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'];
    final members = rawMembers is List
        ? rawMembers
              .whereType<Map<String, dynamic>>()
              .map(FamilyMember.fromJson)
              .toList(growable: false)
        : const <FamilyMember>[];
    return FamilyOverview(
      hasFamily: json['hasFamily'] == true && members.length > 1,
      parentId: json['parentId']?.toString(),
      members: members,
    );
  }
}

final class SwitchFamilyResult {
  const SwitchFamilyResult({
    required this.token,
    required this.user,
    this.refreshToken,
  });

  final String token;
  final String? refreshToken;
  final AuthUser user;
}
