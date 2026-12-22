import React from 'react';
import { Link } from 'react-router-dom';
import { Globe2, Mail, ShieldCheck } from 'lucide-react';
import { useAuthStore } from '../../store/authStore';
import { LanguagePref } from '../../types';
import { formatWhatsAppUrl } from '../../utils/whatsapp';
import {
  WhatsAppIcon,
  InstagramIcon,
  YouTubeIcon,
  TikTokIcon,
  FacebookIcon,
} from './SocialIcons';
import { LegalPolicyKey } from '../../data/legalDefaults';

export interface FooterSocials {
  whatsapp?: string;
  youtube?: string;
  tiktok?: string;
  facebook?: string;
  instagram?: string;
}

interface SiteFooterProps {
  socials?: FooterSocials;
  showLegalLinks?: boolean;
  contactEmail?: string;
  activeLegalPolicy?: LegalPolicyKey;
}

const hasSocialLink = (url?: string) => Boolean(url && String(url).trim().length > 0);
const formatSocialUrl = (url?: string) => {
  if (!url) return '#';
  const trimmed = String(url).trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) return trimmed;
  return `https://${trimmed}`;
};

export const SiteFooter: React.FC<SiteFooterProps> = ({
  socials,
  showLegalLinks = true,
  contactEmail,
  activeLegalPolicy,
}) => {
  const language = useAuthStore((s) => s.language) as LanguagePref;
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const isRtl = isAr || isHe;
  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  const hasAnySocials = Boolean(
    socials &&
      (hasSocialLink(socials.whatsapp) ||
        hasSocialLink(socials.youtube) ||
        hasSocialLink(socials.tiktok) ||
        hasSocialLink(socials.facebook) ||
        hasSocialLink(socials.instagram))
  );

  const legalLinkClass = (key: LegalPolicyKey) =>
    `text-xs sm:text-sm transition-colors inline-flex items-center gap-1.5 ${
      activeLegalPolicy === key
        ? 'font-bold text-brand-teal-800 dark:text-brand-teal-300'
        : 'text-slate-600 dark:text-slate-400 hover:text-brand-teal-700 dark:hover:text-brand-teal-300'
    }`;

  return (
    <footer
      dir={isRtl ? 'rtl' : 'ltr'}
      className="border-t border-slate-200/80 dark:border-slate-800/80 bg-white/70 dark:bg-slate-950/70 backdrop-blur-md w-full min-w-0"
    >
      <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 pt-12 sm:pt-14 pb-8">
        {/* Main Structured Columns */}
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-12 gap-8 lg:gap-10 pb-10 border-b border-slate-200/70 dark:border-slate-800/80">
          {/* Column 1: Brand & Socials */}
          <div className="sm:col-span-2 lg:col-span-4 space-y-4 text-start">
            <Link to="/" className="inline-flex items-center gap-3 group">
              <div className="p-1.5 rounded-xl bg-slate-50 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 shadow-2xs group-hover:border-brand-teal-300 transition-colors">
                <img
                  src="/logo.png"
                  alt="Engrew"
                  className="w-8 h-8 object-contain"
                  loading="lazy"
                  decoding="async"
                />
              </div>
              <div className="flex items-center gap-1.5">
                <span className="font-black text-xl tracking-tight text-brand-teal-900 dark:text-brand-teal-100">
                  Engrew
                </span>
                <span className="w-2 h-2 rounded-full bg-brand-olive-500" />
              </div>
            </Link>

            <p className="text-xs sm:text-sm text-slate-600 dark:text-slate-400 leading-relaxed max-w-sm">
              {loc(
                'أكاديمية متخصصة في تعليم اللغتين الإنجليزية والعبرية بحصص فردية 1-على-1 ومنهج مبني مسبقاً.',
                'אקדמיה מובילה ללימוד אנגלית ועברית בשיעורים פרטיים 1 על 1 עם תוכנית מובנית מראש.',
                'Premier academy for 1-on-1 live English and Hebrew lessons with a structured, pre-built curriculum.'
              )}
            </p>

            {hasAnySocials && socials && (
              <div className="flex items-center gap-2 pt-1">
                {hasSocialLink(socials.whatsapp) && (
                  <a
                    href={formatWhatsAppUrl(socials.whatsapp)}
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label="WhatsApp"
                    className="w-9 h-9 rounded-xl bg-slate-50 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 flex items-center justify-center text-slate-600 dark:text-slate-300 hover:text-emerald-600 hover:border-emerald-300 transition-colors"
                  >
                    <WhatsAppIcon className="w-4 h-4" />
                  </a>
                )}
                {hasSocialLink(socials.youtube) && (
                  <a
                    href={formatSocialUrl(socials.youtube)}
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label="YouTube"
                    className="w-9 h-9 rounded-xl bg-slate-50 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 flex items-center justify-center text-slate-600 dark:text-slate-300 hover:text-rose-600 hover:border-rose-300 transition-colors"
                  >
                    <YouTubeIcon className="w-4 h-4" />
                  </a>
                )}
                {hasSocialLink(socials.tiktok) && (
                  <a
                    href={formatSocialUrl(socials.tiktok)}
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label="TikTok"
                    className="w-9 h-9 rounded-xl bg-slate-50 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 flex items-center justify-center text-slate-600 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white hover:border-slate-400 transition-colors"
                  >
                    <TikTokIcon className="w-4 h-4" />
                  </a>
                )}
                {hasSocialLink(socials.facebook) && (
                  <a
                    href={formatSocialUrl(socials.facebook)}
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label="Facebook"
                    className="w-9 h-9 rounded-xl bg-slate-50 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 flex items-center justify-center text-slate-600 dark:text-slate-300 hover:text-blue-600 hover:border-blue-300 transition-colors"
                  >
                    <FacebookIcon className="w-4 h-4" />
                  </a>
                )}
                {hasSocialLink(socials.instagram) && (
                  <a
                    href={formatSocialUrl(socials.instagram)}
                    target="_blank"
                    rel="noopener noreferrer"
                    aria-label="Instagram"
                    className="w-9 h-9 rounded-xl bg-slate-50 dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 flex items-center justify-center text-slate-600 dark:text-slate-300 hover:text-pink-600 hover:border-pink-300 transition-colors"
                  >
                    <InstagramIcon className="w-4 h-4" />
                  </a>
                )}
              </div>
            )}
          </div>

          {/* Column 2: Platform Links */}
          <div className="lg:col-span-3 space-y-3.5 text-start">
            <h3 className="text-xs font-black uppercase tracking-wider text-slate-900 dark:text-white">
              {loc('المنصة', 'הפלטפורמה', 'Platform')}
            </h3>
            <ul className="space-y-2.5 text-xs sm:text-sm text-slate-600 dark:text-slate-400">
              <li>
                <Link to="/" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                  {loc('الرئيسية', 'דף הבית', 'Home')}
                </Link>
              </li>
              <li>
                <Link to="/#tracks" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                  {loc('المسارات', 'המסלולים', 'Tracks')}
                </Link>
              </li>
              <li>
                <Link to="/#how-it-works" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                  {loc('كيف تعمل المنصة', 'איך זה עובד', 'How It Works')}
                </Link>
              </li>
              <li>
                <Link to="/#packages" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                  {loc('الباقات والأسعار', 'חבילות ומחירים', 'Packages & Pricing')}
                </Link>
              </li>
              <li>
                <Link to="/placement-test" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                  {loc('اختبار تحديد المستوى', 'מבחן מיקום', 'Placement Test')}
                </Link>
              </li>
            </ul>
          </div>

          {/* Column 3: Legal & Policies */}
          {showLegalLinks && (
            <div className="lg:col-span-3 space-y-3.5 text-start">
              <h3 className="text-xs font-black uppercase tracking-wider text-slate-900 dark:text-white">
                {loc('الشروط والسياسات', 'מדיניות ותנאים', 'Legal & Policies')}
              </h3>
              <ul className="space-y-2.5">
                <li>
                  <Link to="/terms" className={legalLinkClass('terms')}>
                    {loc('شروط الاستخدام', 'תנאי שימוש', 'Terms of Use')}
                  </Link>
                </li>
                <li>
                  <Link to="/privacy" className={legalLinkClass('privacy')}>
                    {loc('سياسة الخصوصية', 'מדיניות פרטיות', 'Privacy Policy')}
                  </Link>
                </li>
                <li>
                  <Link to="/refund-policy" className={legalLinkClass('refund')}>
                    {loc('الإلغاء والاسترداد', 'ביטולים והחזרים', 'Cancellation & Refund')}
                  </Link>
                </li>
              </ul>
            </div>
          )}

          {/* Column 4: Account & Support */}
          <div className={`${showLegalLinks ? 'lg:col-span-2' : 'lg:col-span-5'} space-y-3.5 text-start`}>
            <h3 className="text-xs font-black uppercase tracking-wider text-slate-900 dark:text-white">
              {loc('الدعم والحساب', 'תמיכה וחשבון', 'Support')}
            </h3>
            <ul className="space-y-2.5 text-xs sm:text-sm text-slate-600 dark:text-slate-400">
              <li>
                <Link to="/login" className="hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors">
                  {loc('تسجيل الدخول', 'התחברות', 'Sign In')}
                </Link>
              </li>
              {contactEmail && (
                <li>
                  <a
                    href={`mailto:${contactEmail}`}
                    className="inline-flex items-center gap-1.5 hover:text-brand-teal-700 dark:hover:text-brand-teal-300 transition-colors"
                  >
                    <Mail className="w-3.5 h-3.5 shrink-0 text-brand-teal-600 dark:text-brand-teal-400" />
                    <span dir="ltr" className="truncate">{contactEmail}</span>
                  </a>
                </li>
              )}
              {socials && hasSocialLink(socials.whatsapp) && (
                <li>
                  <a
                    href={formatWhatsAppUrl(socials.whatsapp)}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="inline-flex items-center gap-1.5 hover:text-emerald-600 dark:hover:text-emerald-400 transition-colors"
                  >
                    <WhatsAppIcon className="w-3.5 h-3.5 shrink-0" />
                    <span>{loc('تواصل عبر واتساب', 'וואטסאפ', 'WhatsApp Support')}</span>
                  </a>
                </li>
              )}
            </ul>
          </div>
        </div>

        {/* Bottom Copyright & Security Bar */}
        <div className="pt-6 flex flex-col sm:flex-row items-center justify-between gap-3 text-xs text-slate-500 dark:text-slate-400">
          <p className="text-center sm:text-start">
            {loc(
              `© ${new Date().getFullYear()} أكاديمية إنجرو للغة العبرية والإنجليزية. جميع الحقوق محفوظة.`,
              `© ${new Date().getFullYear()} Engrew Hebrew & English Academy. כל הזכויות שמורות.`,
              `© ${new Date().getFullYear()} Engrew Hebrew & English Academy. All rights reserved.`
            )}
          </p>

          <div className="flex flex-wrap items-center justify-center gap-4 text-[11px] font-semibold text-slate-500 dark:text-slate-400">
            <span className="inline-flex items-center gap-1.5">
              <ShieldCheck className="w-3.5 h-3.5 text-emerald-600 dark:text-emerald-400" />
              {loc('اتصال آمن ومشفر', 'חיבור מאובטח ומוצפן', 'Secure Encrypted Cloud')}
            </span>
            <span className="inline-flex items-center gap-1.5">
              <Globe2 className="w-3.5 h-3.5 text-brand-teal-600 dark:text-brand-teal-400" />
              {loc('توقيت إسرائيل (IST)', 'שעון ישראל (IST)', 'Israel Timing (IST)')}
            </span>
          </div>
        </div>
      </div>
    </footer>
  );
};

export default SiteFooter;
