// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hebrew (`he`).
class AppLocalizationsHe extends AppLocalizations {
  AppLocalizationsHe([String locale = 'he']) : super(locale);

  @override
  String get appTitle => 'Engrew';

  @override
  String get appSubtitle => 'אקדמיה ללימוד שפות אחד על אחד בשידור חי';

  @override
  String get phaseOneBadge => 'תשתית שלב 1 מוכנה';

  @override
  String get welcomeHeading => 'למדו שפות בשידור חי עם מורים מוסמכים';

  @override
  String get welcomeBody =>
      'שיעורים פרטיים אחד על אחד לפי שעון ישראל עם שיעורי בית אינטראקטיביים, משחקים וסיכומי ניקוד מסודרים.';

  @override
  String get israelTimeLabel => 'שעון ישראל';

  @override
  String get yourLocalTimeLabel => 'השעה המקומית שלך';

  @override
  String get onlineStatus => 'מחובר';

  @override
  String get offlineStatus => 'מצב לא מקוון';

  @override
  String get languageLabel => 'שפה';

  @override
  String get themeLabel => 'מראה';

  @override
  String get themeSystem => 'מערכת';

  @override
  String get themeLight => 'בהיר';

  @override
  String get themeDark => 'כהה';

  @override
  String get retry => 'נסה שוב';

  @override
  String get cancel => 'ביטול';

  @override
  String get confirm => 'אישור';

  @override
  String get save => 'שמירה';

  @override
  String get loading => 'טוען…';

  @override
  String get foundationCardsTitle => 'מערכות ליבה — שלב 1';

  @override
  String get coreNetworking => 'רשת ואימות מדורג';

  @override
  String get coreNetworkingDesc =>
      'לקוח Dio, רענון טוקן בתור ופענוח שגיאות אחיד';

  @override
  String get coreStorage => 'אחסון מאובטח ו־Drift SQLite';

  @override
  String get coreStorageDesc => 'טוקנים ב־Keychain/Keystore ומטמון לא מקוון';

  @override
  String get coreTimezone => 'מנוע שעון ישראל';

  @override
  String get coreTimezoneDesc =>
      'חישוב מדויק של חלונות זמן עם התאמת שעון קיץ/חורף';

  @override
  String get coreDesignSystem => 'מערכת עיצוב מותאמת 2027';

  @override
  String get coreDesignSystemDesc =>
      'iOS Liquid Glass ו־Android Material 3 Expressive';

  @override
  String get signIn => 'התחברות';

  @override
  String get signOut => 'התנתקות';

  @override
  String get signOutConfirmTitle => 'להתנתק מהחשבון?';

  @override
  String get signOutConfirmBody =>
      'המטמון המקומי עבור החשבון הזה ינוקה בצורה מאובטחת.';

  @override
  String get emailLabel => 'כתובת אימייל';

  @override
  String get passwordLabel => 'סיסמה';

  @override
  String get loginTitle => 'ברוכים השבים';

  @override
  String get loginSubtitle =>
      'התחברו כדי להיכנס לכיתה ולעקוב אחר ההתקדמות שלכם.';

  @override
  String get invalidEmail => 'אנא הזינו כתובת אימייל תקינה.';

  @override
  String get passwordRequired => 'אנא הזינו סיסמה.';

  @override
  String remainingAttempts(int count) {
    return 'נותרו $count ניסיונות לפני נעילה ל־15 דקות.';
  }

  @override
  String get accountLockedTitle => 'החשבון ננעל זמנית';

  @override
  String accountLockedSubtitle(String time) {
    return 'יותר מדי ניסיונות שגויים. נסו שוב בעוד $time.';
  }

  @override
  String get forceChangePwTitle => 'עדכון סיסמה נדרש';

  @override
  String get forceChangePwSubtitle =>
      'למען אבטחתכם, אנא בחרו סיסמה אישית חדשה לפני הכניסה לאקדמיה.';

  @override
  String get currentPasswordLabel => 'סיסמה נוכחית / זמנית';

  @override
  String get newPasswordLabel => 'סיסמה חדשה (לפחות 8 תווים)';

  @override
  String get confirmPasswordLabel => 'אימות סיסמה חדשה';

  @override
  String get passwordTooShort => 'הסיסמה חייבת להכיל לפחות 8 תווים.';

  @override
  String get passwordsDoNotMatch => 'הסיסמאות אינן תואמות.';

  @override
  String get saveAndContinue => 'שמירה וכניסה לאקדמיה';

  @override
  String get passwordChangedSuccess => 'הסיסמה עודכנה בהצלחה.';

  @override
  String get profileTitle => 'פרופיל והגדרות';

  @override
  String get firstNameLabel => 'שם פרטי';

  @override
  String get lastNameLabel => 'שם משפחה';

  @override
  String get profileUpdated => 'הפרופיל עודכן בהצלחה.';

  @override
  String get changePassword => 'שינוי סיסמה';

  @override
  String get familyAccountsTitle => 'פרופילי משפחה';

  @override
  String get switchProfileHint => 'החליפו בקלות בין לומדים מקושרים';

  @override
  String get activeBadge => 'פעיל';

  @override
  String get navHome => 'בית';

  @override
  String get navLessons => 'שיעורים';

  @override
  String get navShorts => 'סרטונים';

  @override
  String get navPractice => 'תרגול';

  @override
  String get navHub => 'מרכז';

  @override
  String get navToday => 'היום';

  @override
  String get navCalendar => 'יומן';

  @override
  String get navStudents => 'תלמידים';

  @override
  String get navContent => 'תוכן';

  @override
  String get navProfile => 'פרופיל';

  @override
  String get navPipeline => 'תהליך';

  @override
  String get navTrials => 'ניסיון';

  @override
  String get navPayments => 'תשלומים';

  @override
  String get navOverview => 'סקירה';

  @override
  String get navApprovals => 'אישורים';

  @override
  String get navUsers => 'משתמשים';

  @override
  String get navOps => 'תפעול';

  @override
  String get navSystem => 'מערכת';

  @override
  String get backToExplore => 'חזרה למסך הראשי';

  @override
  String get comingInNextPhase => 'המודול המלא יתווסף בשלב הבנייה הבא.';

  @override
  String get sessionExpiredNotice => 'פג תוקף ההתחברות. אנא התחברו מחדש.';

  @override
  String helloName(String name) {
    return 'שלום, $name';
  }

  @override
  String get nextLessonTitle => 'השיעור החי הבא';

  @override
  String get noUpcomingLesson => 'אין עדיין שיעור קרוב מתוכנן.';

  @override
  String get bookLesson => 'קביעת שיעור';

  @override
  String get joinZoomClass => 'כניסה לזום';

  @override
  String startsIn(String time) {
    return 'מתחיל בעוד $time';
  }

  @override
  String get sessionBalancesTitle => 'יתרת שיעורים';

  @override
  String get pendingHomeworkTitle => 'שיעורי בית ממתינים';

  @override
  String get noPendingHomework => 'אין שיעורי בית ממתינים!';

  @override
  String get walletTitle => 'ארנק וקבלות';

  @override
  String creditsLeft(int count) {
    return 'נותרו $count';
  }

  @override
  String get coinsLabel => 'מטבעות';

  @override
  String get xpLabel => 'XP';

  @override
  String get streakLabel => 'רצף';

  @override
  String get tabUpcoming => 'קרובים';

  @override
  String get tabCompleted => 'הושלמו';

  @override
  String get tabCancelled => 'בוטלו';

  @override
  String get cancelLesson => 'ביטול';

  @override
  String get cancelLessonConfirmTitle => 'לבטל את השיעור?';

  @override
  String get cancelLessonConfirmBody =>
      'השיעור יבוטל ושיעור אחד יוחזר ליתרה שלך.';

  @override
  String get lessonCancelledRefunded => 'השיעור בוטל. הוחזר קרדיט אחד ליתרה.';

  @override
  String get noLessonsInTab => 'לא נמצאו שיעורים בכרטיסייה זו.';

  @override
  String get bookingWizardTitle => 'קביעת שיעור אחד על אחד';

  @override
  String get stepSelectDuration => '1. משך השיעור';

  @override
  String get stepSelectSlot => '2. מורה ושעה (שעון ישראל)';

  @override
  String get stepConfirmBooking => '3. אישור';

  @override
  String get bookingConfirmed => 'השיעור נקבע בהצלחה!';

  @override
  String get noOpenSlots => 'אין כרגע חלונות זמן פנויים. נסו שוב בקרוב.';

  @override
  String get transactionsEmpty => 'אין עסקאות עדיין.';

  @override
  String get walletSummaryDeposited => 'הופקד';

  @override
  String get walletSummarySpent => 'נוצל';

  @override
  String get walletSummaryRefunded => 'הוחזר';

  @override
  String get shortsEmpty => 'אין סרטוני תרגול זמינים עדיין.';

  @override
  String get shortsLike => 'לייק';

  @override
  String get shortsSave => 'שמירה';

  @override
  String get practiceHomeworkTab => 'שיעורי בית';

  @override
  String get practiceGamesTab => 'משחקים';

  @override
  String get storeTitle => 'חנות פרסים';

  @override
  String get leaderboardTitle => 'טבלת מובילים';

  @override
  String get redeemAction => 'מימוש';

  @override
  String get equipAction => 'הפעל';

  @override
  String coinsBalance(int count) {
    return '$count מטבעות';
  }

  @override
  String get gamesEmpty => 'אין משחקים זמינים עדיין.';

  @override
  String get playGame => 'שחק';

  @override
  String get submitHomework => 'הגשת שיעורי בית';

  @override
  String homeworkSubmittedScore(int score) {
    return 'ציון: $score%';
  }

  @override
  String get flipCardHint => 'הקישו כדי להפוך';

  @override
  String get finishGame => 'סיום וקבלת XP';

  @override
  String gameXpAwarded(int xp) {
    return 'הרווחת +$xp XP!';
  }

  @override
  String get welcomeWord => 'ברוכים';

  @override
  String get backWord => 'השבים';

  @override
  String get orDivider => 'או';

  @override
  String get takePlacementTest => 'התחל מבחן התאמה';
}
