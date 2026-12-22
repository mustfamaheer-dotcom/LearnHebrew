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
  Clock,
  Globe2,
  CheckCircle2,
} from 'lucide-react';
import { api } from '../lib/api';
import { SiteFooter } from '../components/common/SiteFooter';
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
    { label: string; icon: React.ComponentType<{ className?: string }> }
  > = {
    terms: {
      label: loc('شروط الاستخدام', 'תנאי שימוש', 'Terms of Use'),
      icon: FileText,
    },
    privacy: {
      label: loc('سياسة الخصوصية', 'מדיניות פרטיות', 'Privacy Policy'),
      icon: ShieldCheck,
    },
    refund: {
      label: loc('الإلغاء والاسترداد', 'ביטולים והחזרים', 'Cancellation & Refund'),
      icon: RefreshCcw,
    },
  };

  const BackIcon = isRtl ? ArrowRight : ArrowLeft;

  const handleSelectPolicy = (key: LegalPolicyKey) => {
    navigate(SECTION_PATH_MAP[key]);
  };

  // Strip leading numeric prefix like "1. " so we never show double numbers
  const stripNumberPrefix = (heading: string) => heading.replace(/^\d+[\.\-\)]\s*/, '').trim();

  return (
    <div
      className="w-full max-w-full overflow-x-hidden bg-slate-50 dark:bg-slate-950"
      dir={isRtl ? 'rtl' : 'ltr'}
    >
      {/* FLUSH COMPACT HERO (Sits directly below the Navbar spacer with zero gap) */}
      <section className="relative overflow-hidden border-b border-slate-200/80 dark:border-slate-800/80">
        <div className="absolute inset-0 bg-gradient-to-b from-brand-teal-50/80 via-white to-white dark:from-brand-teal-950/30 dark:via-slate-950 dark:to-slate-950 pointer-events-none" />
        <div className="absolute inset-0 bg-[linear-gradient(to_right,#0c4a6008_1px,transparent_1px),linear-gradient(to_bottom,#0c4a6008_1px,transparent_1px)] dark:bg-[linear-gradient(to_right,#ffffff06_1px,transparent_1px),linear-gradient(to_bottom,#ffffff06_1px,transparent_1px)] bg-[size:3.5rem_3.5rem] [mask-image:radial-gradient(ellipse_75%_80%_at_50%_0%,#000_40%,transparent_100%)] pointer-events-none" />

        <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 pt-6 pb-8 sm:pt-8 sm:pb-10 relative z-10">
          {/* Top Utility Row */}
          <div className="print:hidden flex items-center justify-between gap-3 mb-6">
            <Link
              to="/"
              className="inline-flex items-center gap-1.5 text-xs sm:text-sm font-bold text-slate-600 dark:text-slate-300 hover:text-brand-teal-800 dark:hover:text-brand-teal-300 transition-colors"
            >
              <BackIcon className="w-4 h-4" />
              <span>{loc('العودة إلى الرئيسية', 'חזרה לדף הבית', 'Back to Home')}</span>
            </Link>

            <button
              type="button"
              onClick={() => window.print()}
              className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700 text-xs font-bold text-slate-600 dark:text-slate-300 hover:border-brand-teal-400 hover:text-brand-teal-800 dark:hover:text-brand-teal-300 transition-all cursor-pointer"
            >
              <Printer className="w-3.5 h-3.5" />
              <span>{loc('طباعة', 'הדפסה', 'Print')}</span>
            </button>
          </div>

          {/* Title & Inline Metadata */}
          <div className="flex flex-col gap-3 max-w-3xl text-start">
            <div className="inline-flex self-start items-center gap-1.5 px-2.5 py-0.5 rounded-full bg-brand-olive-100/90 dark:bg-brand-olive-950/80 border border-brand-olive-300/60 dark:border-brand-olive-800 text-brand-olive-900 dark:text-brand-olive-300 text-[10px] sm:text-[11px] font-black uppercase tracking-wider">
              <span className="w-1.5 h-1.5 rounded-full bg-emerald-500" />
              <span>{loc('المركز القانوني والسياسات', 'מרכז משפטי ומדיניות', 'Legal & Policies Center')}</span>
            </div>

            <h1 className="text-3xl sm:text-4xl lg:text-[2.75rem] font-black text-slate-900 dark:text-white tracking-tight leading-tight">
              {doc.title}
            </h1>

            <p className="text-sm sm:text-base text-slate-600 dark:text-slate-300 leading-relaxed max-w-2xl">
              {doc.subtitle}
            </p>

            {/* Compact Meta Row */}
            <div className="flex flex-wrap items-center gap-x-5 gap-y-2 pt-2 text-xs text-slate-500 dark:text-slate-400">
              <span className="inline-flex items-center gap-1.5 font-semibold">
                <Clock className="w-3.5 h-3.5 text-brand-teal-700 dark:text-brand-teal-400" />
                {loc('آخر تحديث:', 'עודכן לאחרונה:', 'Last updated:')}{' '}
                <strong className="text-slate-800 dark:text-slate-200">{doc.lastUpdated}</strong>
              </span>
              <span className="inline-flex items-center gap-1.5 font-semibold">
                <Globe2 className="w-3.5 h-3.5 text-brand-teal-700 dark:text-brand-teal-400" />
                {loc('العربية · العبرية · الإنجليزية', 'עברית · ערבית · אנגלית', 'English · Hebrew · Arabic')}
              </span>
              <span className="inline-flex items-center gap-1.5 font-semibold">
                <CheckCircle2 className="w-3.5 h-3.5 text-brand-olive-600 dark:text-brand-olive-400" />
                {loc('دفع حسب الباقة · بدون اشتراك', 'תשלום לפי חבילה · ללא הוראת קבע', 'Pay per package · No subscription')}
              </span>
            </div>
          </div>

          {/* Segmented Policy Switcher Bar */}
          <div className="print:hidden mt-7 inline-flex flex-wrap items-center gap-1.5 p-1.5 rounded-2xl bg-slate-100/90 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800">
            {LEGAL_POLICY_ORDER.map((key) => {
              const meta = tabMeta[key];
              const Icon = meta.icon;
              const isActive = key === activePolicy;
              return (
                <button
                  key={key}
                  type="button"
                  onClick={() => handleSelectPolicy(key)}
                  className={`inline-flex items-center gap-2 px-4 py-2 rounded-xl text-xs sm:text-sm font-bold transition-all cursor-pointer ${
                    isActive
                      ? 'bg-[#062934] text-white shadow-sm'
                      : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-white/70 dark:hover:bg-slate-800/70'
                  }`}
                >
                  <Icon className={`w-4 h-4 ${isActive ? 'text-brand-olive-300' : ''}`} />
                  <span>{meta.label}</span>
                </button>
              );
            })}
          </div>
        </div>
      </section>

      {/* MAIN EDITORIAL DOCUMENT LAYOUT */}
      <section className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-8 sm:py-12">
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start">
          {/* Left Sticky Table of Contents */}
          <aside className="print:hidden hidden lg:block lg:col-span-3 sticky top-24">
            <div className="rounded-2xl bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 p-5 shadow-2xs">
              <h2 className="text-[11px] font-black uppercase tracking-wider text-slate-400 dark:text-slate-500 mb-3">
                {loc('محتويات الصفحة', 'בעמוד זה', 'On this page')}
              </h2>
              <nav className="space-y-1">
                {doc.sections.map((sec, idx) => (
                  <a
                    key={sec.id}
                    href={`#${sec.id}`}
                    className="flex items-start gap-2 text-xs font-semibold text-slate-600 dark:text-slate-300 hover:text-brand-teal-800 dark:hover:text-brand-teal-300 py-1.5 rounded-lg hover:bg-slate-50 dark:hover:bg-slate-800/60 px-2 -mx-2 transition-colors leading-snug"
                  >
                    <span className="font-mono text-[11px] font-bold text-brand-teal-700 dark:text-brand-teal-400 shrink-0 mt-0.5">
                      {String(idx + 1).padStart(2, '0')}
                    </span>
                    <span>{stripNumberPrefix(sec.heading)}</span>
                  </a>
                ))}
              </nav>
            </div>
          </aside>

          {/* Right Unified Document Sheet */}
          <div className="lg:col-span-9 space-y-6">
            <div className="rounded-3xl bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 shadow-xs divide-y divide-slate-100 dark:divide-slate-800/80 overflow-hidden">
              {doc.sections.map((sec, idx) => (
                <article
                  key={sec.id}
                  id={sec.id}
                  className="scroll-mt-24 p-6 sm:p-8 transition-colors hover:bg-slate-50/40 dark:hover:bg-slate-800/20"
                >
                  <div className="flex items-start gap-4">
                    <span className="inline-flex items-center justify-center w-8 h-8 rounded-xl bg-brand-teal-50 dark:bg-brand-teal-950/70 border border-brand-teal-200/70 dark:border-brand-teal-800/70 text-brand-teal-800 dark:text-brand-teal-300 font-mono font-black text-xs shrink-0 mt-0.5">
                      {String(idx + 1).padStart(2, '0')}
                    </span>
                    <div className="min-w-0 flex-1 space-y-2 text-start">
                      <h2 className="text-base sm:text-lg font-black text-slate-900 dark:text-white leading-snug">
                        {stripNumberPrefix(sec.heading)}
                      </h2>
                      <p className="text-sm text-slate-600 dark:text-slate-300 leading-[1.8] whitespace-pre-line max-w-3xl">
                        {sec.body}
                      </p>
                    </div>
                  </div>
                </article>
              ))}
            </div>

            {/* Clean Bottom CTA Strip */}
            <div className="print:hidden rounded-2xl bg-gradient-to-r from-[#062934] via-brand-teal-950 to-[#0c4a60] text-white p-6 sm:p-7 flex flex-col sm:flex-row sm:items-center justify-between gap-4 shadow-md border border-brand-teal-800/40">
              <div className="space-y-1 text-start">
                <h3 className="text-base sm:text-lg font-black">
                  {loc('جاهز لبدء رحلتك التعليمية؟', 'מוכנים להתחיל ללמוד?', 'Ready to start learning?')}
                </h3>
                <p className="text-xs sm:text-sm text-brand-teal-100/90">
                  {loc(
                    'ابدأ باختبار تحديد المستوى ومن هناك نختار لك المعلم المناسب.',
                    'התחילו במבחן מיקום ומשם נתאים לכם מורה ותוכנית אישית.',
                    'Take a quick placement test and we’ll match you with the right teacher.'
                  )}
                </p>
              </div>
              <Link
                to="/placement-test"
                className="inline-flex items-center justify-center gap-2 px-5 py-3 rounded-xl bg-brand-olive-500 hover:bg-brand-olive-400 text-slate-950 font-black text-xs sm:text-sm shadow-sm transition-all shrink-0"
              >
                <span>{loc('اختبار تحديد المستوى', 'מבחן מיקום', 'Placement Test')}</span>
                <ArrowRight className="w-4 h-4 rtl:rotate-180" />
              </Link>
            </div>
          </div>
        </div>
      </section>

      {/* ALIGNED SHARED FOOTER */}
      <SiteFooter
        showLegalLinks={config.enabled !== false}
        activeLegalPolicy={activePolicy}
      />
    </div>
  );
};

export default LegalPage;
