import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_he.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('he'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Engrew'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'1-on-1 Live Language Academy'**
  String get appSubtitle;

  /// No description provided for @phaseOneBadge.
  ///
  /// In en, this message translates to:
  /// **'Phase 1 Foundation Ready'**
  String get phaseOneBadge;

  /// No description provided for @welcomeHeading.
  ///
  /// In en, this message translates to:
  /// **'Master Languages Live with Certified Teachers'**
  String get welcomeHeading;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Private 1-on-1 sessions anchored to Israel Time (IST/IDT) with interactive homework, games, and structured Nikud notes.'**
  String get welcomeBody;

  /// No description provided for @israelTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Israel Time'**
  String get israelTimeLabel;

  /// No description provided for @yourLocalTimeLabel.
  ///
  /// In en, this message translates to:
  /// **'Your Local Time'**
  String get yourLocalTimeLabel;

  /// No description provided for @onlineStatus.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get onlineStatus;

  /// No description provided for @offlineStatus.
  ///
  /// In en, this message translates to:
  /// **'Offline Mode'**
  String get offlineStatus;

  /// No description provided for @languageLabel.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get languageLabel;

  /// No description provided for @themeLabel.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get themeLabel;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try Again'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loading;

  /// No description provided for @foundationCardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Phase 1 Core Systems'**
  String get foundationCardsTitle;

  /// No description provided for @coreNetworking.
  ///
  /// In en, this message translates to:
  /// **'Networking & Serialized Auth'**
  String get coreNetworking;

  /// No description provided for @coreNetworkingDesc.
  ///
  /// In en, this message translates to:
  /// **'Dio client, queued 401 refresh, normalized error parser'**
  String get coreNetworkingDesc;

  /// No description provided for @coreStorage.
  ///
  /// In en, this message translates to:
  /// **'Secure Storage & Drift SQLite'**
  String get coreStorage;

  /// No description provided for @coreStorageDesc.
  ///
  /// In en, this message translates to:
  /// **'Keychain/Keystore tokens, offline cache & sync outbox'**
  String get coreStorageDesc;

  /// No description provided for @coreTimezone.
  ///
  /// In en, this message translates to:
  /// **'Asia/Jerusalem Timezone Engine'**
  String get coreTimezone;

  /// No description provided for @coreTimezoneDesc.
  ///
  /// In en, this message translates to:
  /// **'DST-accurate 12h slot math across timezones'**
  String get coreTimezoneDesc;

  /// No description provided for @coreDesignSystem.
  ///
  /// In en, this message translates to:
  /// **'2027 Adaptive Design System'**
  String get coreDesignSystem;

  /// No description provided for @coreDesignSystemDesc.
  ///
  /// In en, this message translates to:
  /// **'iOS Liquid Glass & Android Material 3 Expressive'**
  String get coreDesignSystemDesc;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signIn;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @signOutConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign Out?'**
  String get signOutConfirmTitle;

  /// No description provided for @signOutConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Your local offline cache for this session will be cleared securely.'**
  String get signOutConfirmBody;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email Address'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to access your Engrew classroom and progress.'**
  String get loginSubtitle;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @passwordRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter your password.'**
  String get passwordRequired;

  /// No description provided for @remainingAttempts.
  ///
  /// In en, this message translates to:
  /// **'{count} attempts remaining before 15-minute lockout.'**
  String remainingAttempts(int count);

  /// No description provided for @accountLockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Account Temporarily Locked'**
  String get accountLockedTitle;

  /// No description provided for @accountLockedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Too many failed attempts. Try again in {time}.'**
  String accountLockedSubtitle(String time);

  /// No description provided for @forceChangePwTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Your Password'**
  String get forceChangePwTitle;

  /// No description provided for @forceChangePwSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For your security, please set a new personal password before entering the academy.'**
  String get forceChangePwSubtitle;

  /// No description provided for @currentPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Current / Temporary Password'**
  String get currentPasswordLabel;

  /// No description provided for @newPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'New Password (min 8 chars)'**
  String get newPasswordLabel;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In en, this message translates to:
  /// **'Confirm New Password'**
  String get confirmPasswordLabel;

  /// No description provided for @passwordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 8 characters.'**
  String get passwordTooShort;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @saveAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Save & Enter Academy'**
  String get saveAndContinue;

  /// No description provided for @passwordChangedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Password updated successfully.'**
  String get passwordChangedSuccess;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileTitle;

  /// No description provided for @firstNameLabel.
  ///
  /// In en, this message translates to:
  /// **'First Name'**
  String get firstNameLabel;

  /// No description provided for @lastNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Last Name'**
  String get lastNameLabel;

  /// No description provided for @profileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated successfully.'**
  String get profileUpdated;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change Password'**
  String get changePassword;

  /// No description provided for @familyAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Profiles'**
  String get familyAccountsTitle;

  /// No description provided for @switchProfileHint.
  ///
  /// In en, this message translates to:
  /// **'Switch instantly between linked learners'**
  String get switchProfileHint;

  /// No description provided for @activeBadge.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get activeBadge;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navLessons.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get navLessons;

  /// No description provided for @navShorts.
  ///
  /// In en, this message translates to:
  /// **'Shorts'**
  String get navShorts;

  /// No description provided for @navPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get navPractice;

  /// No description provided for @navHub.
  ///
  /// In en, this message translates to:
  /// **'Hub'**
  String get navHub;

  /// No description provided for @navToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get navToday;

  /// No description provided for @navCalendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get navCalendar;

  /// No description provided for @navStudents.
  ///
  /// In en, this message translates to:
  /// **'Students'**
  String get navStudents;

  /// No description provided for @navContent.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get navContent;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @navPipeline.
  ///
  /// In en, this message translates to:
  /// **'Pipeline'**
  String get navPipeline;

  /// No description provided for @navTrials.
  ///
  /// In en, this message translates to:
  /// **'Trials'**
  String get navTrials;

  /// No description provided for @navPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get navPayments;

  /// No description provided for @navOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get navOverview;

  /// No description provided for @navApprovals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get navApprovals;

  /// No description provided for @navUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get navUsers;

  /// No description provided for @navOps.
  ///
  /// In en, this message translates to:
  /// **'Ops'**
  String get navOps;

  /// No description provided for @navSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get navSystem;

  /// No description provided for @backToExplore.
  ///
  /// In en, this message translates to:
  /// **'Back to Explore'**
  String get backToExplore;

  /// No description provided for @comingInNextPhase.
  ///
  /// In en, this message translates to:
  /// **'Full module arrives in the next build phase.'**
  String get comingInNextPhase;

  /// No description provided for @sessionExpiredNotice.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Please sign in again.'**
  String get sessionExpiredNotice;

  /// No description provided for @helloName.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String helloName(String name);

  /// No description provided for @nextLessonTitle.
  ///
  /// In en, this message translates to:
  /// **'Next Live Lesson'**
  String get nextLessonTitle;

  /// No description provided for @noUpcomingLesson.
  ///
  /// In en, this message translates to:
  /// **'No upcoming lesson scheduled yet.'**
  String get noUpcomingLesson;

  /// No description provided for @bookLesson.
  ///
  /// In en, this message translates to:
  /// **'Book Lesson'**
  String get bookLesson;

  /// No description provided for @joinZoomClass.
  ///
  /// In en, this message translates to:
  /// **'Join Zoom Class'**
  String get joinZoomClass;

  /// No description provided for @startsIn.
  ///
  /// In en, this message translates to:
  /// **'Starts in {time}'**
  String startsIn(String time);

  /// No description provided for @sessionBalancesTitle.
  ///
  /// In en, this message translates to:
  /// **'Session Credits'**
  String get sessionBalancesTitle;

  /// No description provided for @pendingHomeworkTitle.
  ///
  /// In en, this message translates to:
  /// **'Pending Homework'**
  String get pendingHomeworkTitle;

  /// No description provided for @noPendingHomework.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up on homework!'**
  String get noPendingHomework;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Wallet & Receipts'**
  String get walletTitle;

  /// No description provided for @creditsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count} left'**
  String creditsLeft(int count);

  /// No description provided for @coinsLabel.
  ///
  /// In en, this message translates to:
  /// **'Coins'**
  String get coinsLabel;

  /// No description provided for @xpLabel.
  ///
  /// In en, this message translates to:
  /// **'XP'**
  String get xpLabel;

  /// No description provided for @streakLabel.
  ///
  /// In en, this message translates to:
  /// **'Streak'**
  String get streakLabel;

  /// No description provided for @tabUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get tabUpcoming;

  /// No description provided for @tabCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get tabCompleted;

  /// No description provided for @tabCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get tabCancelled;

  /// No description provided for @cancelLesson.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancelLesson;

  /// No description provided for @cancelLessonConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel Lesson?'**
  String get cancelLessonConfirmTitle;

  /// No description provided for @cancelLessonConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This lesson will be cancelled and +1 session credit will be refunded to your balance.'**
  String get cancelLessonConfirmBody;

  /// No description provided for @lessonCancelledRefunded.
  ///
  /// In en, this message translates to:
  /// **'Lesson cancelled. +1 session credit refunded.'**
  String get lessonCancelledRefunded;

  /// No description provided for @noLessonsInTab.
  ///
  /// In en, this message translates to:
  /// **'No lessons found in this tab.'**
  String get noLessonsInTab;

  /// No description provided for @bookingWizardTitle.
  ///
  /// In en, this message translates to:
  /// **'Book 1-on-1 Lesson'**
  String get bookingWizardTitle;

  /// No description provided for @stepSelectDuration.
  ///
  /// In en, this message translates to:
  /// **'1. Duration'**
  String get stepSelectDuration;

  /// No description provided for @stepSelectSlot.
  ///
  /// In en, this message translates to:
  /// **'2. Teacher & Time (Israel Time)'**
  String get stepSelectSlot;

  /// No description provided for @stepConfirmBooking.
  ///
  /// In en, this message translates to:
  /// **'3. Confirm'**
  String get stepConfirmBooking;

  /// No description provided for @bookingConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Lesson booked successfully!'**
  String get bookingConfirmed;

  /// No description provided for @noOpenSlots.
  ///
  /// In en, this message translates to:
  /// **'No open slots available right now. Check back soon.'**
  String get noOpenSlots;

  /// No description provided for @transactionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet.'**
  String get transactionsEmpty;

  /// No description provided for @walletSummaryDeposited.
  ///
  /// In en, this message translates to:
  /// **'Deposited'**
  String get walletSummaryDeposited;

  /// No description provided for @walletSummarySpent.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get walletSummarySpent;

  /// No description provided for @walletSummaryRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get walletSummaryRefunded;

  /// No description provided for @shortsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No practice shorts available yet.'**
  String get shortsEmpty;

  /// No description provided for @shortsLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get shortsLike;

  /// No description provided for @shortsSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get shortsSave;

  /// No description provided for @practiceHomeworkTab.
  ///
  /// In en, this message translates to:
  /// **'Homework'**
  String get practiceHomeworkTab;

  /// No description provided for @practiceGamesTab.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get practiceGamesTab;

  /// No description provided for @storeTitle.
  ///
  /// In en, this message translates to:
  /// **'Rewards Store'**
  String get storeTitle;

  /// No description provided for @leaderboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leaderboard'**
  String get leaderboardTitle;

  /// No description provided for @redeemAction.
  ///
  /// In en, this message translates to:
  /// **'Redeem'**
  String get redeemAction;

  /// No description provided for @equipAction.
  ///
  /// In en, this message translates to:
  /// **'Equip'**
  String get equipAction;

  /// No description provided for @coinsBalance.
  ///
  /// In en, this message translates to:
  /// **'{count} Coins'**
  String coinsBalance(int count);

  /// No description provided for @gamesEmpty.
  ///
  /// In en, this message translates to:
  /// **'No games available yet.'**
  String get gamesEmpty;

  /// No description provided for @playGame.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get playGame;

  /// No description provided for @submitHomework.
  ///
  /// In en, this message translates to:
  /// **'Submit Homework'**
  String get submitHomework;

  /// No description provided for @homeworkSubmittedScore.
  ///
  /// In en, this message translates to:
  /// **'Score: {score}%'**
  String homeworkSubmittedScore(int score);

  /// No description provided for @flipCardHint.
  ///
  /// In en, this message translates to:
  /// **'Tap card to flip'**
  String get flipCardHint;

  /// No description provided for @finishGame.
  ///
  /// In en, this message translates to:
  /// **'Finish & Claim XP'**
  String get finishGame;

  /// No description provided for @gameXpAwarded.
  ///
  /// In en, this message translates to:
  /// **'Earned +{xp} XP!'**
  String gameXpAwarded(int xp);

  /// No description provided for @welcomeWord.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcomeWord;

  /// No description provided for @backWord.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get backWord;

  /// No description provided for @orDivider.
  ///
  /// In en, this message translates to:
  /// **'or'**
  String get orDivider;

  /// No description provided for @takePlacementTest.
  ///
  /// In en, this message translates to:
  /// **'Take Placement Test'**
  String get takePlacementTest;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'he'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'he':
      return AppLocalizationsHe();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
