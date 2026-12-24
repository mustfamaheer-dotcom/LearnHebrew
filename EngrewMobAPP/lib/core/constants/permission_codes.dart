/// Canonical system roles matching Prisma `enum Role`.
enum UserRole {
  superAdmin('SUPER_ADMIN'),
  admin('ADMIN'),
  sales('SALES'),
  cs('CS'),
  teacher('TEACHER'),
  student('STUDENT');

  const UserRole(this.apiValue);
  final String apiValue;

  static UserRole fromApi(String? value) {
    return switch (value?.toUpperCase()) {
      'SUPER_ADMIN' => UserRole.superAdmin,
      'ADMIN' => UserRole.admin,
      'SALES' => UserRole.sales,
      'CS' => UserRole.cs,
      'TEACHER' => UserRole.teacher,
      _ => UserRole.student,
    };
  }

  bool get isAdminTier => this == UserRole.superAdmin || this == UserRole.admin;
  bool get isCrmTier => this == UserRole.sales || this == UserRole.cs;
}

/// Core RBAC permission code constants (UI gating only; backend always
/// remains authoritative).
abstract final class PermissionCodes {
  static const String usersView = 'users:view';
  static const String usersCreate = 'users:create';
  static const String usersEdit = 'users:edit';
  static const String usersDelete = 'users:delete';
  static const String usersResetPassword = 'users:reset_password';

  static const String studentsAdjustBalance = 'students:adjust_balance';
  static const String packagesCreate = 'packages:create';
  static const String packagesEdit = 'packages:edit';
  static const String rolesManage = 'roles:manage';
  static const String auditViewLogs = 'audit:view_logs';
  static const String remindersTriggerEngine = 'reminders:trigger_engine';

  // Router-enforced permissions flagged in BE-05 for seeding parity
  static const String homeworkViewBank = 'homework:view_bank';
  static const String homeworkManageBank = 'homework:manage_bank';
  static const String homeworkAssign = 'homework:assign';

  static const String freeTrialsView = 'free_trials:view';
  static const String freeTrialsCreate = 'free_trials:create';
  static const String freeTrialsManage = 'free_trials:manage';
  static const String freeTrialsConvert = 'free_trials:convert';

  static const String placementViewSubmissions =
      'placement_test:view_submissions';
  static const String placementManageAssessments =
      'placement_test:manage_assessments';
  static const String placementAllowRetake = 'placement_test:allow_retake';
  static const String placementConvertStudent =
      'placement_test:convert_student';

  static const String shortsView = 'shorts:view';
  static const String shortsManage = 'shorts:manage';
}
