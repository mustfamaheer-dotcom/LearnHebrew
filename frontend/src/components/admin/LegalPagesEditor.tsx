import React, { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  FileText,
  ShieldCheck,
  RefreshCcw,
  Save,
  ExternalLink,
  RotateCcw,
  Plus,
  Trash2,
  ArrowUp,
  ArrowDown,
  Cookie,
  Accessibility,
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
  cookies: {
    en: 'Cookies',
    he: 'עוגיות',
    ar: 'ملفات الارتباط',
    path: '/cookies',
  },
  accessibility: {
    en: 'Accessibility',
    he: 'נגישות',
    ar: 'إمكانية الوصول',
    path: '/accessibility',
  },
};

const POLICY_ICONS: Record<LegalPolicyKey, React.ComponentType<{ className?: string }>> = {
  terms: FileText,
  privacy: ShieldCheck,
  refund: RefreshCcw,
  cookies: Cookie,
  accessibility: Accessibility,
};

const LANG_OPTIONS: { code: LanguagePref; label: string; name: string }[] = [
  { code: 'en', label: 'EN', name: 'English' },
  { code: 'he', label: 'עב', name: 'עברית' },
  { code: 'ar', label: 'عر', name: 'العربية' },
];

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

  const addSection = () => {
    setForm((prev) => {
      const currentSections = prev.pages[activePolicy][editLang].sections;
      const nextIndex = currentSections.length + 1;
      const newSection = {
        id: `section-${Date.now()}-${Math.random().toString(36).slice(2, 6)}`,
        heading:
          editLang === 'ar'
            ? `بند جديد ${nextIndex}`
            : editLang === 'he'
            ? `סעיף חדש ${nextIndex}`
            : `New Section ${nextIndex}`,
        body: '',
      };
      return {
        ...prev,
        pages: {
          ...prev.pages,
          [activePolicy]: {
            ...prev.pages[activePolicy],
            [editLang]: {
              ...prev.pages[activePolicy][editLang],
              sections: [...currentSections, newSection],
            },
          },
        },
      };
    });
  };

  const deleteSection = (idx: number) => {
    setForm((prev) => {
      const nextSections = prev.pages[activePolicy][editLang].sections.filter((_, i) => i !== idx);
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

  const moveSection = (idx: number, direction: -1 | 1) => {
    setForm((prev) => {
      const nextSections = [...prev.pages[activePolicy][editLang].sections];
      const targetIdx = idx + direction;
      if (targetIdx < 0 || targetIdx >= nextSections.length) return prev;
      [nextSections[idx], nextSections[targetIdx]] = [nextSections[targetIdx], nextSections[idx]];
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
    <div className="space-y-6">
      {/* Top Action Header Card */}
      <div className="bg-white dark:bg-slate-900 rounded-3xl p-5 sm:p-6 border border-slate-200 dark:border-slate-800 shadow-xs space-y-5">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
          <div className="space-y-1">
            <h2 className="text-base sm:text-lg font-black text-slate-900 dark:text-white flex items-center gap-2">
              <ShieldCheck className="w-5 h-5 text-brand-teal-700 dark:text-brand-teal-400 shrink-0" />
              <span>
                {loc(
                  'صفحات السياسات القانونية',
                  'עמודי מדיניות ותנאים',
                  'Legal & Policy Pages'
                )}
              </span>
            </h2>
            <p className="text-xs text-slate-500 dark:text-slate-400">
              {loc(
                'إضافة أو تعديل أو حذف بنود شروط الاستخدام والخصوصية والإلغاء والاسترداد بكل اللغات.',
                'הוסף, ערוך או מחק סעיפים עבור תנאי שימוש, פרטיות וביטולים והחזרים בכל השפות.',
                'Add, edit, reorder, or delete points for Terms, Privacy, and Cancellation & Refund in all languages.'
              )}
            </p>
          </div>

          <div className="flex flex-wrap items-center gap-2 shrink-0">
            <Link
              to={POLICY_LABELS[activePolicy].path}
              target="_blank"
              className="inline-flex items-center gap-1.5 px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-bold text-slate-700 dark:text-slate-200 hover:bg-slate-50 dark:hover:bg-slate-800 transition-colors"
            >
              <ExternalLink className="w-3.5 h-3.5" />
              <span>{loc('معاينة', 'תצוגה מקדימה', 'Preview')}</span>
            </Link>
            <button
              type="button"
              onClick={() => saveMutation.mutate(form)}
              disabled={saveMutation.isPending}
              className="inline-flex items-center gap-1.5 px-4 py-2.5 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-700 text-white text-xs font-black shadow-xs transition-colors disabled:opacity-50 cursor-pointer"
            >
              <Save className="w-3.5 h-3.5" />
              <span>
                {saveMutation.isPending
                  ? loc('جارٍ الحفظ...', 'שומר...', 'Saving...')
                  : loc('حفظ ونشر', 'שמור ופרסם', 'Save & Publish')}
              </span>
            </button>
          </div>
        </div>

        {/* Footer Visibility Toggle */}
        <label className="flex items-center justify-between gap-4 px-4 py-3 rounded-2xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200/80 dark:border-slate-700 cursor-pointer">
          <div>
            <span className="block text-xs font-bold text-slate-800 dark:text-white">
              {loc('إظهار روابط السياسات في الفوتر', 'הצג קישורי מדיניות בפוטר', 'Show legal links in footer')}
            </span>
            <span className="block text-[11px] text-slate-500 dark:text-slate-400">
              {loc('تفعيل أو إخفاء روابط شروط الاستخدام والخصوصية والاسترداد في أسفل الموقع', 'הצג או הסתר קישורים בתחתית האתר', 'Toggle Terms, Privacy, and Refund links in the site footer')}
            </span>
          </div>
          <input
            type="checkbox"
            checked={form.enabled !== false}
            onChange={(e) => setForm({ ...form, enabled: e.target.checked })}
            className="w-4 h-4 accent-brand-teal-700 shrink-0"
          />
        </label>

        {/* Unified Policy & Language Toolbar */}
        <div className="flex flex-col md:flex-row md:items-center justify-between gap-3 pt-1 border-t border-slate-100 dark:border-slate-800">
          <div className="flex flex-wrap gap-2 pt-3 md:pt-2">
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
                      ? 'bg-[#062934] text-white border-[#062934] shadow-xs'
                      : 'bg-slate-50 dark:bg-slate-800 text-slate-600 dark:text-slate-300 border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-700'
                  }`}
                >
                  <Icon className={`w-3.5 h-3.5 ${active ? 'text-brand-olive-300' : ''}`} />
                  <span>{POLICY_LABELS[key][uiLanguage]}</span>
                </button>
              );
            })}
          </div>

          <div className="flex items-center gap-1 bg-slate-100 dark:bg-slate-800 p-1 rounded-xl self-start md:mt-2">
            {LANG_OPTIONS.map((lang) => (
              <button
                key={lang.code}
                type="button"
                onClick={() => setEditLang(lang.code)}
                title={lang.name}
                className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all cursor-pointer ${
                  editLang === lang.code
                    ? 'bg-white dark:bg-slate-900 text-brand-teal-800 dark:text-white shadow-2xs'
                    : 'text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-white'
                }`}
              >
                {lang.label}
              </button>
            ))}
          </div>
        </div>
      </div>

      {/* Section 1: Page Header Info */}
      <div
        className="bg-white dark:bg-slate-900 rounded-3xl p-5 sm:p-6 border border-slate-200 dark:border-slate-800 shadow-xs space-y-4"
        dir={isEditRtl ? 'rtl' : 'ltr'}
      >
        <h3 className="text-xs font-black uppercase tracking-wider text-brand-teal-700 dark:text-brand-teal-400">
          {loc('معلومات الصفحة الرئيسية', 'פרטי כותרת העמוד', 'Page Header Details')}
        </h3>

        <div className="grid sm:grid-cols-2 gap-4">
          <div>
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-300 mb-1.5">
              {loc('عنوان الصفحة', 'כותרת העמוד', 'Page Title')}
            </label>
            <input
              type="text"
              value={currentDoc.title}
              onChange={(e) => updateDocField('title', e.target.value)}
              className="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50/50 dark:bg-slate-800 text-slate-900 dark:text-white text-xs sm:text-sm font-semibold focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30"
            />
          </div>
          <div>
            <label className="block text-xs font-semibold text-slate-600 dark:text-slate-300 mb-1.5">
              {loc('تاريخ آخر تحديث', 'תאריך עדכון אחרון', 'Last Updated')}
            </label>
            <input
              type="text"
              value={currentDoc.lastUpdated}
              onChange={(e) => updateDocField('lastUpdated', e.target.value)}
              className="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50/50 dark:bg-slate-800 text-slate-900 dark:text-white text-xs sm:text-sm focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30"
            />
          </div>
        </div>

        <div>
          <label className="block text-xs font-semibold text-slate-600 dark:text-slate-300 mb-1.5">
            {loc('الوصف المختصر', 'תיאור קצר', 'Subtitle')}
          </label>
          <input
            type="text"
            value={currentDoc.subtitle}
            onChange={(e) => updateDocField('subtitle', e.target.value)}
            className="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50/50 dark:bg-slate-800 text-slate-900 dark:text-white text-xs sm:text-sm focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30"
          />
        </div>
      </div>

      {/* Section 2: Policy Points / Clauses (Add, Edit, Reorder, Delete) */}
      <div
        className="bg-white dark:bg-slate-900 rounded-3xl p-5 sm:p-6 border border-slate-200 dark:border-slate-800 shadow-xs space-y-4"
        dir={isEditRtl ? 'rtl' : 'ltr'}
      >
        <div className="flex flex-wrap items-center justify-between gap-3 pb-3 border-b border-slate-100 dark:border-slate-800">
          <div className="flex items-center gap-2.5">
            <h3 className="text-xs font-black uppercase tracking-wider text-brand-teal-700 dark:text-brand-teal-400">
              {loc('بنود ونقاط السياسة', 'סעיפי המדיניות', 'Policy Points')}
            </h3>
            <span className="px-2 py-0.5 rounded-full bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300 text-[11px] font-bold">
              {currentDoc.sections.length}{' '}
              {loc('بند', 'סעיפים', currentDoc.sections.length === 1 ? 'point' : 'points')}
            </span>
          </div>

          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={resetCurrentToDefault}
              className="inline-flex items-center gap-1.5 px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-[11px] font-bold text-slate-500 hover:text-slate-800 dark:text-slate-400 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800 transition-colors cursor-pointer"
            >
              <RotateCcw className="w-3.5 h-3.5" />
              <span>{loc('استعادة الافتراضي', 'שחזר ברירת מחדל', 'Reset Default')}</span>
            </button>
            <button
              type="button"
              onClick={addSection}
              className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl bg-brand-olive-500 hover:bg-brand-olive-400 text-slate-950 text-xs font-black shadow-2xs transition-all cursor-pointer"
            >
              <Plus className="w-4 h-4" />
              <span>{loc('إضافة بند', 'הוסף סעיף', 'Add Point')}</span>
            </button>
          </div>
        </div>

        {currentDoc.sections.length === 0 ? (
          <div className="rounded-2xl border border-dashed border-slate-300 dark:border-slate-700 p-8 text-center space-y-3">
            <p className="text-xs sm:text-sm text-slate-500 dark:text-slate-400">
              {loc('لا توجد بنود حالياً. اضغط لإضافة أول بند.', 'אין סעיפים עדיין. לחץ להוספת הסעיף הראשון.', 'No points yet. Click below to add your first point.')}
            </p>
            <button
              type="button"
              onClick={addSection}
              className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-700 text-white text-xs font-bold cursor-pointer"
            >
              <Plus className="w-4 h-4" />
              <span>{loc('إضافة بند جديد', 'הוסף סעיף חדש', 'Add First Point')}</span>
            </button>
          </div>
        ) : (
          <div className="grid grid-cols-1 xl:grid-cols-2 gap-4">
            {currentDoc.sections.map((sec, idx) => (
              <div
                key={sec.id}
                className="p-4 sm:p-5 rounded-2xl bg-slate-50/80 dark:bg-slate-800/40 border border-slate-200/80 dark:border-slate-700/80 space-y-3 flex flex-col"
              >
                {/* Card Toolbar: Number + Reorder + Delete */}
                <div className="flex items-center justify-between gap-2">
                  <span className="inline-flex items-center justify-center px-2.5 py-1 rounded-lg bg-brand-teal-100/80 dark:bg-brand-teal-950 text-brand-teal-800 dark:text-brand-teal-300 font-mono font-black text-xs">
                    {String(idx + 1).padStart(2, '0')}
                  </span>

                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => moveSection(idx, -1)}
                      disabled={idx === 0}
                      title={loc('تحريك لأعلى', 'הזז למעלה', 'Move up')}
                      className="p-1.5 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-500 hover:text-slate-800 dark:hover:text-white disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer"
                    >
                      <ArrowUp className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => moveSection(idx, 1)}
                      disabled={idx === currentDoc.sections.length - 1}
                      title={loc('تحريك لأسفل', 'הזז למטה', 'Move down')}
                      className="p-1.5 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-500 hover:text-slate-800 dark:hover:text-white disabled:opacity-30 disabled:cursor-not-allowed transition-colors cursor-pointer"
                    >
                      <ArrowDown className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => deleteSection(idx)}
                      title={loc('حذف البند', 'מחק סעיף', 'Delete point')}
                      className="p-1.5 rounded-lg border border-rose-200 dark:border-rose-900/60 bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 hover:bg-rose-100 dark:hover:bg-rose-900/60 transition-colors cursor-pointer"
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                  </div>
                </div>

                <div>
                  <label className="block text-[11px] font-bold text-slate-500 dark:text-slate-400 mb-1">
                    {loc('عنوان البند', 'כותרת הסעיף', 'Point Title')}
                  </label>
                  <input
                    type="text"
                    value={sec.heading}
                    onChange={(e) => updateSection(idx, 'heading', e.target.value)}
                    className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-900 dark:text-white text-xs sm:text-sm font-bold focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30"
                  />
                </div>

                <div className="flex-1 flex flex-col">
                  <label className="block text-[11px] font-bold text-slate-500 dark:text-slate-400 mb-1">
                    {loc('نص البند', 'תוכן הסעיף', 'Point Content')}
                  </label>
                  <textarea
                    rows={4}
                    value={sec.body}
                    onChange={(e) => updateSection(idx, 'body', e.target.value)}
                    className="w-full flex-1 px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-slate-700 dark:text-slate-200 text-xs sm:text-sm leading-relaxed focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30"
                  />
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
};

export default LegalPagesEditor;
