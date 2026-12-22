import React, { useEffect } from 'react';
import { Link } from 'react-router-dom';
import { ArrowLeft, ArrowRight, Compass, Home, Award } from 'lucide-react';
import { useAuthStore } from '../store/authStore';
import { SiteFooter } from '../components/common/SiteFooter';
import { LanguagePref } from '../types';

export const NotFoundPage: React.FC = () => {
  const language = useAuthStore((s) => s.language) as LanguagePref;
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const isRtl = isAr || isHe;
  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  useEffect(() => {
    document.title = loc('404 — الصفحة غير موجودة · Engrew', '404 — העמוד לא נמצא · Engrew', '404 — Page Not Found · Engrew');
  }, [language]);

  const BackIcon = isRtl ? ArrowRight : ArrowLeft;

  return (
    <div
      className="w-full min-h-[calc(100vh-5rem)] flex flex-col justify-between bg-slate-50 dark:bg-slate-950"
      dir={isRtl ? 'rtl' : 'ltr'}
    >
      <section className="relative flex-1 flex items-center justify-center overflow-hidden px-4 py-16 sm:py-24">
        <div className="absolute inset-0 bg-gradient-to-b from-brand-teal-50/70 via-white to-slate-50 dark:from-brand-teal-950/30 dark:via-slate-950 dark:to-slate-950 pointer-events-none" />
        <div className="absolute inset-0 bg-[linear-gradient(to_right,#0c4a6008_1px,transparent_1px),linear-gradient(to_bottom,#0c4a6008_1px,transparent_1px)] dark:bg-[linear-gradient(to_right,#ffffff06_1px,transparent_1px),linear-gradient(to_bottom,#ffffff06_1px,transparent_1px)] bg-[size:3.5rem_3.5rem] [mask-image:radial-gradient(ellipse_65%_65%_at_50%_40%,#000_40%,transparent_100%)] pointer-events-none" />

        <div className="relative z-10 max-w-xl mx-auto text-center space-y-6">
          <div className="inline-flex items-center justify-center w-16 h-16 rounded-3xl bg-[#062934] text-brand-olive-300 shadow-lg border border-brand-teal-800/40">
            <Compass className="w-8 h-8" />
          </div>

          <div className="space-y-2">
            <span className="inline-block text-6xl sm:text-7xl font-black tracking-tight text-brand-teal-900 dark:text-teal-200 font-mono">
              404
            </span>
            <h1 className="text-2xl sm:text-3xl font-black text-slate-900 dark:text-white tracking-tight">
              {loc('الصفحة غير موجودة', 'העמוד שחיפשתם לא נמצא', 'Page Not Found')}
            </h1>
            <p className="text-sm sm:text-base text-slate-600 dark:text-slate-300 leading-relaxed max-w-md mx-auto">
              {loc(
                'الرابط الذي فتحته غير متاح أو تم نقله. يمكنك العودة إلى الرئيسية أو بدء اختبار تحديد المستوى.',
                'הקישור שפתחתם אינו קיים או הועבר למקום אחר. תוכלו לחזור לדף הבית או להתחיל במבחן מיקום.',
                'The page you are looking for does not exist or may have been moved. Head back home or take a quick placement test.'
              )}
            </p>
          </div>

          <div className="flex flex-wrap items-center justify-center gap-3 pt-2">
            <Link
              to="/"
              className="inline-flex items-center gap-2 px-6 py-3 rounded-2xl bg-[#062934] hover:bg-brand-teal-900 text-white font-extrabold text-sm shadow-md transition-all hover:scale-[1.02]"
            >
              <Home className="w-4 h-4 text-brand-olive-300" />
              <span>{loc('العودة إلى الرئيسية', 'חזרה לדף הבית', 'Back to Home')}</span>
            </Link>
            <Link
              to="/placement-test"
              className="inline-flex items-center gap-2 px-6 py-3 rounded-2xl bg-white dark:bg-slate-900 hover:bg-slate-50 dark:hover:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-800 dark:text-white font-bold text-sm shadow-2xs transition-all"
            >
              <Award className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400" />
              <span>{loc('اختبار تحديد المستوى', 'מבחן מיקום', 'Placement Test')}</span>
              <BackIcon className="w-4 h-4 opacity-70 rotate-180" />
            </Link>
          </div>
        </div>
      </section>

      <SiteFooter showLegalLinks />
    </div>
  );
};

export default NotFoundPage;
