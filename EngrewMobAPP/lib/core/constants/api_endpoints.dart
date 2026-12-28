/// Canonical `/api/v1` endpoint paths verified against
/// `docs/Mobile APP plan/03_BACKEND_API_ANALYSIS.md`.
///
/// Never invent unverified endpoints here; mark additive Phase 3 endpoints
/// explicitly (e.g. `BE-06` device push tokens, `BE-07` account deletion).
abstract final class ApiEndpoints {
  // Health
  static const String health = '/health';

  // Auth
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String changePassword = '/auth/change-password';
  static const String profile = '/auth/profile';
  static const String me = '/auth/me';

  // Users & Family
  static const String users = '/users';
  static String userById(String id) => '/users/$id';
  static String userNotificationPreferences(String id) =>
      '/users/$id/notification-preferences';
  static const String myNotificationPreferences =
      '/users/me/notification-preferences';
  static String userFamily(String id) => '/users/$id/family';
  static String userChildren(String id) => '/users/$id/children';
  static String userLinkFamily(String id) => '/users/$id/link-family';
  static String userUnlinkFamily(String id) => '/users/$id/unlink-family';
  static String userProfile(String id) => '/users/$id/profile';
  static String userBonusLesson(String id) => '/users/$id/bonus-lesson';
  static String userResetPassword(String id) => '/users/$id/reset-password';

  // Students (NOTE: `:id` must ALWAYS be a valid UUID, never `'me'`!)
  static const String familyProfiles = '/students/family/profiles';
  static String familySwitch(String targetUserId) =>
      '/students/family/switch/$targetUserId';
  static const String students = '/students';
  static String studentById(String id) => '/students/$id';
  static String studentDashboard(String id) => '/students/$id/dashboard';
  static String studentProgress(String id) => '/students/$id/progress';
  static String studentCertificates(String id) => '/students/$id/certificates';
  static String studentLessons(String id) => '/students/$id/lessons';
  static String studentPackages(String id) => '/students/$id/packages';
  static String studentPoints(String id) => '/students/$id/points';
  static String studentHomework(String id) => '/students/$id/homework';
  static String studentTransactions(String id) => '/students/$id/transactions';
  static String studentLevel(String id) => '/students/$id/level';

  // Teachers
  static const String teachers = '/teachers';
  static String teacherById(String id) => '/teachers/$id';
  static String teacherSlots(String id) => '/teachers/$id/slots';
  static String teacherSlotsBatch(String id) => '/teachers/$id/slots/batch';
  static String teacherSlotsCopyDay(String id) =>
      '/teachers/$id/slots/copy-day';
  static String teacherSlotsByDay(String id, int dayOfWeek) =>
      '/teachers/$id/slots/day/$dayOfWeek';
  static String teacherSlotById(String id, String slotId) =>
      '/teachers/$id/slots/$slotId';
  static String teacherCalendar(String id) => '/teachers/$id/calendar';
  static String teacherZoomLink(String id) => '/teachers/$id/zoom-link';
  static String teacherStudents(String id) => '/teachers/$id/students';

  // Packages & Coupons
  static const String packages = '/packages';
  static String packageById(String id) => '/packages/$id';
  static String assignPackage(String id) => '/packages/$id/assign';
  static const String validateCoupon = '/packages/validate-coupon';
  static const String grantCredits = '/packages/grant-credits';
  static const String couponsAll = '/packages/coupons/all';
  static const String coupons = '/packages/coupons';
  static String couponById(String id) => '/packages/coupons/$id';

  // Payments
  static const String payments = '/payments';
  static const String paymentsMySubmission = '/payments/my-submission';
  static const String paymentsUpload = '/payments/upload';
  static String approvePayment(String id) => '/payments/$id/approve';
  static String rejectPayment(String id) => '/payments/$id/reject';

  // Lessons
  static const String lessons = '/lessons';
  static const String lessonsRegular = '/lessons/regular';
  static String lessonById(String id) => '/lessons/$id';
  static String rescheduleLesson(String id) => '/lessons/$id/reschedule';
  static String completeLesson(String id) => '/lessons/$id/complete';
  static String lessonAttendance(String id) => '/lessons/$id/attendance';
  static String lessonRecording(String id) => '/lessons/$id/recording';

  // Recorded Sessions
  static const String recordedSessions = '/recorded-sessions';
  static String recordedSessionById(String id) => '/recorded-sessions/$id';

  // Homework
  static const String homework = '/homework';
  static const String homeworkAssignableStudents =
      '/homework/assignable-students';
  static const String homeworkTemplates = '/homework/templates';
  static String homeworkTemplateById(String id) => '/homework/templates/$id';
  static const String homeworkCatalog = '/homework/catalog';
  static const String homeworkAssignTemplate = '/homework/assign-template';
  static String homeworkSolve(String id) => '/homework/$id/solve';
  static String homeworkSubmitInteractive(String id) =>
      '/homework/$id/submit-interactive';
  static String homeworkSubmit(String id) => '/homework/$id/submit';
  static String homeworkReview(String id) => '/homework/$id/review';

  // Shorts
  static const String shorts = '/shorts';
  static String shortById(String id) => '/shorts/$id';
  static String shortInteract(String id) => '/shorts/$id/interact';
  static String shortView(String id) => '/shorts/$id/view';
  static const String shortsAdminAll = '/shorts/admin/all';
  static const String shortsAdminReorder = '/shorts/admin/reorder';

  // Games & Leaderboard
  static const String games = '/games';
  static String gameById(String id) => '/games/$id';
  static String gameAccess(String id) => '/games/$id/access';
  static String gameUnlock(String id) => '/games/$id/unlock';
  static String gamePlay(String id) => '/games/$id/play';
  static const String leaderboard = '/games/leaderboard';
  static const String resetSeason = '/games/leaderboard/reset-season';

  // Store & Coins
  static const String storeItems = '/store/items';
  static String storeItemById(String id) => '/store/items/$id';
  static const String myCoins = '/store/my-coins';
  static const String myInventory = '/store/my-inventory';
  static const String redeemStoreItem = '/store/redeem';
  static const String equipStoreItem = '/store/equip';
  static const String grantCoins = '/store/grant-coins';
  static const String storeTransactions = '/store/transactions';
  static String storeTransactionsByStudent(String studentId) =>
      '/store/transactions/$studentId';

  // Level Exams
  static const String levelExams = '/level-exams';
  static String levelExamById(String id) => '/level-exams/$id';
  static String openLevelExam(String examId, String studentId) =>
      '/level-exams/$examId/open/$studentId';
  static const String myLevelExams = '/level-exams/my-exams';
  static String submitLevelExam(String id) => '/level-exams/$id/submit';
  static String resetLevelExam(String id) => '/level-exams/$id/reset';

  // Placement Test
  static const String placementAssessments = '/placement-test/assessments';
  static const String placementConfig = '/placement-test/config';
  static const String placementAdminAssessments =
      '/placement-test/admin/assessments';
  static String placementAdminAssessmentById(String id) =>
      '/placement-test/admin/assessments/$id';
  static const String placementQuestions = '/placement-test/questions';
  static const String placementCheckEligibility =
      '/placement-test/check-eligibility';
  static const String placementCheckAnswer = '/placement-test/check-answer';
  static const String placementSubmit = '/placement-test/submit';
  static const String placementSubmissions = '/placement-test/submissions';
  static String placementSubmissionAllowRetake(String id) =>
      '/placement-test/submissions/$id/allow-retake';
  static String placementSubmissionConvert(String id) =>
      '/placement-test/submissions/$id/convert-to-student';

  // Free Trials
  static const String freeTrials = '/free-trials';
  static String freeTrialById(String id) => '/free-trials/$id';
  static String freeTrialStatus(String id) => '/free-trials/$id/status';
  static String freeTrialConvert(String id) => '/free-trials/$id/convert';

  // Feedback, Surveys & Review Links
  static const String feedbackLessons = '/feedback/lessons';
  static String feedbackLessonById(String lessonId) =>
      '/feedback/lesson/$lessonId';
  static const String feedbackSurveys = '/feedback/surveys';
  static String feedbackSurveyByTeacher(String teacherId) =>
      '/feedback/survey/$teacherId';
  static String feedbackSurveyById(String id) => '/feedback/survey/$id';
  static const String feedbackAnalytics = '/feedback/analytics';
  static const String reviewLinks = '/review-links';
  static String reviewLinkById(String id) => '/review-links/$id';
  static String reviewLinkRedeem(String token) => '/review-links/redeem/$token';
  static String reviewLinkSubmit(String token) => '/review-links/submit/$token';

  // Notifications
  static const String notifications = '/notifications';
  static const String notificationsStream = '/notifications/stream';
  static const String notificationsUnreadCount = '/notifications/unread-count';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';
  static const String notificationsClearRead = '/notifications/clear/read';
  static String notificationById(String id) => '/notifications/$id';
  static const String notificationsBroadcast = '/notifications/broadcast';
  static const String notificationsAdminStats = '/notifications/admin/stats';
  static const String notificationsAdminAll = '/notifications/admin/all';
  static const String notificationsTriggerReminders =
      '/notifications/reminders/trigger-check';

  // Enterprise Config, Analytics & Logs
  static const String analyticsOverview = '/analytics/overview';
  static const String settingsLandingPage = '/settings/landing-page';
  static const String settingsSessionPricing = '/settings/session-pricing';
  static const String settingsNotificationConfig =
      '/settings/notification-config';
  static const String settingsCurrency = '/settings/currency';
  static const String settingsTeacherVideos = '/settings/teacher-videos';
  static String settingsTeacherVideoById(String id) =>
      '/settings/teacher-videos/$id';
  static const String settingsLegalPages = '/settings/legal-pages';
  static const String levels = '/levels';
  static String levelById(String id) => '/levels/$id';
  static const String languages = '/languages';
  static String languageById(String id) => '/languages/$id';
  static String languageToggle(String id) => '/languages/$id/toggle';
  static const String sessionTypes = '/session-types';
  static String sessionTypeById(String id) => '/session-types/$id';
  static const String roles = '/roles';
  static String roleById(String id) => '/roles/$id';
  static String rolePermissions(String id) => '/roles/$id/permissions';
  static const String rolesMyPermissions = '/roles/my-permissions';
  static const String rolesMatrix = '/roles/matrix';
  static const String pointRules = '/point-rules';
  static String pointRuleById(String id) => '/point-rules/$id';
  static const String systemLogs = '/system-logs';
  static const String systemLogsStats = '/system-logs/stats';
  static const String systemLogsExport = '/system-logs/export';
  static const String systemLogsMaintenance = '/system-logs/maintenance';
  static const String systemLogsPurge = '/system-logs/purge';
}
