import React, { useEffect, useMemo } from 'react';
import { Link, useNavigate, useParams } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import {
  FileText,
  ShieldCheck,
  RefreshCcw,
  ArrowLeft,
  ArrowRight,
  Printer,
  Mail,
  Clock,
  Globe2,
  CheckCircle2,
  Sparkles,
} from 'lucide-react';
import { api } from '../lib/api';
import { useAuthStore } from '../store/authStore';
import { LanguagePref } from '../types';
import {
  LEGAL_POLICY_ORDER,
  LegalPagesConfig,
  LegalPolicyKey,
  mergeLegalConfig,
} from '../data/legalDefaults';

interface LegalPageProps {
  defaultSection?: LegalPolicyKey;
}

const SECTION_PATH_MAP: Record<LegalPolicyKey, string> = {
  terms: '/terms',
  privacy: '/privacy',
  refund: '/refund-policy',
};

function normalizeSection(raw?: string, fallback: LegalPolicyKey = 'terms'): LegalPolicyKey {
  if (!raw) return fallback;
  const val = raw.toLowerCase();
  if (val === 'privacy' || val === 'privacy-policy') return 'privacy';
  if (val === 'refund' || val === 'refunds' || val === 'refund-policy' || val === 'cancellation') {
    return 'refund';
  }
  if (val === 'terms' || val === 'terms-of-use' || val === 'tos') return 'terms';
  return fallback;
}

export const LegalPage: React.FC<LegalPageProps> = ({ defaultSection = 'terms' }) => {
  const { section: sectionParam } = useParams<{ section?: string }>();
  const navigate = useNavigate();
  const language = useAuthStore((s) => s.language) as LanguagePref;
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const isRtl = isAr || isHe;

  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  const activePolicy = normalizeSection(sectionParam, defaultSection);

  const { data: remoteConfig } = useQuery<Partial<LegalPagesConfig> | null>({
    queryKey: ['legalPagesConfig'],
    queryFn: async () => {
      try {
        const res = await api.get('/settings/legal-pages');
        return res.data?.config || null;
      } catch {
        return null;
      }
    },
    staleTime: 5 * 60 * 1000,
  });

  const config = useMemo(() => mergeLegalConfig(remoteConfig), [remoteConfig]);
  const doc = config.pages[activePolicy][language] || config.pages[activePolicy].en;

  useEffect(() => {
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }, [activePolicy]);

  useEffect(() => {
    document.title = `${doc.title} · Engrew`;
  }, [doc.title]);

  const tabMeta: Record<
    LegalPolicyKey,
    { label: string; desc: string; icon: React.ComponentType<{ className?: string }>; accentBorder: string }
  > = {
    terms: {
      label: loc('شروط الاستخدام', 'תנאי שימוש', 'Terms of Use'),
      desc: loc('قواعد استخدام المنصة والحسابات والباقات', 'כללי השימוש בפלטפורמה, בחשבונות ובחבילות', 'Rules for accounts, lessons & packages'),
      icon: FileText,
      accentBorder: 'border-t-brand-teal-800',
    },
    privacy: {
      label: loc('سياسة الخصوصية', 'מדיניות פרטיות', 'Privacy Policy'),
      desc: loc('كيف نجمع بياناتك ونحميها بأمان', 'כיצד אנו אוספים ומגנים על המידע שלכם', 'How we collect & protect your data'),
      icon: ShieldCheck,
      accentBorder: 'border-t-brand-olive-600',
    },
    refund: {
      label: loc('الإلغاء والاسترداد', 'ביטולים והחזרים', 'Cancellation & Refund'),
      desc: loc('سياسة إعادة الجدولة والاسترداد المالي', 'כללי שינוי מועד, ביטולים והחזרים כספיים', 'Rescheduling & refund guidelines'),
      icon: RefreshCcw,
      accentBorder: 'border-t-indigo-600',
    },
  };

  const badgeColors = [
    'bg-teal-100 dark:bg-teal-950/80 text-teal-800 dark:text-teal-300 border-teal-200 dark:border-teal-800',
    'bg-brand-olive-100 dark:bg-brand-olive-950/80 text-brand-olive-800 dark:text-brand-olive-300 border-brand-olive-200 dark:border-brand-olive-800',
    'bg-indigo-100 dark:bg-indigo-950/80 text-indigo-800 dark:text-indigo-300 border-indigo-200 dark:border-indigo-800',
  ];

  const BackIcon = isRtl ? ArrowRight : ArrowLeft;

  const handleSelectPolicy = (key: LegalPolicyKey) => {
    navigate(SECTION_PATH_MAP[key]);
  };

  return (
    <div
      className="w-full max-w-full overflow-x-hidden space-y-10 sm:space-y-16 pb-20 pt-16 sm:pt-20"
      dir={isRtl ? 'rtl' : 'ltr'}
    >
      {/* HERO SECTION (Matching LandingPage Luminous Design) */}
      <section className="relative pt-8 sm:pt-14 pb-10 sm:pb-16 overflow-hidden w-full max-w-full">
        {/* Background Atmosphere */}
        <div className="absolute inset-0 bg-gradient-to-b from-brand-teal-50/60 via-white to-slate-50/30 dark:from-slate-950 dark:via-slate-900/60 dark:to-slate-950 pointer-events-none" />
        {/* Soft Radial Spotlight */}
        <div className="absolute top-0 left-1/2 -translate-x-1/2 w-full max-w-7xl h-[36rem] bg-[radial-gradient(ellipse_75%_55%_at_50%_0%,rgba(77,167,197,0.14),rgba(255,255,255,0))] dark:bg-[radial-gradient(ellipse_75%_55%_at_50%_0%,rgba(12,74,96,0.35),rgba(2,6,23,0))] pointer-events-none" />
        {/* Crisp Architectural Micro-Grid */}
        <div className="absolute inset-0 bg-[linear-gradient(to_right,#0c4a600a_1px,transparent_1px),linear-gradient(to_bottom,#0c4a600a_1px,transparent_1px)] dark:bg-[linear-gradient(to_right,#ffffff07_1px,transparent_1px),linear-gradient(to_bottom,#ffffff07_1px,transparent_1px)] bg-[size:4rem_4rem] [mask-image:radial-gradient(ellipse_70%_55%_at_50%_15%,#000_50%,transparent_100%)] pointer-events-none" />
        {/* Top Horizon Line */}
        <div className="absolute top-0 inset-x-0 h-px bg-gradient-to-r from-transparent via-brand-teal-500/25 dark:via-brand-teal-400/30 to-transparent pointer-events-none" />

        <div className="max-w-7xl mx-auto px-3 sm:px-6 lg:px-8 relative z-10 w-full min-w-0">
          {/* Top Utility Row */}
          <div className="print:hidden flex flex-wrap items-center justify-between gap-3 mb-6 sm:mb-8">
            <Link
              to="/"
              className="inline-flex items-center gap-2 px-3.5 py-2 rounded-xl bg-white/80 dark:bg-slate-900/80 border border-slate-200/80 dark:border-slate-800 backdrop-blur-md text-xs sm:text-sm font-bold text-slate-700 dark:text-slate-200 hover:border-brand-teal-400 hover:text-brand-teal-800 dark:hover:text-brand-teal-300 transition-all shadow-2xs"
            >
              <BackIcon className="w-4 h-4" />
              <span>{loc('العودة إلى الرئيسية', 'חזרה לדף הבית', 'Back to Home')}</span>
            </Link>

            <button
              type="button"
              onClick={() => window.print()}
              className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-white/80 dark:bg-slate-900/80 border border-slate-200/80 dark:border-slate-800 backdrop-blur-md text-xs sm:text-sm font-bold text-slate-700 dark:text-slate-200 hover:border-brand-teal-400 hover:text-brand-teal-800 dark:hover:text-brand-teal-300 transition-all shadow-2xs cursor-pointer"
            >
              <Printer className="w-4 h-4" />
              <span>{loc('طباعة الصفحة', 'הדפסת עמוד', 'Print Page')}</span>
            </button>
          </div>

          {/* Center Hero Title */}
          <div className="text-center max-w-3xl mx-auto space-y-4">
            <div className="inline-flex items-center gap-1.5 px-3 py-1 bg-gradient-to-r from-brand-olive-100 to-brand-olive-50 dark:from-brand-olive-950/90 dark:to-brand-olive-900/80 text-brand-olive-900 dark:text-brand-olive-300 text-[10px] sm:text-[11px] font-black uppercase rounded-full tracking-wider border border-brand-olive-300/70 dark:border-brand-olive-800 shadow-2xs">
              <span className="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse" />
              <span>{loc('المركز القانوني والسياسات · Engrew', 'מרכז משפטי ומדיניות · Engrew', 'Legal & Policies Center · Engrew')}</span>
            </div>

            <h1 className="text-2xl sm:text-4xl lg:text-5xl font-black text-slate-900 dark:text-white tracking-tight leading-snug sm:leading-[1.15]">
              {doc.title}
            </h1>

            <p className="text-xs sm:text-base text-slate-600 dark:text-slate-300 leading-relaxed max-w-2xl mx-auto">
              {doc.subtitle}
            </p>
          </div>
        </div>
      </section>

      {/* DARK TEAL META STRIP (Matching LandingPage Value Strip) */}
      <section className="max-w-7xl mx-auto px-3 sm:px-6 lg:px-8 w-full min-w-0 -mt-6 sm:-mt-10 relative z-10">
        <div className="bg-gradient-to-r from-[#062934] via-brand-teal-950 to-[#062934] rounded-2xl sm:rounded-3xl px-5 sm:px-8 py-5 text-white shadow-xl border border-brand-teal-800/40">
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4 sm:gap-6">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-white/10 border border-white/15 flex items-center justify-center shrink-0">
                <Clock className="w-5 h-5 text-brand-olive-300" />
              </div>
              <div>
                <span className="block text-[10px] font-bold text-brand-teal-200 uppercase tracking-wider">
                  {loc('آخر تحديث', 'עודכן לאחרונה', 'Last Updated')}
                </span>
                <span className="text-xs sm:text-sm font-bold text-white">{doc.lastUpdated}</span>
              </div>
            </div>

            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-white/10 border border-white/15 flex items-center justify-center shrink-0">
                <Globe2 className="w-5 h-5 text-brand-olive-300" />
              </div>
              <div>
                <span className="block text-[10px] font-bold text-brand-teal-200 uppercase tracking-wider">
                  {loc('اللغات المدعومة', 'שפות זמינות', 'Languages')}
                </span>
                <span className="text-xs sm:text-sm font-bold text-white">
                  {loc('العربية · العبرية · الإنجليزية', 'עברית · ערבית · אנגלית', 'English · Hebrew · Arabic')}
                </span>
              </div>
            </div>

            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-white/10 border border-white/15 flex items-center justify-center shrink-0">
                <CheckCircle2 className="w-5 h-5 text-brand-olive-300" />
              </div>
              <div>
                <span className="block text-[10px] font-bold text-brand-teal-200 uppercase tracking-wider">
                  {loc('شفافية كاملة', 'שקיפות מלאה', 'Full Transparency')}
                </span>
                <span className="text-xs sm:text-sm font-bold text-white">
                  {loc('دفع حسب الباقة · بدون اشتراك', 'תשלום לפי חבילה · ללא הוראת קבע', 'Pay per package · No subscription')}
                </span>
              </div>
            </div>
          </div>
        </div>
      </section>

      {/* POLICY SWITCHER CARDS (Matching LandingPage Track Cards) */}
      <section className="print:hidden max-w-7xl mx-auto px-3 sm:px-6 lg:px-8 w-full min-w-0">
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 sm:gap-6">
          {LEGAL_POLICY_ORDER.map((key) => {
            const meta = tabMeta[key];
            const Icon = meta.icon;
            const isActive = key === activePolicy;
            return (
              <button
                key={key}
                type="button"
                onClick={() => handleSelectPolicy(key)}
                className={`rounded-3xl bg-white/90 dark:bg-slate-900/90 backdrop-blur-md border-t-4 ${meta.accentBorder} border p-5 sm:p-6 text-start transition-all duration-200 flex items-start gap-4 cursor-pointer ${
                  isActive
                    ? 'border-brand-teal-500 dark:border-brand-teal-500 shadow-lg ring-2 ring-brand-teal-500/20 -translate-y-0.5'
                    : 'border-slate-200/80 dark:border-slate-800 shadow-xs hover:shadow-md hover:-translate-y-0.5'
                }`}
              >
                <div
                  className={`w-11 h-11 rounded-2xl flex items-center justify-center shrink-0 transition-colors ${
                    isActive
                      ? 'bg-[#062934] text-brand-olive-300 shadow-sm'
                      : 'bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300'
                  }`}
                >
                  <Icon className="w-5 h-5" />
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-black text-sm sm:text-base text-slate-900 dark:text-white">
                      {meta.label}
                    </span>
                    {isActive && (
                      <span className="px-2 py-0.5 rounded-full bg-brand-olive-100 dark:bg-brand-olive-950 text-brand-olive-800 dark:text-brand-olive-300 text-[10px] font-black uppercase">
                        {loc('مفتوح', 'פעיל', 'Active')}
                      </span>
                    )}
                  </div>
                  <p className="text-xs text-slate-500 dark:text-slate-400 mt-1 leading-relaxed">
                    {meta.desc}
                  </p>
                </div>
              </button>
            );
          })}
        </div>
      </section>

      {/* POLICY CONTENT SECTIONS (Matching LandingPage 3-Step Glass Cards) */}
      <section className="max-w-7xl mx-auto px-3 sm:px-6 lg:px-8 w-full min-w-0">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-6 sm:gap-8 items-start">
          {/* Sticky Quick Navigation */}
          <aside className="print:hidden hidden lg:block lg:col-span-3 sticky top-28 bg-white/80 dark:bg-slate-900/80 backdrop-blur-md rounded-3xl border border-slate-200/80 dark:border-slate-800 p-6 shadow-xs">
            <h2 className="text-xs font-black uppercase tracking-wider text-brand-olive-700 dark:text-brand-olive-400 mb-4">
              {loc('في هذه الصفحة', 'בעמוד זה', 'On this page')}
            </h2>
            <nav className="space-y-2">
              {doc.sections.map((sec) => (
                <a
                  key={sec.id}
                  href={`#${sec.id}`}
                  className="block text-xs font-semibold text-slate-600 dark:text-slate-300 hover:text-brand-teal-800 dark:hover:text-brand-teal-300 py-1.5 border-b border-slate-100 dark:border-slate-800/70 last:border-b-0 transition-colors leading-snug"
                >
                  {sec.heading}
                </a>
              ))}
            </nav>
          </aside>

          {/* Main Clauses */}
          <div className="lg:col-span-9 space-y-5">
            {doc.sections.map((sec, idx) => (
              <article
                key={sec.id}
                id={sec.id}
                className="scroll-mt-28 p-6 sm:p-8 rounded-3xl bg-white/80 dark:bg-slate-900/80 backdrop-blur-md border border-slate-200/80 dark:border-slate-800 shadow-xs hover:shadow-md transition-shadow"
              >
                <div className="flex items-start gap-4">
                  <div
                    className={`w-10 h-10 rounded-2xl flex items-center justify-center font-black text-sm border shrink-0 mt-0.5 ${
                      badgeColors[idx % badgeColors.length]
                    }`}
                  >
                    {idx + 1}
                  </div>
                  <div className="min-w-0 flex-1">
                    <h2 className="text-base sm:text-xl font-black text-slate-900 dark:text-white mb-2.5">
                      {sec.heading}
                    </h2>
                    <p className="text-xs sm:text-sm text-slate-600 dark:text-slate-300 leading-relaxed whitespace-pre-line">
                      {sec.body}
                    </p>
                  </div>
                </div>
              </article>
            ))}
          </div>
        </div>
      </section>

      {/* DARK TEAL CONTACT BANNER (Matching LandingPage Cohort Banner) */}
      <section className="max-w-7xl mx-auto px-3 sm:px-6 lg:px-8 w-full min-w-0">
        <div className="rounded-3xl bg-gradient-to-br from-[#062934] via-brand-teal-950 to-[#0c4a60] text-white p-6 sm:p-10 shadow-xl border border-brand-teal-800/40 relative overflow-hidden">
          <div className="hidden sm:block absolute -top-16 -end-16 w-72 h-72 rounded-full bg-brand-olive-500/15 blur-3xl pointer-events-none" />
          <div className="relative z-10 flex flex-col md:flex-row md:items-center justify-between gap-6">
            <div className="space-y-2 max-w-xl">
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-white/10 border border-white/15 text-brand-olive-300 text-xs font-extrabold uppercase tracking-wider">
                <Sparkles className="w-3.5 h-3.5" />
                <span>{loc('مساعدة ودعم مباشر', 'תמיכה ועזרה ישירה', 'Direct Support')}</span>
              </span>
              <h3 className="text-xl sm:text-3xl font-black tracking-tight">
                {loc('هل لديك سؤال حول هذه السياسة؟', 'יש לכם שאלה לגבי מדיניות זו?', 'Have a question about this policy?')}
              </h3>
              <p className="text-xs sm:text-sm text-brand-teal-100/90 leading-relaxed">
                {loc(
                  'يسعد فريق الدعم لدينا بالإجابة عن أي استفسار حول الشروط أو الخصوصية أو الإلغاء والاسترداد.',
                  'צוות התמיכה שלנו כאן כדי לענות על כל שאלה לגבי תנאי השימוש, הפרטיות או הביטולים וההחזרים.',
                  'Our support team is happy to answer any questions regarding our terms, privacy, or refund policies.'
                )}
              </p>
            </div>

            <div className="flex flex-wrap items-center gap-3 shrink-0">
              {config.contactEmail && (
                <a
                  href={`mailto:${config.contactEmail}`}
                  className="inline-flex items-center justify-center gap-2 px-6 py-3.5 rounded-2xl bg-brand-olive-500 hover:bg-brand-olive-400 text-slate-950 font-black text-xs sm:text-sm shadow-lg transition-all hover:scale-[1.02]"
                >
                  <Mail className="w-4 h-4" />
                  <span dir="ltr">{config.contactEmail}</span>
                </a>
              )}
              <Link
                to="/placement-test"
                className="inline-flex items-center justify-center gap-2 px-5 py-3.5 rounded-2xl bg-white/10 hover:bg-white/20 border border-white/20 text-white font-bold text-xs sm:text-sm transition-colors"
              >
                <span>{loc('اختبار تحديد المستوى', 'מבחן מיקום', 'Placement Test')}</span>
                <ArrowRight className="w-4 h-4 rtl:rotate-180" />
              </Link>
            </div>
          </div>
        </div>
      </section>

      {/* MATCHING LANDING PAGE FOOTER WITH PROMINENT LEGAL LINKS */}
      <footer className="border-t border-slate-200/80 dark:border-slate-800/80 pt-10 sm:pt-12 pb-2 bg-slate-50/50 dark:bg-slate-950/40 w-full min-w-0">
        <div className="max-w-7xl mx-auto px-3 sm:px-6 lg:px-8 w-full min-w-0">
          <div className="flex flex-col md:flex-row items-center justify-between gap-6 pb-8 border-b border-slate-200/60 dark:border-slate-800">
            <Link to="/" className="flex items-center gap-3">
              <div className="p-1 rounded-xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs">
                <img src="/logo.png" alt="Engrew" className="w-8 h-8 object-contain" loading="lazy" decoding="async" />
              </div>
              <div>
                <span className="font-black text-lg text-brand-teal-900 dark:text-brand-teal-100">
                  Engrew
                </span>
                <p className="text-xs text-slate-500 dark:text-slate-400">
                  {loc('الأكاديمية الرائدة لتعليم اللغة العبرية والإنجليزية', 'האקדמיה המובילה לעברית ואנגלית', 'Premier Modern Hebrew & English Academy')}
                </p>
              </div>
            </Link>

            <nav className="flex flex-wrap items-center justify-center gap-x-6 gap-y-2 text-xs sm:text-sm font-bold text-slate-600 dark:text-slate-300">
              <Link to="/" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                {loc('الرئيسية', 'דף הבית', 'Home')}
              </Link>
              <Link
                to="/terms"
                className={`hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors ${activePolicy === 'terms' ? 'text-brand-teal-800 dark:text-brand-teal-300 underline underline-offset-4' : ''}`}
              >
                {loc('شروط الاستخدام', 'תנאי שימוש', 'Terms of Use')}
              </Link>
              <Link
                to="/privacy"
                className={`hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors ${activePolicy === 'privacy' ? 'text-brand-teal-800 dark:text-brand-teal-300 underline underline-offset-4' : ''}`}
              >
                {loc('سياسة الخصوصية', 'מדיניות פרטיות', 'Privacy Policy')}
              </Link>
              <Link
                to="/refund-policy"
                className={`hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors ${activePolicy === 'refund' ? 'text-brand-teal-800 dark:text-brand-teal-300 underline underline-offset-4' : ''}`}
              >
                {loc('الإلغاء والاسترداد', 'ביטולים והחזרים', 'Cancellation & Refund')}
              </Link>
            </nav>
          </div>

          <div className="pt-6 flex flex-col sm:flex-row items-center justify-between text-xs text-slate-500 dark:text-slate-400 gap-3">
            <p>
              {loc(
                `© ${new Date().getFullYear()} أكاديمية إنجرو للغة العبرية والإنجليزية. جميع الحقوق محفوظة.`,
                `© ${new Date().getFullYear()} Engrew Hebrew & English Academy. כל הזכויות שמורות.`,
                `© ${new Date().getFullYear()} Engrew Hebrew & English Academy. All rights reserved.`
              )}
            </p>
            <span className="flex items-center gap-1 text-slate-400 dark:text-slate-500">
              <Globe2 className="w-3.5 h-3.5 text-brand-teal-700" />
              {loc('سحابة مشفرة آمنة · توقيت إسرائيل', 'שרת מאובטח ושעון ישראל', 'Secure Cloud · Israel Timing')}
            </span>
          </div>
        </div>
      </footer>
    </div>
  );
};

export default LegalPage;
