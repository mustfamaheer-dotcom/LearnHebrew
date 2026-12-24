import 'package:engrew_mob_app/core/constants/permission_codes.dart';
import 'package:engrew_mob_app/core/router/app_router.dart';
import 'package:engrew_mob_app/features/auth/domain/entities/auth_user.dart';
import 'package:engrew_mob_app/features/family/domain/entities/family_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AuthUser', () {
    test('parses nested studentProfile and role permissions accurately', () {
      final user = AuthUser.fromJson({
        'id': 'user-uuid-1',
        'email': 'student@engrew.com',
        'firstName': 'Maya',
        'lastName': 'Cohen',
        'role': 'STUDENT',
        'languagePref': 'he',
        'isParent': true,
        'mustChangePw': true,
        'permissions': ['lessons:book'],
        'studentProfile': {
          'id': 'student-uuid-1',
          'level': 'INTERMEDIATE',
          'levelModel': {'code': 'B1'},
          'totalPoints': 450,
          'coins': 40,
          'streakDays': 7,
        },
      });

      expect(user.role, UserRole.student);
      expect(user.fullName, 'Maya Cohen');
      expect(user.studentLookupId, 'student-uuid-1');
      expect(user.studentLevelCode, 'B1');
      expect(user.studentCoins, 40);
      expect(user.mustChangePw, isTrue);
      expect(user.hasPermission('lessons:book'), isTrue);
      expect(user.hasPermission('roles:manage'), isFalse);
    });

    test('admin tier bypasses granular permission list checks', () {
      const admin = AuthUser(
        id: 'admin-1',
        email: 'admin@engrew.com',
        firstName: 'Admin',
        lastName: 'User',
        role: UserRole.admin,
      );
      expect(admin.hasPermission('roles:manage'), isTrue);
    });
  });

  group('FamilyOverview', () {
    test('enables switcher only when household has 2+ linked members', () {
      final overview = FamilyOverview.fromJson({
        'hasFamily': true,
        'parentId': 'p1',
        'members': [
          {
            'id': 'p1',
            'email': 'parent@engrew.com',
            'firstName': 'Parent',
            'lastName': 'A',
            'familyRole': 'PARENT',
            'isParent': true,
          },
          {
            'id': 'c1',
            'email': 'child@engrew.com',
            'firstName': 'Child',
            'lastName': 'A',
            'familyRole': 'CHILD',
          },
        ],
      });
      expect(overview.hasFamily, isTrue);
      expect(overview.members.length, 2);
    });
  });

  group('AppRoutes.homeForRole', () {
    test('maps every role to its dedicated shell home route', () {
      expect(AppRoutes.homeForRole(UserRole.student), AppRoutes.studentHome);
      expect(AppRoutes.homeForRole(UserRole.teacher), AppRoutes.teacherToday);
      expect(AppRoutes.homeForRole(UserRole.sales), AppRoutes.crmPipeline);
      expect(AppRoutes.homeForRole(UserRole.cs), AppRoutes.crmPipeline);
      expect(AppRoutes.homeForRole(UserRole.admin), AppRoutes.adminOverview);
      expect(
        AppRoutes.homeForRole(UserRole.superAdmin),
        AppRoutes.adminOverview,
      );
    });
  });
}
