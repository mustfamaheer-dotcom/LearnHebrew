import { LanguagePref } from '../types';

export type LegalPolicyKey = 'terms' | 'privacy' | 'refund' | 'cookies' | 'accessibility';

export interface LegalSection {
  id: string;
  heading: string;
  body: string;
}

export interface LegalLocalizedDoc {
  title: string;
  subtitle: string;
  lastUpdated: string;
  sections: LegalSection[];
}

export type LegalPagesConfig = {
  enabled?: boolean;
  contactEmail?: string;
  pages: Record<LegalPolicyKey, Record<LanguagePref, LegalLocalizedDoc>>;
};

export const LEGAL_POLICY_ORDER: LegalPolicyKey[] = [
  'terms',
  'privacy',
  'refund',
  'cookies',
  'accessibility',
];

export const DEFAULT_LEGAL_PAGES: LegalPagesConfig = {
  enabled: true,
  contactEmail: 'support@engrew.com',
  pages: {
    terms: {
      en: {
        title: 'Terms of Use',
        subtitle:
          'Please read these terms carefully before booking lessons, purchasing packages, or using the Engrew learning platform.',
        lastUpdated: 'December 2026',
        sections: [
          {
            id: 'overview',
            heading: '1. About Engrew & Acceptance of Terms',
            body: 'Engrew provides live 1-on-1 online English and Hebrew language lessons using a structured, pre-built curriculum, level exams, homework tools, and interactive practice resources. By creating an account, booking a lesson, or purchasing a package, you agree to these Terms of Use.',
          },
          {
            id: 'accounts',
            heading: '2. Accounts & Eligibility',
            body: 'You are responsible for maintaining the confidentiality of your account credentials and for all activity under your account. Students under 18 must have permission and supervision from a parent or legal guardian. Please keep your contact details, time zone, and language preferences accurate.',
          },
          {
            id: 'packages',
            heading: '3. Lesson Packages & Payments',
            body: 'Engrew operates on a pay-per-package basis with no automatic recurring monthly charges. Packages include a set number of 1-on-1 lessons in your chosen duration (25, 40, or 55 minutes). Lesson credits remain valid as stated at checkout until completed. Prices and applicable taxes are displayed clearly before payment.',
          },
          {
            id: 'conduct',
            heading: '4. Student & Teacher Conduct',
            body: 'All participants are expected to treat one another with respect, join lessons on time with a working microphone and stable internet connection, and refrain from harassment, abusive language, or disruptive behavior. Engrew reserves the right to suspend accounts that violate this code of conduct.',
          },
          {
            id: 'intellectual-property',
            heading: '5. Curriculum & Recordings',
            body: 'All Engrew curriculum materials, exercises, slides, level exams, games, and platform content remain the intellectual property of Engrew. Lesson recordings provided for review are strictly for personal educational use and may not be redistributed, published, or sold without written permission.',
          },
          {
            id: 'changes',
            heading: '6. Updates & Contact',
            body: 'We may update these Terms of Use from time to time to reflect service improvements or legal requirements. Material changes will be posted on this page with an updated revision date. Continued use of Engrew constitutes acceptance of the updated terms.',
          },
        ],
      },
      he: {
        title: 'תנאי שימוש',
        subtitle:
          'אנא קראו בעיון את תנאי השימוש לפני קביעת שיעורים, רכישת חבילות או שימוש בפלטפורמת הלמידה של Engrew.',
        lastUpdated: 'דצמבר 2026',
        sections: [
          {
            id: 'overview',
            heading: '1. אודות Engrew והסכמה לתנאים',
            body: 'Engrew מספקת שיעורי אנגלית ועברית פרטיים (1 על 1) אונליין, עם תוכנית לימודים מובנית מראש, מבחני רמה, שיעורי בית וכלים אינטראקטיביים לתרגול. יצירת חשבון, קביעת שיעור או רכישת חבילה מהוות הסכמה לתנאי שימוש אלה.',
          },
          {
            id: 'accounts',
            heading: '2. חשבונות משתמשים וזכאות',
            body: 'האחריות לשמירה על סודיות פרטי ההתחברות ועל כל פעילות המתבצעת בחשבון חלה עליכם. תלמידים מתחת לגיל 18 נדרשים לאישור ופיקוח של הורה או אפוטרופוס. יש להקפיד על עדכון פרטי הקשר, אזור הזמן ושפת הממשק.',
          },
          {
            id: 'packages',
            heading: '3. חבילות שיעורים ותשלומים',
            body: 'Engrew פועלת במודל של תשלום לפי חבילה בלבד, ללא חיוב חודשי מתחדש אוטומטית. כל חבילה כוללת מספר מוגדר של שיעורים אישיים באורך שנבחר (25, 40 או 55 דקות). המחירים מוצגים בצורה שקופה לפני השלמת התשלום.',
          },
          {
            id: 'conduct',
            heading: '4. כללי התנהגות בשיעורים',
            body: 'כל המשתתפים מתבקשים לנהוג בכבוד הדדי, להגיע לשיעורים בזמן עם חיבור אינטרנט יציב ומיקרופון תקין, ולהימנע מהתנהגות פוגענית או מטרידה. Engrew שומרת לעצמה את הזכות להשעות חשבונות המפרים כללים אלה.',
          },
          {
            id: 'intellectual-property',
            heading: '5. זכויות יוצרים והקלטות שיעורים',
            body: 'כל חומרי הלימוד, התרגולים, המצגות, מבחני הרמה, המשחקים ותכני הפלטפורמה הם קניינה הרוחני של Engrew. הקלטות השיעורים מיועדות לשימוש אישי ולימודי בלבד, ואין להפיצן, לפרסמן או למכור אותן ללא אישור בכתב.',
          },
          {
            id: 'changes',
            heading: '6. עדכון תנאים ויצירת קשר',
            body: 'אנו עשויים לעדכן תנאים אלה מעת לעת בהתאם לשיפורים בשירות או לדרישות החוק. תאריך העדכון האחרון יופיע בראש עמוד זה. המשך השימוש בפלטפורמה לאחר העדכון מהווה הסכמה לתנאים המעודכנים.',
          },
        ],
      },
      ar: {
        title: 'شروط الاستخدام',
        subtitle:
          'يرجى قراءة هذه الشروط بعناية قبل حجز الدروس أو شراء الباقات أو استخدام منصة Engrew التعليمية.',
        lastUpdated: 'ديسمبر 2026',
        sections: [
          {
            id: 'overview',
            heading: '1. حول Engrew والموافقة على الشروط',
            body: 'تقدّم منصة Engrew دروساً فردية مباشرة (1 على 1) عبر الإنترنت لتعليم اللغتين الإنجليزية والعبرية وفق منهج منظم ومبني مسبقاً، مع اختبارات مستوى وواجبات وأدوات تدريب تفاعلية. إن إنشاء حساب أو حجز درس أو شراء باقة يُعد موافقة على شروط الاستخدام هذه.',
          },
          {
            id: 'accounts',
            heading: '2. الحسابات والأهلية',
            body: 'أنت مسؤول عن الحفاظ على سرية بيانات الدخول الخاصة بحسابك وعن جميع الأنشطة التي تتم من خلاله. يجب أن يحصل الطلاب دون سن 18 عاماً على موافقة وإشراف ولي الأمر. يرجى الحفاظ على دقة بيانات التواصل والمنطقة الزمنية ولغة الحساب.',
          },
          {
            id: 'packages',
            heading: '3. باقات الدروس والمدفوعات',
            body: 'تعمل Engrew بنظام الدفع لكل باقة بدون اشتراك شهري متكرر تلقائياً. تتضمن كل باقة عدداً محدداً من الحصص الفردية بالمدة المختارة (25 أو 40 أو 55 دقيقة). تُعرض الأسعار بوضوح تام قبل إتمام الدفع.',
          },
          {
            id: 'conduct',
            heading: '4. سلوك الطالب والمعلم',
            body: 'يُتوقع من جميع المشاركين التعامل باحترام متبادل، والالتزام بموعد الحصة مع اتصال إنترنت مستقر وميكروفون يعمل جيداً، والامتناع عن أي سلوك مسيء أو مزعج. تحتفظ Engrew بحق تعليق أي حساب يخالف هذه القواعد.',
          },
          {
            id: 'intellectual-property',
            heading: '5. حقوق الملكية والتسجيلات',
            body: 'جميع المناهج والمواد التعليمية والتمارين والعروض التقديمية واختبارات المستوى والألعاب ومحتويات المنصة هي ملكية فكرية لـ Engrew. تسجيلات الحصص مخصصة للمراجعة الشخصية والتعليمية فقط، ولا يجوز نشرها أو إعادة توزيعها أو بيعها دون إذن خطي.',
          },
          {
            id: 'changes',
            heading: '6. التحديثات والتواصل',
            body: 'قد نقوم بتحديث شروط الاستخدام هذه من وقت لآخر لتعكس تحسينات الخدمة أو المتطلبات القانونية. سيظهر تاريخ آخر تحديث أعلى الصفحة، ويُعد استمرارك في استخدام المنصة موافقة على الشروط المحدّثة.',
          },
        ],
      },
    },
    privacy: {
      en: {
        title: 'Privacy Policy',
        subtitle:
          'How Engrew collects, uses, stores, and protects your personal information when you use our platform.',
        lastUpdated: 'December 2026',
        sections: [
          {
            id: 'data-collected',
            heading: '1. Information We Collect',
            body: 'We collect information you provide directly, such as your name, email address, phone/WhatsApp number, preferred interface language, learning track, placement test answers, lesson notes, and homework submissions. We also collect basic technical data needed to keep the service secure and reliable.',
          },
          {
            id: 'how-used',
            heading: '2. How We Use Your Information',
            body: 'We use your data to schedule and deliver 1-on-1 lessons, assign teachers, track learning progress and level exam results, send lesson reminders and support updates, process payments securely, and improve platform quality.',
          },
          {
            id: 'recordings-storage',
            heading: '3. Lesson Recordings & Cloud Security',
            body: 'When lessons are recorded for review, access is restricted to the student, assigned teacher, and authorized academic/support staff. Data is transmitted over encrypted connections and protected with role-based access controls.',
          },
          {
            id: 'sharing',
            heading: '4. Third-Party Services',
            body: 'We do not sell your personal information. We share only the minimum data necessary with trusted service providers (such as video conferencing, cloud storage, payment processors, and notification services) strictly to operate Engrew.',
          },
          {
            id: 'rights',
            heading: '5. Your Privacy Rights',
            body: 'You may request access to, correction of, or deletion of your personal data at any time by contacting our support team. Some transaction or legal records may be retained where required by applicable law.',
          },
          {
            id: 'cookies',
            heading: '6. Cookies & Local Preferences',
            body: 'We use essential cookies and browser storage to keep you signed in, remember your language (English, Hebrew, or Arabic), and save theme preferences (light or dark mode).',
          },
        ],
      },
      he: {
        title: 'מדיניות פרטיות',
        subtitle:
          'כיצד Engrew אוספת, משתמשת, מאחסנת ומגנה על המידע האישי שלכם בעת השימוש בפלטפורמה.',
        lastUpdated: 'דצמבר 2026',
        sections: [
          {
            id: 'data-collected',
            heading: '1. איזה מידע אנו אוספים',
            body: 'אנו אוספים מידע שאתם מוסרים ישירות, כגון שם, כתובת אימייל, מספר טלפון/וואטסאפ, שפת ממשק מועדפת, מסלול לימוד, תוצאות מבחן רמה, הערות שיעור ושיעורי בית. בנוסף נאסף מידע טכני בסיסי לשמירה על אבטחת השירות ויציבותו.',
          },
          {
            id: 'how-used',
            heading: '2. כיצד אנו משתמשים במידע',
            body: 'המידע משמש לתיאום וקיום שיעורים פרטיים, שיבוץ מורים, מעקב אחר התקדמות ותוצאות מבחני רמה, שליחת תזכורות לשיעורים והודעות תמיכה, עיבוד תשלומים מאובטח ושיפור איכות הפלטפורמה.',
          },
          {
            id: 'recordings-storage',
            heading: '3. הקלטות שיעורים ואבטחת מידע',
            body: 'כאשר שיעורים מוקלטים לצורך חזרה ותרגול, הגישה מוגבלת לתלמיד, למורה המלמד ולצוות הפדגוגי והתמיכה המורשה בלבד. כל המידע מועבר בחיבורים מוצפנים ומנוהל באמצעות בקרות גישה.',
          },
          {
            id: 'sharing',
            heading: '4. שיתוף מידע עם צדדים שלישיים',
            body: 'איננו מוכרים את המידע האישי שלכם. אנו משתפים רק את המידע ההכרחי עם ספקי שירות מהימנים (כגון שיחות וידאו, אחסון ענן, סליקה והתראות) לצורך הפעלת שירותי Engrew בלבד.',
          },
          {
            id: 'rights',
            heading: '5. הזכויות שלכם',
            body: 'תוכלו לבקש לעיין במידע האישי שלכם, לתקן אותו או למחוק אותו בכל עת באמצעות פנייה לצוות התמיכה שלנו. ייתכן שחלק מרשומות התשלום יישמרו בהתאם לדרישות החוק.',
          },
          {
            id: 'cookies',
            heading: '6. עוגיות והעדפות מקומיות',
            body: 'אנו משתמשים בעוגיות חיוניות ובאחסון מקומי בדפדפן כדי לשמור אתכם מחוברים, לזכור את בחירת השפה (אנגלית, עברית או ערבית) ואת מצב התצוגה (בהיר או כהה).',
          },
        ],
      },
      ar: {
        title: 'سياسة الخصوصية',
        subtitle:
          'كيف تقوم منصة Engrew بجمع بياناتك الشخصية واستخدامها وتخزينها وحمايتها أثناء استخدامك للمنصة.',
        lastUpdated: 'ديسمبر 2026',
        sections: [
          {
            id: 'data-collected',
            heading: '1. المعلومات التي نجمعها',
            body: 'نجمع المعلومات التي تقدمها مباشرةً، مثل الاسم والبريد الإلكتروني ورقم الهاتف/واتساب ولغة الواجهة المفضلة ومسار التعلم وإجابات اختبار تحديد المستوى وملاحظات الدروس والواجبات. كما نجمع بيانات تقنية أساسية للحفاظ على أمان الخدمة واستقرارها.',
          },
          {
            id: 'how-used',
            heading: '2. كيف نستخدم معلوماتك',
            body: 'نستخدم بياناتك لجدولة وتقديم الدروس الفردية، وتعيين المعلمين، ومتابعة التقدم الدراسي ونتائج اختبارات المستوى، وإرسال تذكيرات الدروس وتحديثات الدعم، ومعالجة المدفوعات بأمان، وتحسين جودة المنصة.',
          },
          {
            id: 'recordings-storage',
            heading: '3. تسجيلات الدروس وأمان السحابة',
            body: 'عند تسجيل الحصص للمراجعة، يقتصر الوصول إليها على الطالب والمعلم المعيّن وفريق الدعم والإشراف المصرّح له فقط. يتم نقل البيانات عبر اتصالات مشفّرة وحمايتها بصلاحيات وصول محددة.',
          },
          {
            id: 'sharing',
            heading: '4. خدمات الطرف الثالث',
            body: 'نحن لا نبيع معلوماتك الشخصية مطلقاً. نشارك الحد الأدنى الضروري فقط مع مزودي الخدمة الموثوقين (مثل مكالمات الفيديو والتخزين السحابي وبوابات الدفع والإشعارات) لتشغيل منصة Engrew فقط.',
          },
          {
            id: 'rights',
            heading: '5. حقوق الخصوصية الخاصة بك',
            body: 'يمكنك طلب الاطلاع على بياناتك الشخصية أو تعديلها أو حذفها في أي وقت عبر التواصل مع فريق الدعم. قد يتم الاحتفاظ ببعض سجلات المعاملات المالية وفقاً للقوانين المعمول بها.',
          },
          {
            id: 'cookies',
            heading: '6. ملفات تعريف الارتباط والتفضيلات المحلية',
            body: 'نستخدم ملفات تعريف الارتباط الأساسية والتخزين المحلي في المتصفح لإبقائك مسجل الدخول وحفظ لغتك المفضلة (الإنجليزية أو العبرية أو العربية) ووضع العرض (فاتح أو داكن).',
          },
        ],
      },
    },
    refund: {
      en: {
        title: 'Cancellation & Refund Policy',
        subtitle:
          'Clear, fair guidelines for rescheduling lessons, canceling bookings, and requesting refunds on packages.',
        lastUpdated: 'December 2026',
        sections: [
          {
            id: 'rescheduling',
            heading: '1. Rescheduling or Canceling a Single Lesson',
            body: 'You may reschedule or cancel a booked 1-on-1 lesson at least 12 hours before its scheduled start time at no charge. Your lesson credit will automatically remain in your package balance for future booking.',
          },
          {
            id: 'late-cancel',
            heading: '2. Late Cancellations & No-Shows',
            body: 'Cancellations made less than 12 hours before the lesson start time, or missed lessons without prior notice (no-show), may be deducted from your package balance to fairly compensate the teacher’s reserved time. If you experienced an emergency, please reach out to our support team.',
          },
          {
            id: 'teacher-cancel',
            heading: '3. If a Teacher Cancels or Technical Issues Occur',
            body: 'If a lesson is canceled by Engrew or your teacher, or cannot take place due to a platform-side technical issue, your lesson credit is fully restored and you can rebook at your convenience.',
          },
          {
            id: 'package-refunds',
            heading: '4. Package Refund Requests',
            body: 'Because Engrew charges per package with no recurring monthly billing, you may request a refund for unused lessons within 14 days of purchase. Completed lessons will be deducted at the standard single-lesson rate, and the remaining balance will be refunded to the original payment method.',
          },
          {
            id: 'processing-time',
            heading: '5. Refund Processing Time',
            body: 'Approved refunds are typically processed within 5–10 business days, depending on your bank or payment provider.',
          },
          {
            id: 'how-to-request',
            heading: '6. How to Request a Cancellation or Refund',
            body: 'Contact our support team via WhatsApp or email with your full name, account email, and order details. Our team will confirm eligibility and assist you promptly.',
          },
        ],
      },
      he: {
        title: 'מדיניות ביטולים והחזרים',
        subtitle:
          'כללים ברורים והוגנים לשינוי מועד שיעורים, ביטול הזמנות ובקשות החזר כספי עבור חבילות.',
        lastUpdated: 'דצמבר 2026',
        sections: [
          {
            id: 'rescheduling',
            heading: '1. שינוי מועד או ביטול שיעור בודד',
            body: 'ניתן לשנות מועד או לבטל שיעור פרטי עד 12 שעות לפני מועד תחילתו ללא כל עלות. קרדיט השיעור יישמר בחשבון שלכם לשימוש במועד אחר.',
          },
          {
            id: 'late-cancel',
            heading: '2. ביטול מאוחר ואי-הגעה',
            body: 'ביטול של פחות מ-12 שעות לפני תחילת השיעור או אי-הגעה ללא הודעה מוקדמת עלולים להיחשב כשיעור שמומש, כדי לשמור על זמנם המשוריין של המורים. במקרים של מקרה חירום, ניתן לפנות לצוות התמיכה לבחינה פרטנית.',
          },
          {
            id: 'teacher-cancel',
            heading: '3. ביטול מצד המורה או תקלה טכנית',
            body: 'במקרה שבו שיעור מבוטל על ידי Engrew או המורה, או לא מתקיים עקב תקלה טכנית בצד הפלטפורמה, קרדיט השיעור יוחזר במלואו וניתן יהיה לקבוע מועד חדש.',
          },
          {
            id: 'package-refunds',
            heading: '4. בקשות להחזר כספי עבור חבילות',
            body: 'מאחר שהתשלום ב-Engrew הוא לפי חבילה ללא חיוב חודשי מתחדש, ניתן לבקש החזר עבור שיעורים שטרם נוצלו בתוך 14 ימים ממועד הרכישה. שיעורים שבוצעו יחויבו לפי מחיר שיעור בודד סטנדרטי, והיתרה תוחזר לאמצעי התשלום המקורי.',
          },
          {
            id: 'processing-time',
            heading: '5. זמני עיבוד ההחזר',
            body: 'החזרים שאושרו מעובדים בדרך כלל בתוך 5 עד 10 ימי עסקים, בהתאם למדיניות הבנק או ספק התשלומים.',
          },
          {
            id: 'how-to-request',
            heading: '6. כיצד להגיש בקשת ביטול או החזר',
            body: 'פנו לצוות התמיכה שלנו בוואטסאפ או באימייל בצירוף שם מלא, כתובת האימייל בחשבון ופרטי ההזמנה. נשמח לטפל בפנייה במהירות.',
          },
        ],
      },
      ar: {
        title: 'سياسة الإلغاء والاسترداد',
        subtitle:
          'قواعد واضحة وعادلة لإعادة جدولة الدروس وإلغاء الحجوزات وطلب استرداد قيمة الباقات.',
        lastUpdated: 'ديسمبر 2026',
        sections: [
          {
            id: 'rescheduling',
            heading: '1. إعادة جدولة أو إلغاء حصة واحدة',
            body: 'يمكنك إعادة جدولة أو إلغاء أي حصة فردية محجوزة قبل 12 ساعة على الأقل من موعد بدئها مجاناً، ويبقى رصيد الحصة محفوظاً في باقتك لحجزها في وقت لاحق.',
          },
          {
            id: 'late-cancel',
            heading: '2. الإلغاء المتأخر أو عدم الحضور',
            body: 'الإلغاء قبل أقل من 12 ساعة من موعد الحصة، أو التغيب عنها دون إشعار مسبق، قد يُحتسب من رصيد باقتك تعويضاً عن الوقت المحجوز للمعلم. في الحالات الطارئة، يرجى التواصل مع فريق الدعم لمراجعة طلبك.',
          },
          {
            id: 'teacher-cancel',
            heading: '3. إلغاء الحصة من طرف المعلم أو حدوث عطل تقني',
            body: 'في حال إلغاء الحصة من قِبل Engrew أو المعلم، أو تعذّر إتمامها بسبب مشكلة تقنية من طرف المنصة، يُعاد رصيد الحصة كاملاً إلى حسابك مع إمكانية إعادة الحجز في الوقت المناسب لك.',
          },
          {
            id: 'package-refunds',
            heading: '4. طلبات استرداد قيمة الباقات',
            body: 'نظراً لأن Engrew تعتمد نظام الدفع لكل باقة بدون تجديد شهري تلقائي، يمكنك طلب استرداد قيمة الحصص غير المستخدمة خلال 14 يوماً من تاريخ الشراء. تُخصم الحصص المكتملة وفق سعر الحصة الفردية القياسي ويُرد المبلغ المتبقي إلى وسيلة الدفع الأصلية.',
          },
          {
            id: 'processing-time',
            heading: '5. مدة معالجة الاسترداد',
            body: 'تتم معالجة المبالغ المستردة المعتمدة عادةً خلال 5 إلى 10 أيام عمل، حسب البنك أو مزود خدمة الدفع.',
          },
          {
            id: 'how-to-request',
            heading: '6. كيفية تقديم طلب إلغاء أو استرداد',
            body: 'تواصل مع فريق الدعم عبر واتساب أو البريد الإلكتروني مع ذكر اسمك الكامل والبريد الإلكتروني المسجل وتفاصيل الطلب، وسيتولى الفريق متابعة طلبك ومساعدتك بسرعة.',
          },
        ],
      },
    },
    cookies: {
      en: {
        title: 'Cookie Policy',
        subtitle:
          'How Engrew uses essential cookies and local browser storage to keep your account secure and remember your preferences.',
        lastUpdated: 'December 2026',
        sections: [
          {
            id: 'what-are-cookies',
            heading: 'What Are Cookies & Local Storage',
            body: 'Cookies and local storage are small pieces of data saved by your browser to remember your session, language, and display settings across visits.',
          },
          {
            id: 'essential-cookies',
            heading: 'Essential Session & Security Storage',
            body: 'We use strictly necessary authentication tokens and security storage to keep you signed in, protect against unauthorized access, and load your dashboard reliably.',
          },
          {
            id: 'preferences',
            heading: 'Language & Display Preferences',
            body: 'We store your chosen interface language (English, Hebrew, or Arabic) and theme mode (Light or Dark) so Engrew always opens in the way that suits you best.',
          },
          {
            id: 'performance',
            heading: 'Performance & Caching',
            body: 'Temporary cached data helps pages, schedules, and learning resources load faster while reducing unnecessary network requests.',
          },
          {
            id: 'third-party',
            heading: 'Third-Party Integrations',
            body: 'When you join a Zoom lesson, view a recording, or open WhatsApp support, those external services may apply their own cookie and privacy policies.',
          },
          {
            id: 'managing-cookies',
            heading: 'Managing Your Cookie Settings',
            body: 'You can clear or block cookies at any time through your browser settings. Please note that disabling essential storage may prevent you from signing in or saving your language preference.',
          },
        ],
      },
      he: {
        title: 'מדיניות עוגיות (Cookies)',
        subtitle:
          'כיצד Engrew משתמשת בעוגיות חיוניות ובאחסון מקומי בדפדפן כדי לשמור על אבטחת החשבון וההעדפות שלכם.',
        lastUpdated: 'דצמבר 2026',
        sections: [
          {
            id: 'what-are-cookies',
            heading: 'מהן עוגיות ואחסון מקומי',
            body: 'עוגיות ואחסון מקומי הם קבצים קטנים הנשמרים בדפדפן שלכם כדי לזכור את ההתחברות, השפה והגדרות התצוגה בין ביקורים.',
          },
          {
            id: 'essential-cookies',
            heading: 'אחסון חיוני ואבטחה',
            body: 'אנו משתמשים באסימוני התחברות ואחסון אבטחה הכרחיים בלבד כדי לשמור אתכם מחוברים, להגן מפני גישה לא מורשית ולהבטיח טעינה אמינה של לוח הבקרה.',
          },
          {
            id: 'preferences',
            heading: 'העדפות שפה ותצוגה',
            body: 'אנו שומרים את שפת הממשק שבחרתם (אנגלית, עברית או ערבית) ואת מצב התצוגה (בהיר או כהה) כך שהמערכת תיפתח תמיד בנוחות המרבית.',
          },
          {
            id: 'performance',
            heading: 'ביצועים וזיכרון מטמון',
            body: 'נתונים זמניים במטמון מאפשרים טעינה מהירה יותר של עמודים, מערכות שעות וחומרי לימוד תוך חיסכון בבקשות רשת מיותרות.',
          },
          {
            id: 'third-party',
            heading: 'שירותי צד שלישי',
            body: 'בעת הצטרפות לשיעור Zoom, צפייה בהקלטה או מעבר לתמיכה בוואטסאפ, ייתכן ששירותים חיצוניים אלה יפעילו מדיניות עוגיות ופרטיות משלהם.',
          },
          {
            id: 'managing-cookies',
            heading: 'ניהול הגדרות עוגיות',
            body: 'ניתן למחוק או לחסום עוגיות בכל עת בהגדרות הדפדפן. חסימת אחסון חיוני עלולה למנוע התחברות או שמירה של בחירת השפה.',
          },
        ],
      },
      ar: {
        title: 'سياسة ملفات تعريف الارتباط',
        subtitle:
          'كيف تستخدم منصة Engrew ملفات تعريف الارتباط الأساسية والتخزين المحلي لحماية حسابك وحفظ تفضيلاتك.',
        lastUpdated: 'ديسمبر 2026',
        sections: [
          {
            id: 'what-are-cookies',
            heading: 'ما هي ملفات تعريف الارتباط والتخزين المحلي',
            body: 'هي ملفات بيانات صغيرة يحفظها المتصفح لتذكّر جلسة تسجيل الدخول ولغة الواجهة وإعدادات العرض بين الزيارات.',
          },
          {
            id: 'essential-cookies',
            heading: 'تخزين الجلسة والأمان الأساسي',
            body: 'نستخدم رموز مصادقة وتخزين أمان ضروري لإبقائك مسجل الدخول وحماية حسابك من الوصول غير المصرح به وتشغيل لوحة التحكم بثبات.',
          },
          {
            id: 'preferences',
            heading: 'تفضيلات اللغة والعرض',
            body: 'نحفظ اللغة التي تختارها (الإنجليزية أو العبرية أو العربية) ووضع العرض (فاتح أو داكن) لتفتح المنصة دائماً بالطريقة المناسبة لك.',
          },
          {
            id: 'performance',
            heading: 'الأداء والتخزين المؤقت',
            body: 'يساعد التخزين المؤقت على تسريع تحميل الصفحات والجداول والمواد التعليمية مع تقليل طلبات الشبكة غير الضرورية.',
          },
          {
            id: 'third-party',
            heading: 'تكاملات الطرف الثالث',
            body: 'عند الانضمام إلى حصة Zoom أو مشاهدة تسجيل أو فتح دعم واتساب، قد تطبق تلك الخدمات الخارجية سياسات ملفات ارتباط وخصوصية خاصة بها.',
          },
          {
            id: 'managing-cookies',
            heading: 'إدارة إعدادات ملفات تعريف الارتباط',
            body: 'يمكنك مسح ملفات تعريف الارتباط أو حظرها في أي وقت من إعدادات المتصفح. يرجى ملاحظة أن تعطيل التخزين الأساسي قد يمنع تسجيل الدخول أو حفظ اللغة.',
          },
        ],
      },
    },
    accessibility: {
      en: {
        title: 'Accessibility Statement',
        subtitle:
          'Engrew is committed to providing an inclusive, accessible learning experience for every student across languages, devices, and assistive technologies.',
        lastUpdated: 'December 2026',
        sections: [
          {
            id: 'commitment',
            heading: 'Our Accessibility Commitment',
            body: 'We strive to ensure our platform is usable by people of all abilities, guided by the Web Content Accessibility Guidelines (WCAG) 2.1 Level AA principles.',
          },
          {
            id: 'multilingual-rtl',
            heading: 'Full Multilingual & RTL Support',
            body: 'Engrew supports English (LTR), Hebrew (RTL), and Arabic (RTL) with proper document direction, readable typography, and clear visual hierarchy.',
          },
          {
            id: 'keyboard-navigation',
            heading: 'Keyboard & Screen Reader Friendly',
            body: 'Core flows—including navigation menus, policy pages, dialogs, and booking controls—are designed with semantic HTML, clear focus states, and accessible labels.',
          },
          {
            id: 'contrast-theme',
            heading: 'Color Contrast & Dark Mode',
            body: 'We maintain strong color contrast across buttons, badges, and body copy, and offer both Light and Dark themes so learners can choose what is most comfortable.',
          },
          {
            id: 'responsive-design',
            heading: 'Responsive Across Devices',
            body: 'The platform adapts smoothly to desktop screens, tablets, and mobile phones, supporting browser zoom up to 200% without loss of core functionality.',
          },
          {
            id: 'feedback',
            heading: 'Ongoing Improvements & Feedback',
            body: 'Accessibility is an ongoing priority. If you encounter any barrier while using Engrew, please reach out to our team via WhatsApp so we can assist you and improve the experience.',
          },
        ],
      },
      he: {
        title: 'הצהרת נגישות',
        subtitle:
          'ב-Engrew אנו מחויבים לספק חוויית למידה שוויונית ונגישה לכל תלמיד ותלמידה בכל השפות והמכשירים.',
        lastUpdated: 'דצמבר 2026',
        sections: [
          {
            id: 'commitment',
            heading: 'המחויבות שלנו לנגישות',
            body: 'אנו פועלים להנגשת האתר והפלטפורמה בהתאם לעקרונות תקן הנגישות WCAG 2.1 ברמה AA, כדי לאפשר שימוש נוח לכלל המשתמשים.',
          },
          {
            id: 'multilingual-rtl',
            heading: 'תמיכה מלאה בעברית, ערבית ואנגלית',
            body: 'הפלטפורמה תומכת בכיווניות RTL מלאה עבור עברית וערבית וב-LTR עבור אנגלית, עם טיפוגרפיה ברורה והיררכיה חזותית נוחה.',
          },
          {
            id: 'keyboard-navigation',
            heading: 'ניווט מקלדת וקוראי מסך',
            body: 'התהליכים המרכזיים באתר — תפריטים, עמודי מדיניות, טפסים ותיאום שיעורים — בנויים עם HTML סמנטי ותוויות נגישות ברורות.',
          },
          {
            id: 'contrast-theme',
            heading: 'ניגודיות צבעים ומצב כהה',
            body: 'אנו מקפידים על ניגודיות קריאה בין טקסט לרקע ומציעים מצב תצוגה בהיר וכהה לבחירת המשתמש.',
          },
          {
            id: 'responsive-design',
            heading: 'התאמה לכל המכשירים',
            body: 'האתר מותאם למחשבים, טאבלטים וטלפונים ניידים ותומך בהגדלת תצוגה בדפדפן עד 200% ללא פגיעה בפונקציונליות.',
          },
          {
            id: 'feedback',
            heading: 'שיפור מתמיד ופנייה בנושא נגישות',
            body: 'אנו ממשיכים לשפר את נגישות המערכת באופן שוטף. אם נתקלתם בקושי או במגבלה בשימוש באתר, נשמח לסייע ולשמוע מכם בוואטסאפ.',
          },
        ],
      },
      ar: {
        title: 'بيان إمكانية الوصول',
        subtitle:
          'تلتزم منصة Engrew بتقديم تجربة تعليمية شاملة وسهلة الوصول لجميع الطلاب بمختلف اللغات والأجهزة والتقنيات المساعدة.',
        lastUpdated: 'ديسمبر 2026',
        sections: [
          {
            id: 'commitment',
            heading: 'التزامنا بإمكانية الوصول',
            body: 'نسعى لجعل منصتنا قابلة للاستخدام من قِبل الجميع وفق إرشادات إمكانية الوصول لمحتوى الويب (WCAG 2.1 Level AA).',
          },
          {
            id: 'multilingual-rtl',
            heading: 'دعم كامل للغات الثلاث واتجاه RTL',
            body: 'تدعم Engrew العربية (RTL) والعبرية (RTL) والإنجليزية (LTR) مع اتجاه مستند صحيح وخطوط واضحة وتسلسل بصري مريح.',
          },
          {
            id: 'keyboard-navigation',
            heading: 'التوافق مع لوحة المفاتيح وقارئات الشاشة',
            body: 'صُممت المسارات الأساسية مثل القوائم وصفحات السياسات والحجز باستخدام HTML دلالي وتسميات واضحة ومؤشرات تركيز مرئية.',
          },
          {
            id: 'contrast-theme',
            heading: 'تباين الألوان والوضع الداكن',
            body: 'نحافظ على تباين ألوان واضح للنصوص والأزرار، مع توفير الوضع الفاتح والداكن لاختيار العرض الأكثر راحة.',
          },
          {
            id: 'responsive-design',
            heading: 'التوافق مع مختلف الأجهزة',
            body: 'تتكيف المنصة بسلاسة مع الحواسيب والأجهزة اللوحية والهواتف، وتدعم تكبير المتصفح حتى 200% دون فقدان الوظائف الأساسية.',
          },
          {
            id: 'feedback',
            heading: 'التحسين المستمر والملاحظات',
            body: 'إمكانية الوصول أولوية مستمرة لدينا. إذا واجهت أي عائق أثناء استخدام Engrew، يسعدنا تواصلك معنا عبر واتساب لمساعدتك وتحسين التجربة.',
          },
        ],
      },
    },
  },
};

export function mergeLegalConfig(remote?: Partial<LegalPagesConfig> | null): LegalPagesConfig {
  if (!remote || !remote.pages) {
    return DEFAULT_LEGAL_PAGES;
  }

  const mergedPages = { ...DEFAULT_LEGAL_PAGES.pages };
  for (const key of LEGAL_POLICY_ORDER) {
    mergedPages[key] = { ...DEFAULT_LEGAL_PAGES.pages[key] };
    const remotePolicy = remote.pages[key];
    if (remotePolicy) {
      (['en', 'he', 'ar'] as LanguagePref[]).forEach((lang) => {
        const remoteDoc = remotePolicy[lang];
        if (remoteDoc && remoteDoc.title && Array.isArray(remoteDoc.sections) && remoteDoc.sections.length > 0) {
          mergedPages[key][lang] = remoteDoc;
        }
      });
    }
  }

  return {
    enabled: remote.enabled !== false,
    contactEmail: remote.contactEmail || DEFAULT_LEGAL_PAGES.contactEmail,
    pages: mergedPages,
  };
}
