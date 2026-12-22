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
    { label: string; shortLabel: string; icon: React.ComponentType<{ className?: string }> }
  > = {
    terms: {
      label: loc('شروط الاستخدام', 'תנאי שימוש', 'Terms of Use'),
      shortLabel: loc('الشروط', 'תנאים', 'Terms'),
      icon: FileText,
    },
    privacy: {
      label: loc('سياسة الخصوصية', 'מדיניות פרטיות', 'Privacy Policy'),
      shortLabel: loc('الخصوصية', 'פרטיות', 'Privacy'),
      icon: ShieldCheck,
    },
    refund: {
      label: loc('الإلغاء والاسترداد', 'ביטולים והחזרים', 'Cancellation & Refund'),
      shortLabel: loc('الاسترداد', 'ביטולים', 'Refunds'),
      icon: RefreshCcw,
    },
  };

  const BackIcon = isRtl ? ArrowRight : ArrowLeft;
  const ActiveIcon = tabMeta[activePolicy].icon;

  const handleSelectPolicy = (key: LegalPolicyKey) => {
    navigate(SECTION_PATH_MAP[key]);
  };

  return (
    <div
      className="min-h-screen bg-slate-50 dark:bg-slate-950 pt-24 sm:pt-28 pb-16 transition-colors duration-200"
      dir={isRtl ? 'rtl' : 'ltr'}
    >
      {/* Hero Header */}
      <div className="max-w-5xl mx-auto px-4 sm:px-6 lg:px-8">
        <div className="flex flex-wrap items-center justify-between gap-3 mb-6">
          <Link
            to="/"
            className="inline-flex items-center gap-2 text-xs sm:text-sm font-bold text-slate-600 dark:text-slate-300 hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors"
          >
            <BackIcon className="w-4 h-4" />
            <span>{loc('العودة إلى الرئيسية', 'חזרה לדף הבית', 'Back to Home')}</span>
          </Link>

          <button
            type="button"
            onClick={() => window.print()}
            className="print:hidden inline-flex items-center gap-1.5 px-3 py-1.5 rounded-xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 text-xs font-bold text-slate-600 dark:text-slate-300 hover:border-brand-teal-400 hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-all shadow-2xs cursor-pointer"
          >
            <Printer className="w-3.5 h-3.5" />
            <span>{loc('طباعة', 'הדפסה', 'Print')}</span>
          </button>
        </div>

        <div className="rounded-3xl bg-gradient-to-br from-[#083747] via-[#0c4a60] to-[#136b89] text-white p-6 sm:p-10 shadow-xl relative overflow-hidden">
          <div className="absolute -top-16 -end-16 w-56 h-56 rounded-full bg-white/10 blur-3xl pointer-events-none" />
          <div className="absolute -bottom-20 -start-10 w-56 h-56 rounded-full bg-[#8ea53d]/20 blur-3xl pointer-events-none" />

          <div className="relative z-10 flex flex-col gap-4">
            <div className="inline-flex items-center gap-2 self-start px-3 py-1 rounded-full bg-white/15 backdrop-blur-md border border-white/20 text-[11px] font-bold tracking-wide">
              <Globe2 className="w-3.5 h-3.5 text-[#abc55f]" />
              <span>{loc('المركز القانوني والسياسات · Engrew', 'מרכז משפטי ומדיניות · Engrew', 'Legal & Policies Center · Engrew')}</span>
            </div>

            <div className="flex items-start gap-4">
              <div className="hidden sm:flex w-12 h-12 rounded-2xl bg-white/15 border border-white/20 items-center justify-center shrink-0 mt-1">
                <ActiveIcon className="w-6 h-6 text-[#abc55f]" />
              </div>
              <div>
                <h1 className="text-2xl sm:text-4xl font-black tracking-tight">
                  {doc.title}
                </h1>
                <p className="mt-2 text-sm sm:text-base text-teal-100/90 max-w-2xl leading-relaxed">
                  {doc.subtitle}
                </p>
              </div>
            </div>

            <div className="flex flex-wrap items-center gap-3 pt-2 text-xs text-teal-100/90">
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-black/20 border border-white/10">
                <Clock className="w-3.5 h-3.5 text-[#abc55f]" />
                {loc('آخر تحديث:', 'עודכן לאחרונה:', 'Last updated:')} {doc.lastUpdated}
              </span>
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-black/20 border border-white/10">
                <CheckCircle2 className="w-3.5 h-3.5 text-[#abc55f]" />
                {loc('متاح بالعربية والعبرية والإنجليزية', 'זמין בעברית, ערבית ואנגלית', 'Available in English, Hebrew & Arabic')}
              </span>
            </div>
          </div>
        </div>

        {/* Policy Switcher Tabs */}
        <div className="print:hidden mt-6 grid grid-cols-1 sm:grid-cols-3 gap-3">
          {LEGAL_POLICY_ORDER.map((key) => {
            const Icon = tabMeta[key].icon;
            const isActive = key === activePolicy;
            return (
              <button
                key={key}
                type="button"
                onClick={() => handleSelectPolicy(key)}
                className={`flex items-center gap-3 px-4 py-3.5 rounded-2xl border text-start transition-all cursor-pointer ${
                  isActive
                    ? 'bg-white dark:bg-slate-900 border-brand-teal-600 dark:border-brand-teal-500 text-brand-teal-900 dark:text-white shadow-md ring-2 ring-brand-teal-500/15'
                    : 'bg-white/70 dark:bg-slate-900/50 border-slate-200 dark:border-slate-800 text-slate-600 dark:text-slate-400 hover:bg-white dark:hover:bg-slate-900 hover:text-slate-900 dark:hover:text-white'
                }`}
              >
                <div
                  className={`w-9 h-9 rounded-xl flex items-center justify-center shrink-0 ${
                    isActive
                      ? 'bg-[#083747] text-[#abc55f]'
                      : 'bg-slate-100 dark:bg-slate-800 text-slate-500 dark:text-slate-400'
                  }`}
                >
                  <Icon className="w-4 h-4" />
                </div>
                <span className="font-extrabold text-sm">{tabMeta[key].label}</span>
              </button>
            );
          })}
        </div>

        {/* Main Content Area */}
        <div className="mt-8 grid grid-cols-1 lg:grid-cols-4 gap-6 items-start">
          {/* Quick Navigation TOC */}
          <aside className="hidden lg:block sticky top-28 bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 p-5 shadow-2xs">
            <h2 className="text-xs font-black uppercase tracking-wider text-slate-400 dark:text-slate-500 mb-3">
              {loc('في هذه الصفحة', 'בעמוד זה', 'On this page')}
            </h2>
            <nav className="space-y-1.5">
              {doc.sections.map((sec) => (
                <a
                  key={sec.id}
                  href={`#${sec.id}`}
                  className="block text-xs font-semibold text-slate-600 dark:text-slate-300 hover:text-brand-teal-700 dark:hover:text-brand-teal-300 py-1 transition-colors leading-snug"
                >
                  {sec.heading}
                </a>
              ))}
            </nav>
          </aside>

          {/* Policy Sections */}
          <div className="lg:col-span-3 space-y-4">
            {doc.sections.map((sec) => (
              <section
                key={sec.id}
                id={sec.id}
                className="scroll-mt-28 bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 p-6 sm:p-7 shadow-2xs"
              >
                <h2 className="text-base sm:text-lg font-black text-slate-900 dark:text-white mb-2.5">
                  {sec.heading}
                </h2>
                <p className="text-sm text-slate-600 dark:text-slate-300 leading-relaxed whitespace-pre-line">
                  {sec.body}
                </p>
              </section>
            ))}

            {/* Contact Support Box */}
            <div className="rounded-2xl bg-[#f0f8fa] dark:bg-slate-900 border border-[#daf0f5] dark:border-slate-800 p-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
              <div>
                <h3 className="text-sm sm:text-base font-black text-[#083747] dark:text-teal-200">
                  {loc('هل لديك سؤال حول هذه السياسة؟', 'יש לכם שאלה לגבי מדיניות זו?', 'Have a question about this policy?')}
                </h3>
                <p className="text-xs sm:text-sm text-slate-600 dark:text-slate-400 mt-1">
                  {loc(
                    'يسعد فريق الدعم لدينا بمساعدتك في أي وقت.',
                    'צוות התמיכה שלנו כאן כדי לעזור בכל שאלה.',
                    'Our support team is happy to help with any questions.'
                  )}
                </p>
              </div>
              {config.contactEmail && (
                <a
                  href={`mailto:${config.contactEmail}`}
                  className="inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-xl bg-[#083747] hover:bg-[#0c4a60] text-white text-xs sm:text-sm font-bold shadow-sm transition-colors shrink-0"
                >
                  <Mail className="w-4 h-4 text-[#abc55f]" />
                  <span dir="ltr">{config.contactEmail}</span>
                </a>
              )}
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};

export default LegalPage;
