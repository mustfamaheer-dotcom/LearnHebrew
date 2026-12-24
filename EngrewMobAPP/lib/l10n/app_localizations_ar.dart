// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Engrew';

  @override
  String get appSubtitle => 'أكاديمية تعلم اللغات المباشرة ١ ضد ١';

  @override
  String get phaseOneBadge => 'تأسيس المرحلة الأولى جاهز';

  @override
  String get welcomeHeading => 'أتقن اللغات مباشرة مع معلمين معتمدين';

  @override
  String get welcomeBody =>
      'حصص خاصة مباشرة بتوقيت إسرائيل مع واجبات تفاعلية وألعاب وملاحظات منظمة بالتشكيل.';

  @override
  String get israelTimeLabel => 'توقيت إسرائيل';

  @override
  String get yourLocalTimeLabel => 'توقيتك المحلي';

  @override
  String get onlineStatus => 'متصل';

  @override
  String get offlineStatus => 'وضع عدم الاتصال';

  @override
  String get languageLabel => 'اللغة';

  @override
  String get themeLabel => 'المظهر';

  @override
  String get themeSystem => 'النظام';

  @override
  String get themeLight => 'فاتح';

  @override
  String get themeDark => 'داكن';

  @override
  String get retry => 'حاول مرة أخرى';

  @override
  String get cancel => 'إلغاء';

  @override
  String get confirm => 'تأكيد';

  @override
  String get save => 'حفظ';

  @override
  String get loading => 'جارٍ التحميل…';

  @override
  String get foundationCardsTitle => 'الأنظمة الأساسية — المرحلة الأولى';

  @override
  String get coreNetworking => 'الشبكة والمصادقة المتسلسلة';

  @override
  String get coreNetworkingDesc =>
      'عميل Dio وتجديد الرمز في طابور ومعالجة أخطاء موحدة';

  @override
  String get coreStorage => 'التخزين الآمن و Drift SQLite';

  @override
  String get coreStorageDesc => 'حفظ الرموز في Keychain/Keystore وذاكرة محلية';

  @override
  String get coreTimezone => 'محرك توقيت إسرائيل';

  @override
  String get coreTimezoneDesc =>
      'حساب دقيق للمواعيد بنظام ١٢ ساعة مع التوقيت الصيفي';

  @override
  String get coreDesignSystem => 'نظام تصميم 2027 المتكيف';

  @override
  String get coreDesignSystemDesc =>
      'iOS Liquid Glass و Android Material 3 Expressive';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get signOutConfirmTitle => 'تسجيل الخروج؟';

  @override
  String get signOutConfirmBody =>
      'سيتم مسح ذاكرة التخزين المؤقت لهذه الجلسة بأمان.';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get loginTitle => 'مرحباً بعودتك';

  @override
  String get loginSubtitle => 'سجّل الدخول للوصول إلى صفوفك وتقدمك في Engrew.';

  @override
  String get invalidEmail => 'يرجى إدخال بريد إلكتروني صحيح.';

  @override
  String get passwordRequired => 'يرجى إدخال كلمة المرور.';

  @override
  String remainingAttempts(int count) {
    return 'تبقّت $count محاولات قبل الإقفال لمدة ١٥ دقيقة.';
  }

  @override
  String get accountLockedTitle => 'تم إقفال الحساب مؤقتاً';

  @override
  String accountLockedSubtitle(String time) {
    return 'محاولات فاشلة كثيرة. حاول مجدداً خلال $time.';
  }

  @override
  String get forceChangePwTitle => 'تحديث كلمة المرور';

  @override
  String get forceChangePwSubtitle =>
      'لحمايتك، يرجى تعيين كلمة مرور شخصية جديدة قبل الدخول إلى الأكاديمية.';

  @override
  String get currentPasswordLabel => 'كلمة المرور الحالية / المؤقتة';

  @override
  String get newPasswordLabel => 'كلمة مرور جديدة (٨ أحرف على الأقل)';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور الجديدة';

  @override
  String get passwordTooShort =>
      'يجب أن تتكون كلمة المرور من ٨ أحرف على الأقل.';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين.';

  @override
  String get saveAndContinue => 'حفظ والدخول إلى الأكاديمية';

  @override
  String get passwordChangedSuccess => 'تم تحديث كلمة المرور بنجاح.';

  @override
  String get profileTitle => 'الملف الشخصي والإعدادات';

  @override
  String get firstNameLabel => 'الاسم الأول';

  @override
  String get lastNameLabel => 'اسم العائلة';

  @override
  String get profileUpdated => 'تم تحديث الملف الشخصي بنجاح.';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get familyAccountsTitle => 'حسابات العائلة';

  @override
  String get switchProfileHint => 'بدّل فوراً بين المتعلمين المرتبطين';

  @override
  String get activeBadge => 'نشط';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navLessons => 'الحصص';

  @override
  String get navShorts => 'مقاطع';

  @override
  String get navPractice => 'التدريب';

  @override
  String get navHub => 'المركز';

  @override
  String get navToday => 'اليوم';

  @override
  String get navCalendar => 'التقويم';

  @override
  String get navStudents => 'الطلاب';

  @override
  String get navContent => 'المحتوى';

  @override
  String get navProfile => 'الحساب';

  @override
  String get navPipeline => 'المسار';

  @override
  String get navTrials => 'التجارب';

  @override
  String get navPayments => 'المدفوعات';

  @override
  String get navOverview => 'نظرة عامة';

  @override
  String get navApprovals => 'الموافقات';

  @override
  String get navUsers => 'المستخدمون';

  @override
  String get navOps => 'العمليات';

  @override
  String get navSystem => 'النظام';

  @override
  String get backToExplore => 'العودة للاستكشاف';

  @override
  String get comingInNextPhase =>
      'ستتوفر الوحدة الكاملة في مرحلة البناء التالية.';

  @override
  String get sessionExpiredNotice => 'انتهت جلستك. يرجى تسجيل الدخول مجدداً.';

  @override
  String helloName(String name) {
    return 'مرحباً، $name';
  }

  @override
  String get nextLessonTitle => 'الحصة المباشرة القادمة';

  @override
  String get noUpcomingLesson => 'لا توجد حصة قادمة مجدولة بعد.';

  @override
  String get bookLesson => 'احجز حصة';

  @override
  String get joinZoomClass => 'انضم إلى Zoom';

  @override
  String startsIn(String time) {
    return 'تبدأ خلال $time';
  }

  @override
  String get sessionBalancesTitle => 'رصيد الحصص';

  @override
  String get pendingHomeworkTitle => 'الواجبات المعلقة';

  @override
  String get noPendingHomework => 'لقد أنهيت جميع واجباتك!';

  @override
  String get walletTitle => 'المحفظة والإيصالات';

  @override
  String creditsLeft(int count) {
    return 'متبقّي $count';
  }

  @override
  String get coinsLabel => 'عملات';

  @override
  String get xpLabel => 'XP';

  @override
  String get streakLabel => 'سلسلة';

  @override
  String get tabUpcoming => 'القادمة';

  @override
  String get tabCompleted => 'المكتملة';

  @override
  String get tabCancelled => 'الملغاة';

  @override
  String get cancelLesson => 'إلغاء';

  @override
  String get cancelLessonConfirmTitle => 'إلغاء الحصة؟';

  @override
  String get cancelLessonConfirmBody =>
      'سيتم إلغاء الحصة وإرجاع رصيد حصة واحدة إلى محفظتك.';

  @override
  String get lessonCancelledRefunded =>
      'تم إلغاء الحصة وإرجاع حصة واحدة لرصيدك.';

  @override
  String get noLessonsInTab => 'لا توجد حصص في هذا التبويب.';

  @override
  String get bookingWizardTitle => 'حجز حصة فردية';

  @override
  String get stepSelectDuration => '1. المدة';

  @override
  String get stepSelectSlot => '2. المعلم والوقت (توقيت إسرائيل)';

  @override
  String get stepConfirmBooking => '3. تأكيد';

  @override
  String get bookingConfirmed => 'تم حجز الحصة بنجاح!';

  @override
  String get noOpenSlots => 'لا توجد مواعيد متاحة حالياً. حاول لاحقاً.';

  @override
  String get transactionsEmpty => 'لا توجد معاملات بعد.';

  @override
  String get walletSummaryDeposited => 'مودَع';

  @override
  String get walletSummarySpent => 'مستخدم';

  @override
  String get walletSummaryRefunded => 'مسترد';

  @override
  String get shortsEmpty => 'لا توجد مقاطع تدريب متاحة بعد.';

  @override
  String get shortsLike => 'إعجاب';

  @override
  String get shortsSave => 'حفظ';

  @override
  String get practiceHomeworkTab => 'الواجبات';

  @override
  String get practiceGamesTab => 'الألعاب';

  @override
  String get storeTitle => 'متجر المكافآت';

  @override
  String get leaderboardTitle => 'المتصدرون';

  @override
  String get redeemAction => 'استبدال';

  @override
  String get equipAction => 'تجهيز';

  @override
  String coinsBalance(int count) {
    return '$count عملة';
  }

  @override
  String get gamesEmpty => 'لا توجد ألعاب متاحة بعد.';

  @override
  String get playGame => 'العب';

  @override
  String get submitHomework => 'تسليم الواجب';

  @override
  String homeworkSubmittedScore(int score) {
    return 'الدرجة: $score%';
  }

  @override
  String get flipCardHint => 'اضغط لقلب البطاقة';

  @override
  String get finishGame => 'إنهاء واستلام XP';

  @override
  String gameXpAwarded(int xp) {
    return 'ربحت +$xp XP!';
  }

  @override
  String get welcomeWord => 'مرحباً';

  @override
  String get backWord => 'بعودتك';

  @override
  String get orDivider => 'أو';

  @override
  String get takePlacementTest => 'ابدأ اختبار تحديد المستوى';
}
