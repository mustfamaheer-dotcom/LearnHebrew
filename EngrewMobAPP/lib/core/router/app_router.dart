import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin_command/presentation/screens/admin_ops_screen.dart';
import '../../features/admin_command/presentation/screens/admin_screens.dart';
import '../../features/admin_command/presentation/screens/admin_system_screen.dart';
import '../../features/admin_command/presentation/screens/admin_users_screen.dart';
import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/staff_crm/presentation/screens/crm_payments_screen.dart';
import '../../features/staff_crm/presentation/screens/crm_pipeline_screen.dart';
import '../../features/staff_crm/presentation/screens/crm_students_screen.dart';
import '../../features/staff_crm/presentation/screens/free_trials_crm_screen.dart';
import '../../features/teacher_workspace/presentation/screens/structured_notes_editor_screen.dart';
import '../../features/teacher_workspace/presentation/screens/teacher_screens.dart';
import '../../features/auth/presentation/screens/force_change_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/profile_settings_screen.dart';
import '../../features/auth/presentation/screens/splash_intro_screen.dart';
import '../../features/explore/presentation/screens/foundation_home_screen.dart';
import '../../features/notifications/presentation/screens/notifications_screen.dart';
import '../../features/placement_test/presentation/screens/placement_test_screen.dart';
import '../../features/practice/domain/entities/practice_models.dart';
import '../../features/practice/presentation/screens/flashcard_game_screen.dart';
import '../../features/practice/presentation/screens/interactive_homework_solver_screen.dart';
import '../../features/practice/presentation/screens/matching_game_screen.dart';
import '../../features/practice/presentation/screens/practice_hub_screen.dart';
import '../../features/practice/presentation/screens/quiz_game_screen.dart';
import '../../features/practice/presentation/screens/shorts_feed_screen.dart';
import '../../features/practice/presentation/screens/speed_round_game_screen.dart';
import '../../features/practice/presentation/screens/store_leaderboard_screen.dart';
import '../../features/practice/presentation/screens/word_games_screen.dart';
import '../../features/student_core/presentation/screens/student_booking_screen.dart';
import '../../features/student_core/presentation/screens/student_certificates_screen.dart';
import '../../features/student_core/presentation/screens/student_home_screen.dart';
import '../../features/student_core/presentation/screens/student_lessons_screen.dart';
import '../../features/student_core/presentation/screens/student_level_exams_screen.dart';
import '../../features/student_core/presentation/screens/student_progress_screen.dart';
import '../../features/student_core/presentation/screens/student_recordings_screen.dart';
import '../../features/student_core/presentation/screens/student_wallet_screen.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/adaptive/adaptive_shell_scaffold.dart';
import '../../shared/widgets/phase_placeholder_screen.dart';
import '../constants/permission_codes.dart';

/// Canonical mobile route paths across Guest & all 4 role-adaptive shells.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String explore = '/explore';
  static const String login = '/login';
  static const String placementTest = '/placement-test';
  static const String forceChangePassword = '/auth/force-change-password';

  // Student Shell
  static const String studentHome = '/student/home';
  static const String studentLessons = '/student/lessons';
  static const String studentShorts = '/student/shorts';
  static const String studentPractice = '/student/practice';
  static const String studentHub = '/student/hub';
  static const String studentWallet = '/student/wallet';
  static const String studentBook = '/student/book';
  static const String studentStore = '/student/store';
  static const String studentRecordings = '/student/recordings';
  static const String studentProgress = '/student/progress';
  static const String studentExams = '/student/exams';
  static const String studentCertificates = '/student/certificates';
  static const String gamePlayer = '/student/game';
  static const String quizPlayer = '/student/quiz';
  static const String matchingPlayer = '/student/matching';
  static const String speedRoundPlayer = '/student/speed-round';
  static const String wordAssemblyPlayer = '/student/word-assembly';
  static String homeworkSolve(String id) => '/student/homework/$id/solve';
  static String teacherNotesEdit(String lessonId) =>
      '/teacher/lessons/$lessonId/notes';
  static const String notifications = '/notifications';

  // Teacher Shell
  static const String teacherToday = '/teacher/today';
  static const String teacherCalendar = '/teacher/calendar';
  static const String teacherStudents = '/teacher/students';
  static const String teacherContent = '/teacher/content';
  static const String teacherProfile = '/teacher/profile';

  // Sales / CS CRM Shell
  static const String crmPipeline = '/crm/pipeline';
  static const String crmTrials = '/crm/trials';
  static const String crmStudents = '/crm/students';
  static const String crmPayments = '/crm/payments';
  static const String crmProfile = '/crm/profile';

  // Admin / Super Admin Command Shell
  static const String adminOverview = '/admin/overview';
  static const String adminApprovals = '/admin/approvals';
  static const String adminUsers = '/admin/users';
  static const String adminOps = '/admin/ops';
  static const String adminSystem = '/admin/system';

  static String homeForRole(UserRole role) {
    return switch (role) {
      UserRole.superAdmin || UserRole.admin => adminOverview,
      UserRole.sales || UserRole.cs => crmPipeline,
      UserRole.teacher => teacherToday,
      UserRole.student => studentHome,
    };
  }
}

/// Bridges Riverpod [AuthController] updates into [GoRouter.refreshListenable]
/// without rebuilding the router instance.
final class _AuthRouterRefresh extends ChangeNotifier {
  _AuthRouterRefresh(Ref ref) {
    ref.listen<AuthState>(authControllerProvider, (_, _) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = _AuthRouterRefresh(ref);
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    redirect: (context, state) {
      final introDone = ref.read(introCompletedProvider);
      final authState = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (!introDone) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (authState is AuthInitializing) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (authState is AuthUnauthenticated) {
        final allowedGuest =
            location == AppRoutes.explore ||
            location == AppRoutes.login ||
            location == AppRoutes.placementTest;
        return allowedGuest ? null : AppRoutes.login;
      }

      if (authState is AuthAuthenticated) {
        final user = authState.user;
        if (location == AppRoutes.splash ||
            location == AppRoutes.login ||
            location == AppRoutes.explore) {
          return AppRoutes.homeForRole(user.role);
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, _) => const SplashIntroScreen(),
      ),
      GoRoute(
        path: AppRoutes.explore,
        builder: (_, _) => const FoundationHomeScreen(),
      ),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.placementTest,
        builder: (_, _) => const PlacementTestScreen(),
      ),
      GoRoute(
        path: AppRoutes.forceChangePassword,
        builder: (_, _) => const ForceChangePasswordScreen(),
      ),

      GoRoute(
        path: AppRoutes.studentWallet,
        builder: (_, _) => const StudentWalletScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentBook,
        builder: (_, _) => const StudentBookingScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentStore,
        builder: (_, _) => const StoreLeaderboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentRecordings,
        builder: (_, _) => const StudentRecordingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentProgress,
        builder: (_, _) => const StudentProgressScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentExams,
        builder: (_, _) => const StudentLevelExamsScreen(),
      ),
      GoRoute(
        path: AppRoutes.studentCertificates,
        builder: (_, _) => const StudentCertificatesScreen(),
      ),
      GoRoute(
        path: AppRoutes.gamePlayer,
        builder: (_, state) {
          final game = state.extra! as GameItem;
          return FlashcardGameScreen(game: game);
        },
      ),
      GoRoute(
        path: AppRoutes.quizPlayer,
        builder: (_, state) {
          final game = state.extra! as GameItem;
          return QuizGameScreen(game: game);
        },
      ),
      GoRoute(
        path: AppRoutes.matchingPlayer,
        builder: (_, state) {
          final game = state.extra! as GameItem;
          return MatchingGameScreen(game: game);
        },
      ),
      GoRoute(
        path: AppRoutes.speedRoundPlayer,
        builder: (_, state) {
          final game = state.extra! as GameItem;
          return SpeedRoundGameScreen(game: game);
        },
      ),
      GoRoute(
        path: AppRoutes.wordAssemblyPlayer,
        builder: (_, state) {
          final game = state.extra! as GameItem;
          return WordAssemblyGameScreen(game: game);
        },
      ),
      GoRoute(
        path: '/teacher/lessons/:lessonId/notes',
        builder: (_, state) => StructuredNotesEditorScreen(
          lessonId: state.pathParameters['lessonId']!,
        ),
      ),
      GoRoute(
        path: '/student/homework/:id/solve',
        builder: (_, state) => InteractiveHomeworkSolverScreen(
          homeworkId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.crmProfile,
        builder: (_, _) => const ProfileSettingsScreen(),
      ),
      // 1. Student & Family 5-Tab Shell
      StatefulShellRoute.indexedStack(
        builder: (context, _, shell) {
          final l10n = AppLocalizations.of(context);
          return AdaptiveShellScaffold(
            currentIndex: shell.currentIndex,
            onSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              ShellDestination(
                label: l10n.navHome,
                icon: Icons.home_outlined,
                selectedIcon: Icons.home_rounded,
              ),
              ShellDestination(
                label: l10n.navLessons,
                icon: Icons.calendar_today_outlined,
                selectedIcon: Icons.calendar_today_rounded,
              ),
              ShellDestination(
                label: l10n.navShorts,
                icon: Icons.play_circle_outline_rounded,
                selectedIcon: Icons.play_circle_rounded,
              ),
              ShellDestination(
                label: l10n.navPractice,
                icon: Icons.extension_outlined,
                selectedIcon: Icons.extension_rounded,
              ),
              ShellDestination(
                label: l10n.navHub,
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
              ),
            ],
            body: shell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentHome,
                builder: (_, _) => const StudentHomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentLessons,
                builder: (_, _) => const StudentLessonsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentShorts,
                builder: (_, _) => const ShortsFeedScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentPractice,
                builder: (_, _) => const PracticeHubScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.studentHub,
                builder: (_, _) => const ProfileSettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // 2. Teacher 5-Tab Shell
      StatefulShellRoute.indexedStack(
        builder: (context, _, shell) {
          final l10n = AppLocalizations.of(context);
          return AdaptiveShellScaffold(
            currentIndex: shell.currentIndex,
            onSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              ShellDestination(
                label: l10n.navToday,
                icon: Icons.today_outlined,
                selectedIcon: Icons.today_rounded,
              ),
              ShellDestination(
                label: l10n.navCalendar,
                icon: Icons.date_range_outlined,
                selectedIcon: Icons.date_range_rounded,
              ),
              ShellDestination(
                label: l10n.navStudents,
                icon: Icons.groups_outlined,
                selectedIcon: Icons.groups_rounded,
              ),
              ShellDestination(
                label: l10n.navContent,
                icon: Icons.menu_book_outlined,
                selectedIcon: Icons.menu_book_rounded,
              ),
              ShellDestination(
                label: l10n.navProfile,
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
              ),
            ],
            body: shell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.teacherToday,
                builder: (_, _) => const TeacherTodayScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.teacherCalendar,
                builder: (_, _) => const TeacherCalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.teacherStudents,
                builder: (_, _) => const TeacherStudentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.teacherContent,
                builder: (ctx, _) => PhasePlaceholderScreen(
                  title: AppLocalizations.of(ctx).navContent,
                  icon: Icons.menu_book_rounded,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.teacherProfile,
                builder: (_, _) => const ProfileSettingsScreen(),
              ),
            ],
          ),
        ],
      ),

      // 3. Sales / CS 4-Tab CRM Shell
      StatefulShellRoute.indexedStack(
        builder: (context, _, shell) {
          final l10n = AppLocalizations.of(context);
          return AdaptiveShellScaffold(
            currentIndex: shell.currentIndex,
            onSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              ShellDestination(
                label: l10n.navPipeline,
                icon: Icons.analytics_outlined,
                selectedIcon: Icons.analytics_rounded,
              ),
              ShellDestination(
                label: l10n.navTrials,
                icon: Icons.event_available_outlined,
                selectedIcon: Icons.event_available_rounded,
              ),
              ShellDestination(
                label: l10n.navStudents,
                icon: Icons.groups_outlined,
                selectedIcon: Icons.groups_rounded,
              ),
              ShellDestination(
                label: l10n.navPayments,
                icon: Icons.receipt_long_outlined,
                selectedIcon: Icons.receipt_long_rounded,
              ),
            ],
            body: shell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.crmPipeline,
                builder: (_, _) => const CrmPipelineScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.crmTrials,
                builder: (_, _) => const FreeTrialsCrmScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.crmStudents,
                builder: (_, _) => const CrmStudentsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.crmPayments,
                builder: (_, _) => const CrmPaymentsScreen(),
              ),
            ],
          ),
        ],
      ),

      // 4. Admin / Super Admin 5-Tab Command Shell
      StatefulShellRoute.indexedStack(
        builder: (context, _, shell) {
          final l10n = AppLocalizations.of(context);
          return AdaptiveShellScaffold(
            currentIndex: shell.currentIndex,
            onSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: [
              ShellDestination(
                label: l10n.navOverview,
                icon: Icons.dashboard_outlined,
                selectedIcon: Icons.dashboard_rounded,
              ),
              ShellDestination(
                label: l10n.navApprovals,
                icon: Icons.verified_outlined,
                selectedIcon: Icons.verified_rounded,
              ),
              ShellDestination(
                label: l10n.navUsers,
                icon: Icons.manage_accounts_outlined,
                selectedIcon: Icons.manage_accounts_rounded,
              ),
              ShellDestination(
                label: l10n.navOps,
                icon: Icons.tune_outlined,
                selectedIcon: Icons.tune_rounded,
              ),
              ShellDestination(
                label: l10n.navSystem,
                icon: Icons.admin_panel_settings_outlined,
                selectedIcon: Icons.admin_panel_settings_rounded,
              ),
            ],
            body: shell,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminOverview,
                builder: (_, _) => const AdminOverviewScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminApprovals,
                builder: (_, _) => const AdminApprovalsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminUsers,
                builder: (_, _) => const AdminUsersScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminOps,
                builder: (_, _) => const AdminOpsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.adminSystem,
                builder: (_, _) => const AdminSystemScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
