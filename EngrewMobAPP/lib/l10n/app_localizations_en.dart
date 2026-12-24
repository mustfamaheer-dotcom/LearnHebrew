// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Engrew';

  @override
  String get appSubtitle => '1-on-1 Live Language Academy';

  @override
  String get phaseOneBadge => 'Phase 1 Foundation Ready';

  @override
  String get welcomeHeading => 'Master Languages Live with Certified Teachers';

  @override
  String get welcomeBody =>
      'Private 1-on-1 sessions anchored to Israel Time (IST/IDT) with interactive homework, games, and structured Nikud notes.';

  @override
  String get israelTimeLabel => 'Israel Time';

  @override
  String get yourLocalTimeLabel => 'Your Local Time';

  @override
  String get onlineStatus => 'Online';

  @override
  String get offlineStatus => 'Offline Mode';

  @override
  String get languageLabel => 'Language';

  @override
  String get themeLabel => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get retry => 'Try Again';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get loading => 'Loading…';

  @override
  String get foundationCardsTitle => 'Phase 1 Core Systems';

  @override
  String get coreNetworking => 'Networking & Serialized Auth';

  @override
  String get coreNetworkingDesc =>
      'Dio client, queued 401 refresh, normalized error parser';

  @override
  String get coreStorage => 'Secure Storage & Drift SQLite';

  @override
  String get coreStorageDesc =>
      'Keychain/Keystore tokens, offline cache & sync outbox';

  @override
  String get coreTimezone => 'Asia/Jerusalem Timezone Engine';

  @override
  String get coreTimezoneDesc => 'DST-accurate 12h slot math across timezones';

  @override
  String get coreDesignSystem => '2027 Adaptive Design System';

  @override
  String get coreDesignSystemDesc =>
      'iOS Liquid Glass & Android Material 3 Expressive';

  @override
  String get signIn => 'Sign In';

  @override
  String get signOut => 'Sign Out';

  @override
  String get signOutConfirmTitle => 'Sign Out?';

  @override
  String get signOutConfirmBody =>
      'Your local offline cache for this session will be cleared securely.';

  @override
  String get emailLabel => 'Email Address';

  @override
  String get passwordLabel => 'Password';

  @override
  String get loginTitle => 'Welcome Back';

  @override
  String get loginSubtitle =>
      'Sign in to access your Engrew classroom and progress.';

  @override
  String get invalidEmail => 'Please enter a valid email address.';

  @override
  String get passwordRequired => 'Please enter your password.';

  @override
  String remainingAttempts(int count) {
    return '$count attempts remaining before 15-minute lockout.';
  }

  @override
  String get accountLockedTitle => 'Account Temporarily Locked';

  @override
  String accountLockedSubtitle(String time) {
    return 'Too many failed attempts. Try again in $time.';
  }

  @override
  String get forceChangePwTitle => 'Update Your Password';

  @override
  String get forceChangePwSubtitle =>
      'For your security, please set a new personal password before entering the academy.';

  @override
  String get currentPasswordLabel => 'Current / Temporary Password';

  @override
  String get newPasswordLabel => 'New Password (min 8 chars)';

  @override
  String get confirmPasswordLabel => 'Confirm New Password';

  @override
  String get passwordTooShort => 'Password must be at least 8 characters.';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get saveAndContinue => 'Save & Enter Academy';

  @override
  String get passwordChangedSuccess => 'Password updated successfully.';

  @override
  String get profileTitle => 'Profile & Settings';

  @override
  String get firstNameLabel => 'First Name';

  @override
  String get lastNameLabel => 'Last Name';

  @override
  String get profileUpdated => 'Profile updated successfully.';

  @override
  String get changePassword => 'Change Password';

  @override
  String get familyAccountsTitle => 'Family Profiles';

  @override
  String get switchProfileHint => 'Switch instantly between linked learners';

  @override
  String get activeBadge => 'Active';

  @override
  String get navHome => 'Home';

  @override
  String get navLessons => 'Lessons';

  @override
  String get navShorts => 'Shorts';

  @override
  String get navPractice => 'Practice';

  @override
  String get navHub => 'Hub';

  @override
  String get navToday => 'Today';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navStudents => 'Students';

  @override
  String get navContent => 'Content';

  @override
  String get navProfile => 'Profile';

  @override
  String get navPipeline => 'Pipeline';

  @override
  String get navTrials => 'Trials';

  @override
  String get navPayments => 'Payments';

  @override
  String get navOverview => 'Overview';

  @override
  String get navApprovals => 'Approvals';

  @override
  String get navUsers => 'Users';

  @override
  String get navOps => 'Ops';

  @override
  String get navSystem => 'System';

  @override
  String get backToExplore => 'Back to Explore';

  @override
  String get comingInNextPhase =>
      'Full module arrives in the next build phase.';

  @override
  String get sessionExpiredNotice =>
      'Your session expired. Please sign in again.';

  @override
  String helloName(String name) {
    return 'Hello, $name';
  }

  @override
  String get nextLessonTitle => 'Next Live Lesson';

  @override
  String get noUpcomingLesson => 'No upcoming lesson scheduled yet.';

  @override
  String get bookLesson => 'Book Lesson';

  @override
  String get joinZoomClass => 'Join Zoom Class';

  @override
  String startsIn(String time) {
    return 'Starts in $time';
  }

  @override
  String get sessionBalancesTitle => 'Session Credits';

  @override
  String get pendingHomeworkTitle => 'Pending Homework';

  @override
  String get noPendingHomework => 'You\'re all caught up on homework!';

  @override
  String get walletTitle => 'Wallet & Receipts';

  @override
  String creditsLeft(int count) {
    return '$count left';
  }

  @override
  String get coinsLabel => 'Coins';

  @override
  String get xpLabel => 'XP';

  @override
  String get streakLabel => 'Streak';

  @override
  String get tabUpcoming => 'Upcoming';

  @override
  String get tabCompleted => 'Completed';

  @override
  String get tabCancelled => 'Cancelled';

  @override
  String get cancelLesson => 'Cancel';

  @override
  String get cancelLessonConfirmTitle => 'Cancel Lesson?';

  @override
  String get cancelLessonConfirmBody =>
      'This lesson will be cancelled and +1 session credit will be refunded to your balance.';

  @override
  String get lessonCancelledRefunded =>
      'Lesson cancelled. +1 session credit refunded.';

  @override
  String get noLessonsInTab => 'No lessons found in this tab.';

  @override
  String get bookingWizardTitle => 'Book 1-on-1 Lesson';

  @override
  String get stepSelectDuration => '1. Duration';

  @override
  String get stepSelectSlot => '2. Teacher & Time (Israel Time)';

  @override
  String get stepConfirmBooking => '3. Confirm';

  @override
  String get bookingConfirmed => 'Lesson booked successfully!';

  @override
  String get noOpenSlots =>
      'No open slots available right now. Check back soon.';

  @override
  String get transactionsEmpty => 'No transactions yet.';

  @override
  String get walletSummaryDeposited => 'Deposited';

  @override
  String get walletSummarySpent => 'Used';

  @override
  String get walletSummaryRefunded => 'Refunded';

  @override
  String get shortsEmpty => 'No practice shorts available yet.';

  @override
  String get shortsLike => 'Like';

  @override
  String get shortsSave => 'Save';

  @override
  String get practiceHomeworkTab => 'Homework';

  @override
  String get practiceGamesTab => 'Games';

  @override
  String get storeTitle => 'Rewards Store';

  @override
  String get leaderboardTitle => 'Leaderboard';

  @override
  String get redeemAction => 'Redeem';

  @override
  String get equipAction => 'Equip';

  @override
  String coinsBalance(int count) {
    return '$count Coins';
  }

  @override
  String get gamesEmpty => 'No games available yet.';

  @override
  String get playGame => 'Play';

  @override
  String get submitHomework => 'Submit Homework';

  @override
  String homeworkSubmittedScore(int score) {
    return 'Score: $score%';
  }

  @override
  String get flipCardHint => 'Tap card to flip';

  @override
  String get finishGame => 'Finish & Claim XP';

  @override
  String gameXpAwarded(int xp) {
    return 'Earned +$xp XP!';
  }

  @override
  String get welcomeWord => 'Welcome';

  @override
  String get backWord => 'Back';

  @override
  String get orDivider => 'or';

  @override
  String get takePlacementTest => 'Take Placement Test';
}
