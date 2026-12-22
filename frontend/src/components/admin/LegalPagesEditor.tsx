import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  FileText,
  ShieldCheck,
  RefreshCcw,
  Save,
  ExternalLink,
  RotateCcw,
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { api } from '../../lib/api';
import { LanguagePref } from '../../types';
import {
  DEFAULT_LEGAL_PAGES,
  LEGAL_POLICY_ORDER,
  LegalPagesConfig,
  LegalPolicyKey,
  mergeLegalConfig,
} from '../../data/legalDefaults';
import { toast } from '../../store/toastStore';

interface LegalPagesEditorProps {
  uiLanguage: LanguagePref;
}

const POLICY_LABELS: Record<LegalPolicyKey, { en: string; he: string; ar: string; path: string }> = {
  terms: {
    en: 'Terms of Use',
    he: 'תנאי שימוש',
    ar: 'شروط الاستخدام',
    path: '/terms',
  },
  privacy: {
    en: 'Privacy Policy',
    he: 'מדיניות פרטיות',
    ar: 'سياسة الخصوصية',
    path: '/privacy',
  },
  refund: {
    en: 'Cancellation & Refund',
    he: 'ביטולים והחזרים',
    ar: 'الإلغاء والاسترداد',
    path: '/refund-policy',
  },
};

const POLICY_ICONS: Record<LegalPolicyKey, React.ComponentType<{ className?: string }>> = {
  terms: FileText,
  privacy: ShieldCheck,
  refund: RefreshCcw,
};

export const LegalPagesEditor: React.FC<LegalPagesEditorProps> = ({ uiLanguage }) => {
  const queryClient = useQueryClient();
  const isHe = uiLanguage === 'he';
  const isAr = uiLanguage === 'ar';
  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  const [activePolicy, setActivePolicy] = useState<LegalPolicyKey>('terms');
  const [editLang, setEditLang] = useState<LanguagePref>('en');
  const [form, setForm] = useState<LegalPagesConfig>(() => mergeLegalConfig(null));

  const { data: remoteConfig } = useQuery<Partial<LegalPagesConfig> | null>({
    queryKey: ['legalPagesConfigAdmin'],
    queryFn: async () => {
      const res = await api.get('/settings/legal-pages');
      return res.data?.config || null;
    },
    staleTime: 5 * 60 * 1000,
  });

  useEffect(() => {
    if (remoteConfig) {
      setForm(mergeLegalConfig(remoteConfig));
    }
  }, [remoteConfig]);

  const saveMutation = useMutation({
    mutationFn: async (payload: LegalPagesConfig) => {
      return api.put('/settings/legal-pages', payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['legalPagesConfigAdmin'] });
      queryClient.invalidateQueries({ queryKey: ['legalPagesConfig'] });
      toast.success(
        loc('تم حفظ ونشر صفحات السياسات بنجاح!', 'עמודי המדיניות נשמרו ופורסמו בהצלחה!', 'Legal pages saved and published!')
      );
    },
    onError: () => {
      toast.error(
        loc('فشل حفظ صفحات السياسات', 'שגיאה בשמירת עמודי המדיניות', 'Failed to save legal pages')
      );
    },
  });

  const currentDoc = form.pages[activePolicy][editLang];
  const isEditRtl = editLang === 'ar' || editLang === 'he';

  const updateDocField = (field: 'title' | 'subtitle' | 'lastUpdated', value: string) => {
    setForm((prev) => ({
      ...prev,
      pages: {
        ...prev.pages,
        [activePolicy]: {
          ...prev.pages[activePolicy],
          [editLang]: {
            ...prev.pages[activePolicy][editLang],
            [field]: value,
          },
        },
      },
    }));
  };

  const updateSection = (idx: number, field: 'heading' | 'body', value: string) => {
    setForm((prev) => {
      const nextSections = [...prev.pages[activePolicy][editLang].sections];
      nextSections[idx] = { ...nextSections[idx], [field]: value };
      return {
        ...prev,
        pages: {
          ...prev.pages,
          [activePolicy]: {
            ...prev.pages[activePolicy],
            [editLang]: {
              ...prev.pages[activePolicy][editLang],
              sections: nextSections,
            },
          },
        },
      };
    });
  };

  const resetCurrentToDefault = () => {
    setForm((prev) => ({
      ...prev,
      pages: {
        ...prev.pages,
        [activePolicy]: {
          ...prev.pages[activePolicy],
          [editLang]: DEFAULT_LEGAL_PAGES.pages[activePolicy][editLang],
        },
      },
    }));
  };

  return (
    <div className="bg-white dark:bg-slate-900 rounded-3xl p-6 border border-slate-200 dark:border-slate-800 shadow-xs space-y-5">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 border-b border-slate-100 dark:border-slate-800 pb-4">
        <div>
          <h2 className="text-base font-black text-slate-900 dark:text-white flex items-center gap-2">
            <ShieldCheck className="w-5 h-5 text-brand-teal-700 dark:text-brand-teal-400" />
            <span>
              {loc(
                'صفحات السياسات (شروط الاستخدام، الخصوصية، الإلغاء والاسترداد)',
                'עמודי מדיניות (תנאי שימוש, פרטיות, ביטולים והחזרים)',
                'Legal Pages (Terms, Privacy, Cancellation & Refund)'
              )}
            </span>
          </h2>
          <p className="text-xs text-slate-500 dark:text-slate-400 mt-1">
            {loc(
              'حرّر محتوى السياسات بالعربية والعبرية والإنجليزية وتظهر فوراً في الصفحة العامة وروابط التذييل.',
              'ערוך את תוכן המדיניות באנגלית, עברית וערבית — השינויים מתעדכנים מיד בעמוד הציבורי.',
              'Edit Terms, Privacy, and Refund content in English, Hebrew, and Arabic.'
            )}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Link
            to={POLICY_LABELS[activePolicy].path}
            target="_blank"
            className="inline-flex items-center gap-1.5 px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-bold text-slate-700 dark:text-slate-200 hover:bg-slate-50 dark:hover:bg-slate-800 transition-colors"
          >
            <ExternalLink className="w-3.5 h-3.5" />
            <span>{loc('معاينة', 'תצוגה מקדימה', 'Preview')}</span>
          </Link>
          <button
            type="button"
            onClick={() => saveMutation.mutate(form)}
            disabled={saveMutation.isPending}
            className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-700 text-white text-xs font-black shadow-xs transition-colors disabled:opacity-50 cursor-pointer"
          >
            <Save className="w-3.5 h-3.5" />
            <span>
              {saveMutation.isPending
                ? loc('جارٍ الحفظ...', 'שומר...', 'Saving...')
                : loc('حفظ السياسات', 'שמור מדיניות', 'Save Legal Pages')}
            </span>
          </button>
        </div>
      </div>

      {/* Global Controls */}
      <div className="grid sm:grid-cols-2 gap-4">
        <label className="flex items-center justify-between gap-3 p-3.5 rounded-2xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200/80 dark:border-slate-700 cursor-pointer">
          <div>
            <span className="block text-xs font-bold text-slate-800 dark:text-white">
              {loc('إظهار روابط السياسات في التذييل', 'הצג קישורי מדיניות בפוטר', 'Show legal links in footer')}
            </span>
            <span className="block text-[11px] text-slate-500 dark:text-slate-400">
              {loc('تفعيل أو إخفاء الروابط في أسفل الصفحة الرئيسية', 'הפעל או הסתר קישורים בתחתית עמוד הבית', 'Toggle links in the landing page footer')}
            </span>
          </div>
          <input
            type="checkbox"
            checked={form.enabled !== false}
            onChange={(e) => setForm({ ...form, enabled: e.target.checked })}
            className="w-4 h-4 accent-brand-teal-700"
          />
        </label>

        <div>
          <label className="block text-xs font-bold text-slate-600 dark:text-slate-300 mb-1">
            {loc('بريد التواصل القانوني / الدعم', 'אימייל תמיכה ומדיניות', 'Support / Contact Email')}
          </label>
          <input
            type="email"
            dir="ltr"
            value={form.contactEmail || ''}
            onChange={(e) => setForm({ ...form, contactEmail: e.target.value })}
            placeholder="support@engrew.com"
            className="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-white text-xs"
          />
        </div>
      </div>

      {/* Policy Selector + Language Switcher */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex flex-wrap gap-2">
          {LEGAL_POLICY_ORDER.map((key) => {
            const Icon = POLICY_ICONS[key];
            const active = activePolicy === key;
            return (
              <button
                key={key}
                type="button"
                onClick={() => setActivePolicy(key)}
                className={`inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-xs font-bold border transition-all cursor-pointer ${
                  active
                    ? 'bg-brand-teal-800 text-white border-brand-teal-800 shadow-xs'
                    : 'bg-slate-50 dark:bg-slate-800 text-slate-600 dark:text-slate-300 border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-700'
                }`}
              >
                <Icon className="w-3.5 h-3.5" />
                <span>{POLICY_LABELS[key][uiLanguage]}</span>
              </button>
            );
          })}
        </div>

        <div className="flex items-center gap-1.5 bg-slate-100 dark:bg-slate-800 p-1 rounded-xl self-start">
          {(['en', 'he', 'ar'] as LanguagePref[]).map((lang) => (
            <button
              key={lang}
              type="button"
              onClick={() => setEditLang(lang)}
              className={`px-3 py-1 rounded-lg text-xs font-bold transition-all cursor-pointer ${
                editLang === lang
                  ? 'bg-white dark:bg-slate-900 text-brand-teal-800 dark:text-white shadow-2xs'
                  : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-white'
              }`}
            >
              {lang === 'en' ? 'EN' : lang === 'he' ? 'עב' : 'عر'}
            </button>
          ))}
        </div>
      </div>

      {/* Editor Fields */}
      <div className="space-y-4 pt-2" dir={isEditRtl ? 'rtl' : 'ltr'}>
        <div className="grid sm:grid-cols-2 gap-3">
          <div>
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-300 mb-1">
              {loc('عنوان الصفحة', 'כותרת העמוד', 'Page Title')}
            </label>
            <input
              type="text"
              value={currentDoc.title}
              onChange={(e) => updateDocField('title', e.target.value)}
              className="w-full px-3.5 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-white text-xs"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-300 mb-1">
              {loc('تاريخ آخر تحديث', 'תאריך עדכון אחרון', 'Last Updated')}
            </label>
            <input
              type="text"
              value={currentDoc.lastUpdated}
              onChange={(e) => updateDocField('lastUpdated', e.target.value)}
              className="w-full px-3.5 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-white text-xs"
            />
          </div>
        </div>

        <div>
          <label className="block text-xs font-semibold text-slate-600 dark:text-slate-300 mb-1">
            {loc('الوصف المختصر', 'תיאור קצר', 'Subtitle')}
          </label>
          <input
            type="text"
            value={currentDoc.subtitle}
            onChange={(e) => updateDocField('subtitle', e.target.value)}
            className="w-full px-3.5 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 text-slate-900 dark:text-white text-xs"
          />
        </div>

        <div className="space-y-3">
          {currentDoc.sections.map((sec, idx) => (
            <div
              key={sec.id}
              className="p-4 rounded-2xl bg-slate-50/80 dark:bg-slate-800/40 border border-slate-200/80 dark:border-slate-700/80 space-y-2"
            >
              <input
                type="text"
                value={sec.heading}
                onChange={(e) => updateSection(idx, 'heading', e.target.value)}
                className="w-full px-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-900 dark:text-white text-xs font-bold"
              />
              <textarea
                rows={3}
                value={sec.body}
                onChange={(e) => updateSection(idx, 'body', e.target.value)}
                className="w-full px-3 py-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-700 dark:text-slate-200 text-xs leading-relaxed"
              />
            </div>
          ))}
        </div>

        <div className="flex justify-end">
          <button
            type="button"
            onClick={resetCurrentToDefault}
            className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-[11px] font-bold text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white transition-colors cursor-pointer"
          >
            <RotateCcw className="w-3.5 h-3.5" />
            <span>{loc('استعادة النص الافتراضي لهذه اللغة', 'שחזר ברירת מחדל לשפה זו', 'Reset default text for this language')}</span>
          </button>
        </div>
      </div>
    </div>
  );
};

export default LegalPagesEditor;
