import React, { useState, useMemo } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import {
  Film,
  Plus,
  Play,
  Trash2,
  Edit2,
  ExternalLink,
  CheckCircle,
  Check,
  Eye,
  EyeOff,
  Sparkles,
  X,
  AlertCircle,
  Loader2,
  ArrowUpDown,
  Heart,
  Layers,
  ChevronUp,
  ChevronDown,
  Video,
  Filter,
  Search,
} from 'lucide-react';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { PageHeaderBanner } from '../common/PageHeaderBanner';
import { toast } from '../../store/toastStore';
import { confirmDialog } from '../../store/confirmDialogStore';

export interface PracticeShortAdmin {
  id: string;
  title: string;
  titleHe?: string;
  titleAr?: string;
  description?: string;
  descriptionHe?: string;
  descriptionAr?: string;
  videoUrl: string;
  googleDriveId?: string;
  thumbnailUrl?: string;
  levelId?: string | null;
  levelCode?: string | null;
  levelCodes?: string[];
  languageTrack?: string;
  durationSeconds?: number;
  sortOrder: number;
  isActive: boolean;
  viewCount: number;
  likeCount: number;
  tags: string[];
  level?: {
    id: string;
    code: string;
    labelEn: string;
    labelHe: string;
  };
  createdBy?: {
    id: string;
    firstName: string;
    lastName: string;
    email: string;
  };
}

export interface LanguageTrackOption {
  id: string;
  badge: string;
  color: string;
  getName: (isAr: boolean, isHe: boolean) => string;
  getDescription: (isAr: boolean, isHe: boolean) => string;
}

export const LANGUAGE_TRACKS: LanguageTrackOption[] = [
  {
    id: 'AR_HE',
    badge: '🇸🇦 ➔ 🇮🇱',
    color: 'border-emerald-500 bg-emerald-50 dark:bg-emerald-950/40 text-emerald-800 dark:text-emerald-200',
    getName: (isAr, isHe) => (isAr ? 'من العربية إلى العبرية' : isHe ? 'מערבית לעברית' : 'Arabic to Hebrew'),
    getDescription: (isAr, isHe) =>
      isAr ? 'للناطقين بالعربية لتعلم العبرية' : isHe ? 'לדוברי ערבית הלומדים עברית' : 'For Arabic speakers learning Hebrew',
  },
  {
    id: 'HE_EN',
    badge: '🇮🇱 ➔ 🇬🇧',
    color: 'border-blue-500 bg-blue-50 dark:bg-blue-950/40 text-blue-800 dark:text-blue-200',
    getName: (isAr, isHe) => (isAr ? 'من العبرية إلى الإنجليزية' : isHe ? 'מעברית לאנגלית' : 'Hebrew to English'),
    getDescription: (isAr, isHe) =>
      isAr ? 'للناطقين بالعبرية لتعلم الإنجليزية' : isHe ? 'לדוברי עברית הלומדים אנגלית' : 'For Hebrew speakers learning English',
  },
  {
    id: 'AR_EN',
    badge: '🇸🇦 ➔ 🇬🇧',
    color: 'border-purple-500 bg-purple-50 dark:bg-purple-950/40 text-purple-800 dark:text-purple-200',
    getName: (isAr, isHe) => (isAr ? 'من العربية إلى الإنجليزية' : isHe ? 'מערבית לאנגלית' : 'Arabic to English'),
    getDescription: (isAr, isHe) =>
      isAr ? 'للناطقين بالعربية لتعلم الإنجليزية' : isHe ? 'לדוברי ערבית הלומדים אנגלית' : 'For Arabic speakers learning English',
  },
  {
    id: 'ALL',
    badge: '🌐 ALL',
    color: 'border-slate-500 bg-slate-50 dark:bg-slate-800 text-slate-800 dark:text-slate-200',
    getName: (isAr, isHe) => (isAr ? 'متاح للجميع' : isHe ? 'כל המסלולים' : 'All Tracks'),
    getDescription: (isAr, isHe) =>
      isAr ? 'يظهر لجميع الطلاب' : isHe ? 'מוצג לכל התלמידים' : 'Visible to all students',
  },
];

export const AVAILABLE_CEFR_LEVELS = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

export const ShortsManagementTab: React.FC = () => {
  const { language } = useTranslation();
  const queryClient = useQueryClient();
  const isAr = language === 'ar';
  const isHe = language === 'he';

  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingShort, setEditingShort] = useState<PracticeShortAdmin | null>(null);
  const [previewVideoUrl, setPreviewVideoUrl] = useState<string | null>(null);

  // Filters State
  const [selectedLevel, setSelectedLevel] = useState<string>('ALL');
  const [selectedTrack, setSelectedTrack] = useState<string>('ALL');
  const [searchQuery, setSearchQuery] = useState<string>('');

  // Form State
  const [formData, setFormData] = useState<Partial<PracticeShortAdmin>>({
    title: '',
    titleHe: '',
    titleAr: '',
    description: '',
    descriptionHe: '',
    descriptionAr: '',
    videoUrl: '',
    thumbnailUrl: '',
    levelCode: 'ALL',
    levelId: null,
    durationSeconds: 30,
    sortOrder: 0,
    isActive: true,
  });

  // Fetch all levels for dropdown
  const { data: levelsData } = useQuery({
    queryKey: ['adminLevelsList'],
    queryFn: async () => {
      const res = await api.get('/levels');
      return res.data?.levels || res.data || [];
    },
  });

  // Fetch admin shorts list
  const { data: shorts = [], isLoading } = useQuery<PracticeShortAdmin[]>({
    queryKey: ['adminPracticeShorts'],
    queryFn: async () => {
      const res = await api.get('/shorts/admin/all');
      return res.data?.shorts || [];
    },
  });

  // Calculate shorts count per level
  const levelCounts = useMemo(() => {
    const counts: Record<string, number> = { ALL: shorts.length };
    AVAILABLE_CEFR_LEVELS.forEach((lvl) => {
      counts[lvl] = shorts.filter((s) => {
        const lvls = s.levelCodes?.length ? s.levelCodes : [s.levelCode || 'ALL'];
        return lvls.includes(lvl) || lvls.includes('ALL');
      }).length;
    });
    return counts;
  }, [shorts]);

  // Filtered shorts memo
  const filteredShorts = useMemo(() => {
    return shorts.filter((short) => {
      // 1. Level filter
      if (selectedLevel !== 'ALL') {
        const levels = short.levelCodes?.length
          ? short.levelCodes
          : short.levelCode
          ? [short.levelCode]
          : ['ALL'];
        if (!levels.includes(selectedLevel) && !levels.includes('ALL')) {
          return false;
        }
      }

      // 2. Track filter
      if (selectedTrack !== 'ALL') {
        if (
          short.languageTrack &&
          short.languageTrack !== selectedTrack &&
          short.languageTrack !== 'ALL'
        ) {
          return false;
        }
      }

      // 3. Search query
      if (searchQuery.trim()) {
        const q = searchQuery.toLowerCase().trim();
        const match =
          short.title?.toLowerCase().includes(q) ||
          short.titleAr?.toLowerCase().includes(q) ||
          short.titleHe?.toLowerCase().includes(q) ||
          short.description?.toLowerCase().includes(q);
        if (!match) return false;
      }

      return true;
    });
  }, [shorts, selectedLevel, selectedTrack, searchQuery]);

  // Extract drive ID for preview
  const extractDriveId = (url: string) => {
    if (!url) return null;
    const match = url.match(/\/file\/d\/([a-zA-Z0-9_-]+)/) || url.match(/[?&]id=([a-zA-Z0-9_-]+)/);
    return match ? match[1] : null;
  };

  const previewDriveId = extractDriveId(formData.videoUrl || '');

  // Save / Update mutation
  const saveMutation = useMutation({
    mutationFn: async (payload: Partial<PracticeShortAdmin>) => {
      if (editingShort) {
        return api.put(`/shorts/${editingShort.id}`, payload);
      }
      return api.post('/shorts', payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['adminPracticeShorts'] });
      queryClient.invalidateQueries({ queryKey: ['studentPracticeShorts'] });
      setIsModalOpen(false);
      setEditingShort(null);
      resetForm();
      toast.success(
        isHe
          ? editingShort ? 'הסרטון עודכן בהצלחה' : 'הסרטון פורסם בהצלחה'
          : isAr
          ? editingShort ? 'تم تحديث المقطع بنجاح' : 'تم نشر المقطع بنجاح'
          : editingShort ? 'Short updated successfully' : 'Short created successfully'
      );
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.error || 'Failed to save practice short');
    },
  });

  // Delete mutation
  const deleteMutation = useMutation({
    mutationFn: async (id: string) => {
      return api.delete(`/shorts/${id}`);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['adminPracticeShorts'] });
      queryClient.invalidateQueries({ queryKey: ['studentPracticeShorts'] });
      toast.success(isHe ? 'הסרטון הוסר' : isAr ? 'تم حذف المقطع' : 'Short removed');
    },
    onError: (err: any) => {
      toast.error(err.response?.data?.error || 'Failed to delete short');
    },
  });

  // Toggle active mutation
  const toggleActiveMutation = useMutation({
    mutationFn: async ({ id, isActive }: { id: string; isActive: boolean }) => {
      return api.put(`/shorts/${id}`, { isActive });
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['adminPracticeShorts'] });
      queryClient.invalidateQueries({ queryKey: ['studentPracticeShorts'] });
    },
  });

  // Reorder mutation
  const reorderMutation = useMutation({
    mutationFn: async (items: { id: string; sortOrder: number }[]) => {
      return api.post('/shorts/admin/reorder', { items });
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['adminPracticeShorts'] });
      queryClient.invalidateQueries({ queryKey: ['studentPracticeShorts'] });
      toast.success(isHe ? 'סדר הסרטונים נשמר' : isAr ? 'تم حفظ الترتيب' : 'Sort order updated');
    },
  });

  const resetForm = () => {
    const defaultLevel = selectedLevel !== 'ALL' ? selectedLevel : 'ALL';
    const defaultTrack = selectedTrack !== 'ALL' ? selectedTrack : 'AR_HE';
    setFormData({
      title: '',
      titleHe: '',
      titleAr: '',
      description: '',
      descriptionHe: '',
      descriptionAr: '',
      videoUrl: '',
      thumbnailUrl: '',
      levelCode: defaultLevel,
      levelCodes: [defaultLevel],
      languageTrack: defaultTrack,
      levelId: null,
      durationSeconds: 30,
      sortOrder: (shorts.length || 0) + 1,
      isActive: true,
    });
  };

  const handleOpenAdd = () => {
    setEditingShort(null);
    resetForm();
    setIsModalOpen(true);
  };

  const handleOpenEdit = (short: PracticeShortAdmin) => {
    setEditingShort(short);
    let initialLevels = short.levelCodes || [];
    if (initialLevels.length === 0 && short.levelCode) {
      initialLevels = [short.levelCode];
    }
    if (initialLevels.length === 0) {
      initialLevels = ['ALL'];
    }
    setFormData({
      title: short.title,
      titleHe: short.titleHe || '',
      titleAr: short.titleAr || '',
      description: short.description || '',
      descriptionHe: short.descriptionHe || '',
      descriptionAr: short.descriptionAr || '',
      videoUrl: short.videoUrl,
      thumbnailUrl: short.thumbnailUrl || '',
      levelCode: short.levelCode || 'ALL',
      levelCodes: initialLevels,
      languageTrack: short.languageTrack || 'ALL',
      levelId: short.levelId || null,
      durationSeconds: short.durationSeconds || 30,
      sortOrder: short.sortOrder || 0,
      isActive: short.isActive,
    });
    setIsModalOpen(true);
  };

  const handleDelete = async (short: PracticeShortAdmin) => {
    const displayTitle = (isAr ? short.titleAr : isHe ? short.titleHe : short.title) || short.title;
    const confirmed = await confirmDialog({
      title: isAr ? 'حذف مقطع التدريب' : isHe ? 'מחיקת סרטון תרגול' : 'Delete Practice Short',
      message: isAr
        ? `هل أنت متأكد من رغبتك في حذف مقطع "${displayTitle}" نهائياً؟`
        : isHe
        ? `האם אתה בטוח שברצונך למחוק את הסרטון "${displayTitle}" לצמיתות?`
        : `Are you sure you want to permanently delete "${displayTitle}"?`,
      confirmText: isAr ? 'حذف نهائياً' : isHe ? 'מחק לצמיתות' : 'Delete Permanently',
      cancelText: isAr ? 'إلغاء' : isHe ? 'ביטול' : 'Cancel',
      variant: 'danger',
    });
    if (confirmed) {
      deleteMutation.mutate(short.id);
    }
  };

  const handleMoveOrder = (index: number, direction: 'up' | 'down') => {
    const targetIndex = direction === 'up' ? index - 1 : index + 1;
    if (targetIndex < 0 || targetIndex >= shorts.length) return;

    const newShorts = [...shorts];
    const [moved] = newShorts.splice(index, 1);
    newShorts.splice(targetIndex, 0, moved);

    const reordered = newShorts.map((s, idx) => ({ id: s.id, sortOrder: idx + 1 }));
    reorderMutation.mutate(reordered);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();

    const currentTitle = isAr ? formData.titleAr : isHe ? formData.titleHe : formData.title;
    const fallbackTitle = currentTitle || formData.title || formData.titleAr || formData.titleHe;

    if (!fallbackTitle?.trim()) {
      toast.error(
        isAr ? 'يرجى إدخال عنوان للمقطع' : isHe ? 'אנא הזן כותרת לסרטון' : 'Title is required'
      );
      return;
    }
    if (!formData.videoUrl?.trim()) {
      toast.error(
        isAr
          ? 'يرجى إدخال رابط فيديو Google Drive'
          : isHe
          ? 'אנא הזן קישור ל-Google Drive'
          : 'Google Drive video link is required'
      );
      return;
    }

    const payload: Partial<PracticeShortAdmin> = {
      ...formData,
      title: (formData.title?.trim() || fallbackTitle).trim(),
      titleAr: formData.titleAr?.trim() || (isAr ? fallbackTitle.trim() : undefined),
      titleHe: formData.titleHe?.trim() || (isHe ? fallbackTitle.trim() : undefined),
    };

    saveMutation.mutate(payload);
  };

  return (
    <div className="space-y-6">
      {/* Header Banner */}
      <PageHeaderBanner
        badgeIcon={Film}
        badgeText={isHe ? 'סרטונים לתרגול • Learn in Shorts' : isAr ? 'فيديوهات للتدريب • Shorts' : 'Learn in Shorts • Practice Feed'}
        statusText={`${shorts.length} ${isHe ? 'סרטונים במערכת' : isAr ? 'مقطع مسجل' : 'Shorts Active'}`}
        title={
          isHe
            ? 'ניהול סרטונים לתרגול (Shorts / Reels)'
            : isAr
            ? 'إدارة مقاطع التدريب السريعة (Learn in Shorts)'
            : 'Practice Shorts & Reels Management'
        }
        description={
          isHe
            ? 'העלה ונהל סרטוני תרגול מ-Google Drive בפורמט Reels / TikTok עם שיוך לרמות לימוד, תמונות ממוזערות וסדר הופעה לתלמידים.'
            : isAr
            ? 'أضف ونظّم مقاطع الفيديو التدريبية من Google Drive بأسلوب Reels / TikTok، وحدد المستوى الدراسي المطلوب والصورة المصغرة وترتيب العرض للطلاب.'
            : 'Manage bite-sized vertical video lessons powered by Google Drive links. Configure multi-lingual titles, CEFR levels, custom thumbnails, and live playback queues.'
        }
        action={
          <div className="flex flex-wrap items-center gap-2">
            <button
              type="button"
              onClick={handleOpenAdd}
              className="px-4 py-2.5 bg-gradient-to-r from-emerald-500 to-teal-600 hover:from-emerald-600 hover:to-teal-700 text-white font-black text-xs rounded-xl shadow-md transition-all active:scale-95 flex items-center gap-1.5 cursor-pointer"
            >
              <Plus className="w-4 h-4" />
              <span>{isHe ? 'הוסף סרטון חדש' : isAr ? 'إضافة مقطع جديد' : 'Add New Short'}</span>
            </button>
          </div>
        }
      />

      {/* 1. Level & Language Track Filter Bar */}
      <div className="p-4 sm:p-5 rounded-3xl bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 shadow-xs space-y-3.5">
        {/* Top Row: Level Tabs + Live Search */}
        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-3">
          {/* Level Chips */}
          <div className="flex items-center gap-1.5 overflow-x-auto pb-1 lg:pb-0 scrollbar-none">
            <span className="text-xs font-bold text-slate-500 dark:text-slate-400 flex items-center gap-1.5 shrink-0 me-1">
              <Filter className="w-3.5 h-3.5 text-brand-teal-600 dark:text-teal-400" />
              <span>{isAr ? 'المستوى:' : isHe ? 'רמה:' : 'Level:'}</span>
            </span>
            <button
              type="button"
              onClick={() => setSelectedLevel('ALL')}
              className={`px-3 py-1.5 rounded-xl text-xs font-black transition-all shrink-0 cursor-pointer flex items-center gap-1.5 ${
                selectedLevel === 'ALL'
                  ? 'bg-brand-teal-800 dark:bg-teal-700 text-white shadow-xs'
                  : 'bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 dark:hover:bg-slate-750 text-slate-700 dark:text-slate-300'
              }`}
            >
              <span>{isAr ? 'الكل' : isHe ? 'הכל' : 'All'}</span>
              <span className={`text-[10px] px-1.5 py-0.2 rounded-full font-bold ${
                selectedLevel === 'ALL'
                  ? 'bg-white/20 text-white'
                  : 'bg-slate-200 dark:bg-slate-700 text-slate-600 dark:text-slate-400'
              }`}>
                {shorts.length}
              </span>
            </button>
            {AVAILABLE_CEFR_LEVELS.map((lvl) => {
              const count = levelCounts[lvl] || 0;
              const isSelected = selectedLevel === lvl;
              return (
                <button
                  type="button"
                  key={lvl}
                  onClick={() => setSelectedLevel(lvl)}
                  className={`px-3 py-1.5 rounded-xl text-xs font-black transition-all shrink-0 cursor-pointer flex items-center gap-1.5 ${
                    isSelected
                      ? 'bg-brand-teal-800 dark:bg-teal-700 text-white shadow-xs'
                      : 'bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 dark:hover:bg-slate-750 text-slate-700 dark:text-slate-300'
                  }`}
                >
                  <span>{lvl}</span>
                  <span className={`text-[10px] px-1.5 py-0.2 rounded-full font-bold ${
                    isSelected
                      ? 'bg-white/20 text-white'
                      : count > 0
                      ? 'bg-emerald-100 dark:bg-emerald-950/60 text-emerald-800 dark:text-emerald-300'
                      : 'bg-slate-200 dark:bg-slate-700 text-slate-500'
                  }`}>
                    {count}
                  </span>
                </button>
              );
            })}
          </div>

          {/* Search Box */}
          <div className="relative min-w-[220px]">
            <Search className="w-3.5 h-3.5 absolute start-3 top-1/2 -translate-y-1/2 text-slate-400" />
            <input
              type="text"
              value={searchQuery}
              onChange={(e) => setSearchQuery(e.target.value)}
              placeholder={isAr ? 'بحث سريع بالعنوان...' : isHe ? 'חיפוש סרטון...' : 'Search shorts...'}
              className="w-full ps-9 pe-3 py-1.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold text-slate-900 dark:text-white placeholder:text-slate-400 focus:ring-2 focus:ring-brand-teal-500 outline-none"
            />
          </div>
        </div>

        {/* Bottom Row: Language Tracks Filter */}
        <div className="flex items-center gap-2 pt-2.5 border-t border-slate-100 dark:border-slate-800 overflow-x-auto scrollbar-none">
          <span className="text-xs font-bold text-slate-500 dark:text-slate-400 flex items-center gap-1.5 shrink-0 me-1">
            <Layers className="w-3.5 h-3.5 text-brand-teal-600 dark:text-teal-400" />
            <span>{isAr ? 'المسار التعليمي:' : isHe ? 'מסלול לימוד:' : 'Language Track:'}</span>
          </span>
          {LANGUAGE_TRACKS.map((t) => {
            const isSelected = selectedTrack === t.id;
            return (
              <button
                type="button"
                key={t.id}
                onClick={() => setSelectedTrack(t.id)}
                className={`px-3 py-1 rounded-xl text-xs font-bold transition-all shrink-0 cursor-pointer flex items-center gap-1.5 ${
                  isSelected
                    ? 'bg-slate-900 dark:bg-white text-white dark:text-slate-900 shadow-xs'
                    : 'bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 dark:hover:bg-slate-750 text-slate-600 dark:text-slate-400'
                }`}
              >
                <span>{t.badge}</span>
                <span>{t.getName(isAr, isHe)}</span>
              </button>
            );
          })}

          {(selectedLevel !== 'ALL' || selectedTrack !== 'ALL' || searchQuery.trim()) && (
            <button
              type="button"
              onClick={() => {
                setSelectedLevel('ALL');
                setSelectedTrack('ALL');
                setSearchQuery('');
              }}
              className="ms-auto text-xs font-bold text-slate-500 hover:text-rose-500 dark:hover:text-rose-400 flex items-center gap-1 shrink-0 px-2 py-1 transition-colors cursor-pointer"
            >
              <X className="w-3.5 h-3.5" />
              <span>{isAr ? 'إعادة ضبط' : isHe ? 'איפוס' : 'Reset'}</span>
            </button>
          )}
        </div>
      </div>

      {/* Grid of Shorts */}
      {isLoading ? (
        <div className="p-12 rounded-3xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 text-center">
          <Loader2 className="w-8 h-8 animate-spin text-brand-teal-600 mx-auto mb-2" />
          <p className="text-xs font-semibold text-slate-500">
            {isHe ? 'טוען סרטוני תרגול...' : isAr ? 'جاري تحميل المقاطع...' : 'Loading practice shorts...'}
          </p>
        </div>
      ) : shorts.length === 0 ? (
        <div className="p-12 rounded-3xl bg-white dark:bg-slate-900 border-2 border-dashed border-slate-200 dark:border-slate-800 text-center space-y-3">
          <div className="w-16 h-16 rounded-2xl bg-brand-teal-50 dark:bg-brand-teal-950/60 text-brand-teal-600 flex items-center justify-center mx-auto">
            <Film className="w-8 h-8" />
          </div>
          <div className="space-y-1">
            <h3 className="text-base font-bold text-slate-900 dark:text-white">
              {isHe ? 'טרם נוספו סרטוני תרגול' : isAr ? 'لم تتم إضافة مقاطع حتى الآن' : 'No Practice Shorts Yet'}
            </h3>
            <p className="text-xs text-slate-500 dark:text-slate-400 max-w-sm mx-auto">
              {isHe
                ? 'לחץ על "הוסף סרטון חדש" והדבק קישור Google Drive ליצירת סרטון התרגול הראשון.'
                : isAr
                ? 'اضغط على "إضافة مقطع جديد" وألصق رابط Google Drive لإنشاء أول مقطع تيك توك تعليمي.'
                : 'Click "Add New Short" to paste your first Google Drive video link and publish it to the student feed.'}
            </p>
          </div>
          <button
            type="button"
            onClick={handleOpenAdd}
            className="px-4 py-2 bg-brand-teal-600 hover:bg-brand-teal-700 text-white font-bold text-xs rounded-xl shadow-xs transition-all cursor-pointer"
          >
            {isHe ? 'הוסף סרטון ראשון' : isAr ? 'أضف أول مقطع' : 'Create First Short'}
          </button>
        </div>
      ) : filteredShorts.length === 0 ? (
        <div className="p-12 rounded-3xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 text-center space-y-3">
          <div className="w-14 h-14 rounded-2xl bg-amber-50 dark:bg-amber-950/40 text-amber-600 flex items-center justify-center mx-auto">
            <Film className="w-7 h-7" />
          </div>
          <div className="space-y-1">
            <h3 className="text-sm font-bold text-slate-900 dark:text-white">
              {isAr
                ? `لا توجد مقاطع مسجلة في المستوى ${selectedLevel !== 'ALL' ? selectedLevel : ''} حالياً`
                : isHe
                ? `לא נמצאו סרטונים ברמה ${selectedLevel !== 'ALL' ? selectedLevel : ''}`
                : `No shorts found matching current filters`}
            </h3>
            <p className="text-xs text-slate-500 dark:text-slate-400 max-w-md mx-auto">
              {isAr
                ? 'يمكنك البدء برفع مقاطع فيديو لهذا المستوى مباشرة بالضغط على الزر أدناه.'
                : isHe
                ? 'באפשרותך להתחיל להעלות סרטונים לרמה זו כעת.'
                : 'Start uploading videos for this level right now.'}
            </p>
          </div>
          <div className="flex items-center justify-center gap-2 pt-1">
            <button
              type="button"
              onClick={handleOpenAdd}
              className="px-4 py-2 bg-brand-teal-800 hover:bg-brand-teal-900 text-white font-bold text-xs rounded-xl shadow-xs transition-all cursor-pointer flex items-center gap-1.5"
            >
              <Plus className="w-4 h-4" />
              <span>
                {isAr
                  ? `رفع مقطع جديد للمستوى ${selectedLevel !== 'ALL' ? selectedLevel : ''}`
                  : isHe
                  ? `הוסף סרטון לרמה ${selectedLevel !== 'ALL' ? selectedLevel : ''}`
                  : 'Add Short to this Level'}
              </span>
            </button>
            <button
              type="button"
              onClick={() => {
                setSelectedLevel('ALL');
                setSelectedTrack('ALL');
                setSearchQuery('');
              }}
              className="px-3 py-2 bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 text-slate-700 dark:text-slate-300 font-bold text-xs rounded-xl transition-all cursor-pointer"
            >
              {isAr ? 'عرض جميع المستويات' : isHe ? 'הצג הכל' : 'View All'}
            </button>
          </div>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
          {filteredShorts.map((short, idx) => {
            const driveId = short.googleDriveId || extractDriveId(short.videoUrl);
            const thumbUrl =
              short.thumbnailUrl ||
              (driveId ? `https://drive.google.com/thumbnail?id=${driveId}&sz=w800` : null);

            return (
              <div
                key={short.id}
                className={`group rounded-2xl border transition-all duration-200 overflow-hidden flex flex-col justify-between ${
                  short.isActive
                    ? 'bg-white dark:bg-slate-900 border-slate-200 dark:border-slate-800 hover:shadow-lg'
                    : 'bg-slate-50 dark:bg-slate-900/60 border-slate-200/60 dark:border-slate-800/60 opacity-75'
                }`}
              >
                {/* Thumbnail / Video Preview Area (9:16 Aspect ratio container) */}
                <div className="relative aspect-[9/14] bg-slate-950 overflow-hidden flex items-center justify-center">
                  {thumbUrl ? (
                    <img
                      src={thumbUrl}
                      alt={short.title}
                      className="w-full h-full object-cover transition-transform duration-300 group-hover:scale-105"
                      onError={(e) => {
                        (e.target as HTMLElement).style.display = 'none';
                      }}
                    />
                  ) : null}

                  {/* Dark Gradient Overlay */}
                  <div className="absolute inset-0 bg-gradient-to-t from-black/80 via-black/20 to-black/40 pointer-events-none" />

                  {/* Top Badges */}
                  <div className="absolute top-2.5 inset-x-2.5 flex items-center justify-between gap-1 z-10 flex-wrap">
                    <span className="px-2 py-0.5 rounded-full bg-black/60 backdrop-blur-md border border-white/20 text-white font-mono font-bold text-[10px]">
                      #{short.sortOrder || idx + 1}
                    </span>

                    <div className="flex items-center gap-1">
                      {short.languageTrack && short.languageTrack !== 'ALL' && (
                        <span className="px-2 py-0.5 rounded-full bg-blue-600/90 text-white font-bold text-[10px] shadow-xs">
                          {short.languageTrack === 'AR_HE' ? '🇸🇦 AR➔HE' : short.languageTrack === 'HE_EN' ? '🇮🇱 HE➔EN' : '🇸🇦 AR➔EN'}
                        </span>
                      )}
                      <span className="px-2 py-0.5 rounded-full bg-emerald-500/90 text-white font-black text-[10px] shadow-xs">
                        {short.levelCodes && short.levelCodes.length > 0 ? short.levelCodes.join(', ') : short.levelCode || 'ALL'}
                      </span>
                    </div>
                  </div>

                  {/* Center Play Button (Triggers Video Preview Modal) */}
                  <button
                    type="button"
                    onClick={() => {
                      const finalUrl = driveId
                        ? `https://drive.google.com/file/d/${driveId}/preview`
                        : short.videoUrl;
                      setPreviewVideoUrl(finalUrl);
                    }}
                    className="w-12 h-12 rounded-full bg-white/20 hover:bg-white/40 text-white backdrop-blur-md border border-white/30 flex items-center justify-center shadow-lg transition-transform group-hover:scale-110 active:scale-95 cursor-pointer z-10"
                    title={isHe ? 'צפה בתצוגה מקדימה' : 'Preview Short'}
                  >
                    <Play className="w-5 h-5 fill-current ml-0.5" />
                  </button>

                  {/* Bottom Video Meta info */}
                  <div className="absolute bottom-2.5 inset-x-2.5 text-white z-10 space-y-1">
                    <div className="flex items-center gap-2 text-[11px] text-slate-300">
                      <span className="flex items-center gap-1 font-mono">
                        <Eye className="w-3 h-3 text-brand-teal-400" />
                        {short.viewCount || 0}
                      </span>
                      <span className="flex items-center gap-1 font-mono">
                        <Heart className="w-3 h-3 text-rose-400 fill-rose-400" />
                        {short.likeCount || 0}
                      </span>
                      {short.durationSeconds ? (
                        <span className="font-mono text-[10px] text-slate-400 ml-auto">
                          {short.durationSeconds}s
                        </span>
                      ) : null}
                    </div>

                    <h4 className="font-bold text-sm text-white line-clamp-2 leading-snug">
                      {isHe && short.titleHe ? short.titleHe : isAr && short.titleAr ? short.titleAr : short.title}
                    </h4>

                    {short.titleHe && !isHe && (
                      <p className="font-hebrew text-xs text-brand-olive-300 truncate">
                        {short.titleHe}
                      </p>
                    )}
                  </div>
                </div>

                {/* Bottom Action Footer */}
                <div className="p-3 bg-white dark:bg-slate-900 border-t border-slate-100 dark:border-slate-800 flex items-center justify-between gap-1.5">
                  {/* Order adjustment buttons */}
                  {(() => {
                    const actualIdx = shorts.findIndex((s) => s.id === short.id);
                    return (
                      <div className="flex items-center gap-1">
                        <button
                          type="button"
                          disabled={actualIdx <= 0}
                          onClick={() => handleMoveOrder(actualIdx, 'up')}
                          className="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-white disabled:opacity-30 disabled:pointer-events-none hover:bg-slate-100 dark:hover:bg-slate-800"
                          title={isAr ? 'تحريك لأعلى' : isHe ? 'הזז למעלה' : 'Move Up'}
                        >
                          <ChevronUp className="w-3.5 h-3.5" />
                        </button>
                        <button
                          type="button"
                          disabled={actualIdx === -1 || actualIdx >= shorts.length - 1}
                          onClick={() => handleMoveOrder(actualIdx, 'down')}
                          className="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-white disabled:opacity-30 disabled:pointer-events-none hover:bg-slate-100 dark:hover:bg-slate-800"
                          title={isAr ? 'تحريك لأسفل' : isHe ? 'הזז למטה' : 'Move Down'}
                        >
                          <ChevronDown className="w-3.5 h-3.5" />
                        </button>
                      </div>
                    );
                  })()}

                  {/* Active status pill */}
                  <button
                    type="button"
                    onClick={() => toggleActiveMutation.mutate({ id: short.id, isActive: !short.isActive })}
                    className={`px-2 py-0.5 rounded-full text-[10px] font-bold border transition-colors ${
                      short.isActive
                        ? 'bg-emerald-50 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-300 border-emerald-200 dark:border-emerald-800'
                        : 'bg-slate-100 dark:bg-slate-800 text-slate-500 border-slate-200 dark:border-slate-700'
                    }`}
                  >
                    {short.isActive ? (isAr ? 'نشط' : isHe ? 'פעיל' : 'Active') : (isAr ? 'مسودة' : isHe ? 'טיוטה' : 'Draft')}
                  </button>

                  {/* Actions: Edit & Delete */}
                  <div className="flex items-center gap-1">
                    <button
                      type="button"
                      onClick={() => handleOpenEdit(short)}
                      className="p-1.5 rounded-lg text-slate-500 hover:text-brand-teal-600 dark:hover:text-teal-400 hover:bg-brand-teal-50 dark:hover:bg-brand-teal-950/60 transition-colors"
                      title={isAr ? 'تعديل' : isHe ? 'ערוך' : 'Edit'}
                    >
                      <Edit2 className="w-3.5 h-3.5" />
                    </button>
                    <button
                      type="button"
                      onClick={() => handleDelete(short)}
                      className="p-1.5 rounded-lg text-slate-500 hover:text-rose-600 dark:hover:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/60 transition-colors"
                      title={isAr ? 'حذف' : isHe ? 'מחק' : 'Delete'}
                    >
                      <Trash2 className="w-3.5 h-3.5" />
                    </button>
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}

      {/* Add / Edit Short Modal */}
      {isModalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/70 backdrop-blur-sm overflow-y-auto"
          onClick={() => setIsModalOpen(false)}
        >
          <div
            className="relative w-full max-w-2xl bg-white dark:bg-slate-900 rounded-3xl p-6 shadow-2xl border border-slate-200 dark:border-slate-800 my-8 space-y-5"
            dir={isAr || isHe ? 'rtl' : 'ltr'}
            onClick={(e) => e.stopPropagation()}
          >
            {/* Modal Header */}
            <div className="flex items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800">
              <div className="flex items-center gap-2">
                <div className="w-9 h-9 rounded-xl bg-brand-teal-50 dark:bg-brand-teal-950 text-brand-teal-600 flex items-center justify-center shrink-0">
                  <Film className="w-5 h-5" />
                </div>
                <div>
                  <h3 className="text-base font-bold text-slate-900 dark:text-white">
                    {editingShort
                      ? isAr
                        ? 'تعديل مقطع تدريبي'
                        : isHe
                        ? 'עריכת סרטון תרגול'
                        : 'Edit Practice Short'
                      : isAr
                      ? 'إضافة مقطع تدريبي جديد'
                      : isHe
                      ? 'הוספת סרטון תרגול חדש'
                      : 'Add New Practice Short'}
                  </h3>
                  <p className="text-xs text-slate-500">
                    {isAr
                      ? 'إعداد رابط Google Drive، المسار اللغوي، العناوين، والمستويات المستهدفة'
                      : isHe
                      ? 'הגדר קישור Google Drive, מסלול שפה, כותרות ורמות יעד'
                      : 'Configure Google Drive link, multilingual titles, and level'}
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setIsModalOpen(false)}
                className="p-1.5 rounded-xl text-slate-400 hover:text-slate-600 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors cursor-pointer"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <form onSubmit={handleSubmit} className="space-y-4">
              {/* Google Drive Video URL Input */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                  {isAr
                    ? 'رابط فيديو Google Drive *'
                    : isHe
                    ? 'קישור וידאו מ-Google Drive *'
                    : 'Google Drive Video Link *'}
                </label>
                <input
                  type="url"
                  required
                  placeholder="https://drive.google.com/file/d/1A2b3C4d.../view?usp=sharing"
                  value={formData.videoUrl || ''}
                  onChange={(e) => setFormData({ ...formData, videoUrl: e.target.value })}
                  className="w-full p-2.5 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs font-mono focus:ring-2 focus:ring-brand-teal-500 focus:outline-hidden text-start"
                  dir="ltr"
                />
                <p className="text-[11px] text-slate-500 flex items-center gap-1">
                  <AlertCircle className="w-3 h-3 text-amber-500 shrink-0" />
                  <span>
                    {isAr
                      ? 'تأكد من ضبط أذونات الملف في Google Drive إلى "أي شخص لديه الرابط يمكنه المشاهدة"'
                      : isHe
                      ? 'וודא שהרשאות השיתוף בדרייב מוגדרות ל-"כל מי שיש לו את הקישור יכול לצפות"'
                      : 'Ensure file permission in Google Drive is set to "Anyone with the link can view"'}
                  </span>
                </p>
              </div>

              {/* Live Google Drive Preview Box if Drive ID detected */}
              {previewDriveId && (
                <div className="p-3 rounded-2xl bg-brand-teal-50/50 dark:bg-brand-teal-950/40 border border-brand-teal-200/60 dark:border-brand-teal-800/60 flex items-center justify-between gap-3">
                  <div className="flex items-center gap-2">
                    <CheckCircle className="w-4 h-4 text-emerald-500 shrink-0" />
                    <div>
                      <span className="text-xs font-bold text-brand-teal-900 dark:text-brand-teal-200 block">
                        {isAr
                          ? `معرّف ملف Google Drive: ${previewDriveId}`
                          : isHe
                          ? `מזהה קובץ Google Drive: ${previewDriveId}`
                          : `Google Drive File ID: ${previewDriveId}`}
                      </span>
                      <span className="text-[10px] text-slate-500">
                        {isAr
                          ? 'تم التعرف عليه بنجاح. المعاينة والصورة المصغرة جاهزتان.'
                          : isHe
                          ? 'זוהה בהצלחה. תמונה ממוזערת ותצוגה מקדימה מוכנות.'
                          : 'Successfully recognized. Preview & thumbnail ready.'}
                      </span>
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={() => setPreviewVideoUrl(`https://drive.google.com/file/d/${previewDriveId}/preview`)}
                    className="px-2.5 py-1 bg-white dark:bg-slate-800 text-brand-teal-700 dark:text-teal-300 border border-brand-teal-200 dark:border-brand-teal-700 text-[11px] font-bold rounded-lg shadow-2xs hover:bg-brand-teal-50 transition-colors flex items-center gap-1 cursor-pointer shrink-0"
                  >
                    <Play className="w-3 h-3 fill-current" />
                    <span>{isAr ? 'معاينة وتشغيل' : isHe ? 'בדוק נגינה' : 'Test Player'}</span>
                  </button>
                </div>
              )}

              {/* Multilingual Titles - Localized by user language */}
              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                {/* 1. Primary Title in user's current language (Required) */}
                <div className="space-y-1">
                  <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                    {isAr
                      ? 'عنوان المقطع (بالعربية) *'
                      : isHe
                      ? 'כותרת הסרטון (בעברית) *'
                      : 'Video Title (English) *'}
                  </label>
                  <input
                    type="text"
                    required
                    placeholder={
                      isAr
                        ? 'مثال: أهم التحيات والتعابير اليومية'
                        : isHe
                        ? 'לדוגמה: ברכות יומיומיות בעברית'
                        : 'e.g. Master Hebrew Greetings'
                    }
                    value={
                      isAr
                        ? formData.titleAr || ''
                        : isHe
                        ? formData.titleHe || ''
                        : formData.title || ''
                    }
                    onChange={(e) => {
                      const val = e.target.value;
                      if (isAr) {
                        setFormData({ ...formData, titleAr: val, title: formData.title || val });
                      } else if (isHe) {
                        setFormData({ ...formData, titleHe: val, title: formData.title || val });
                      } else {
                        setFormData({ ...formData, title: val });
                      }
                    }}
                    className={`w-full p-2 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs ${
                      isHe ? 'font-hebrew' : ''
                    }`}
                    dir={isAr || isHe ? 'rtl' : 'ltr'}
                  />
                </div>

                {/* 2. Secondary Language Title (Optional) */}
                <div className="space-y-1">
                  <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                    {isAr
                      ? 'العنوان بالعبرية (اختياري)'
                      : isHe
                      ? 'כותרת בערבית (אופציונלי)'
                      : 'Title in Hebrew (Optional)'}
                  </label>
                  <input
                    type="text"
                    placeholder={
                      isAr
                        ? 'مثال: ברכות יומיומיות בעברית'
                        : isHe
                        ? 'לדוגמה: أهم التحيات والتعابير اليومية'
                        : 'e.g. ברכות יומיומיות בעברית'
                    }
                    value={
                      isAr
                        ? formData.titleHe || ''
                        : isHe
                        ? formData.titleAr || ''
                        : formData.titleHe || ''
                    }
                    onChange={(e) => {
                      const val = e.target.value;
                      if (isAr) {
                        setFormData({ ...formData, titleHe: val });
                      } else if (isHe) {
                        setFormData({ ...formData, titleAr: val });
                      } else {
                        setFormData({ ...formData, titleHe: val });
                      }
                    }}
                    className="w-full p-2 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs font-hebrew"
                    dir="rtl"
                  />
                </div>

                {/* 3. Tertiary Language Title (Optional) */}
                <div className="space-y-1">
                  <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                    {isAr
                      ? 'العنوان بالإنجليزية (اختياري)'
                      : isHe
                      ? 'כותרת באנגלית (אופציונלי)'
                      : 'Title in Arabic (Optional)'}
                  </label>
                  <input
                    type="text"
                    placeholder={
                      isAr
                        ? 'مثال: Master Hebrew Greetings'
                        : isHe
                        ? 'לדוגמה: Master Hebrew Greetings'
                        : 'e.g. أهم التحيات والتعابير اليومية'
                    }
                    value={
                      isAr
                        ? formData.title || ''
                        : isHe
                        ? formData.title || ''
                        : formData.titleAr || ''
                    }
                    onChange={(e) => {
                      const val = e.target.value;
                      if (isAr || isHe) {
                        setFormData({ ...formData, title: val });
                      } else {
                        setFormData({ ...formData, titleAr: val });
                      }
                    }}
                    className="w-full p-2 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs"
                    dir={isAr || isHe ? 'ltr' : 'rtl'}
                  />
                </div>
              </div>

              {/* Target Language Track (المسار التعليمي واللغة المستهدفة) */}
              <div className="space-y-1.5">
                <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                  {isAr
                    ? 'المسار التعليمي واللغة المستهدفة *'
                    : isHe
                    ? 'מסלול שפה ויעד לומדים *'
                    : 'Target Audience / Language Track *'}
                </label>
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2">
                  {LANGUAGE_TRACKS.map((track) => {
                    const isSelected = (formData.languageTrack || 'ALL') === track.id;
                    return (
                      <button
                        key={track.id}
                        type="button"
                        onClick={() => setFormData({ ...formData, languageTrack: track.id })}
                        className={`p-2.5 rounded-2xl border text-start transition-all cursor-pointer flex flex-col justify-between gap-1 active:scale-95 ${
                          isSelected
                            ? 'ring-2 ring-brand-teal-500 border-brand-teal-500 bg-brand-teal-50/70 dark:bg-brand-teal-950/60 shadow-xs'
                            : 'border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-800/60 hover:bg-slate-50 dark:hover:bg-slate-800'
                        }`}
                      >
                        <div className="flex items-center justify-between">
                          <span className="text-sm">{track.badge}</span>
                          {isSelected && <Check className="w-3.5 h-3.5 text-brand-teal-600" />}
                        </div>
                        <div>
                          <p className="text-[11px] font-black text-slate-900 dark:text-white truncate">
                            {track.getName(isAr, isHe)}
                          </p>
                          <p className="text-[9px] text-slate-500 dark:text-slate-400 truncate">
                            {track.getDescription(isAr, isHe)}
                          </p>
                        </div>
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Target CEFR Levels (Multi-select) */}
              <div className="space-y-1.5">
                <div className="flex items-center justify-between">
                  <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                    {isAr
                      ? 'المستويات المستهدفة (اختيار متعدد) *'
                      : isHe
                      ? 'רמות יעד (בחירה מרובה) *'
                      : 'Target Levels (Multi-level Selection) *'}
                  </label>
                  <span className="text-[10px] text-brand-teal-600 dark:text-teal-400 font-bold">
                    {formData.levelCodes && formData.levelCodes.includes('ALL')
                      ? isAr
                        ? 'جميع المستويات'
                        : isHe
                        ? 'כל הרמות נבחרו'
                        : 'All Levels'
                      : formData.levelCodes && formData.levelCodes.length > 0
                      ? formData.levelCodes.join(' • ')
                      : isAr
                      ? 'جميع المستويات'
                      : isHe
                      ? 'כל הרמות'
                      : 'All Levels'}
                  </span>
                </div>

                <div className="flex flex-wrap items-center gap-1.5 p-2 bg-slate-50 dark:bg-slate-800/60 rounded-2xl border border-slate-200 dark:border-slate-700">
                  {/* "ALL" Button */}
                  <button
                    type="button"
                    onClick={() => {
                      setFormData({
                        ...formData,
                        levelCodes: ['ALL'],
                        levelCode: 'ALL',
                      });
                    }}
                    className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${
                      (formData.levelCodes || []).includes('ALL')
                        ? 'bg-brand-teal-600 text-white shadow-xs'
                        : 'bg-white dark:bg-slate-800 text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-700 border border-slate-200 dark:border-slate-700'
                    }`}
                  >
                    {isAr ? 'جميع المستويات (All)' : isHe ? 'כל הרמות (All)' : 'All Levels'}
                  </button>

                  {/* Individual Level Pills (A1, A2, B1, B2, C1, C2) */}
                  {AVAILABLE_CEFR_LEVELS.map((lvl) => {
                    const currentCodes = (formData.levelCodes || []).filter((c) => c !== 'ALL');
                    const isSelected = currentCodes.includes(lvl);
                    return (
                      <button
                        key={lvl}
                        type="button"
                        onClick={() => {
                          let updated: string[];
                          if (isSelected) {
                            updated = currentCodes.filter((c) => c !== lvl);
                            if (updated.length === 0) updated = ['ALL'];
                          } else {
                            updated = [...currentCodes, lvl];
                          }
                          setFormData({
                            ...formData,
                            levelCodes: updated,
                            levelCode: updated[0] || 'ALL',
                          });
                        }}
                        className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer flex items-center gap-1 ${
                          isSelected
                            ? 'bg-brand-teal-600 text-white shadow-xs'
                            : 'bg-white dark:bg-slate-800 text-slate-700 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-700 border border-slate-200 dark:border-slate-700'
                        }`}
                      >
                        {isSelected && <Check className="w-3 h-3 stroke-[3]" />}
                        <span>{lvl}</span>
                      </button>
                    );
                  })}
                </div>
              </div>

              {/* Duration & Sort Order */}
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div className="space-y-1">
                  <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                    {isAr
                      ? 'مدة المقطع (بالثواني)'
                      : isHe
                      ? 'משך משוער (בשניות)'
                      : 'Duration (Seconds)'}
                  </label>
                  <input
                    type="number"
                    min={5}
                    max={600}
                    value={formData.durationSeconds || 30}
                    onChange={(e) => setFormData({ ...formData, durationSeconds: parseInt(e.target.value) || 0 })}
                    className="w-full p-2 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs font-mono"
                  />
                </div>

                <div className="space-y-1">
                  <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                    {isAr
                      ? 'ترتيب الظهور (الترقيم)'
                      : isHe
                      ? 'סדר הופעה (מיון)'
                      : 'Sort Order Sequence'}
                  </label>
                  <input
                    type="number"
                    value={formData.sortOrder || 0}
                    onChange={(e) => setFormData({ ...formData, sortOrder: parseInt(e.target.value) || 0 })}
                    className="w-full p-2 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs font-mono"
                  />
                </div>
              </div>

              {/* Custom Thumbnail URL (Optional) */}
              <div className="space-y-1">
                <label className="block text-xs font-bold text-slate-700 dark:text-slate-300">
                  {isAr
                    ? 'رابط صورة مصغرة مخصصة (اختياري)'
                    : isHe
                    ? 'קישור תמונה ממוזערת מותאמת (אופציונלי)'
                    : 'Custom Thumbnail URL (Optional)'}
                </label>
                <input
                  type="url"
                  placeholder={
                    isAr
                      ? 'اتركه فارغاً للتوليد التلقائي من Google Drive'
                      : isHe
                      ? 'השאר ריק ליצירה אוטומטית מ-Google Drive'
                      : 'https://... (Leave blank to auto-generate from Google Drive)'
                  }
                  value={formData.thumbnailUrl || ''}
                  onChange={(e) => setFormData({ ...formData, thumbnailUrl: e.target.value })}
                  className="w-full p-2 bg-slate-50 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-900 dark:text-white rounded-xl text-xs text-start"
                  dir="ltr"
                />
              </div>

              {/* Active Toggle */}
              <div className="flex items-center gap-2 pt-1">
                <input
                  type="checkbox"
                  id="shortIsActive"
                  checked={formData.isActive !== false}
                  onChange={(e) => setFormData({ ...formData, isActive: e.target.checked })}
                  className="rounded border-slate-300 text-brand-teal-600 focus:ring-brand-teal-500 w-4 h-4 cursor-pointer"
                />
                <label htmlFor="shortIsActive" className="text-xs font-bold text-slate-700 dark:text-slate-300 cursor-pointer">
                  {isAr
                    ? 'نشر كمقطع نشط (يظهر فوراً للطلاب في خلاصة الفيديوهات)'
                    : isHe
                    ? 'פרסם כסרטון פעיל (מוצג מיד לתלמידים)'
                    : 'Publish as Active (Visible immediately in student feed)'}
                </label>
              </div>

              {/* Modal Buttons */}
              <div className="pt-3 border-t border-slate-100 dark:border-slate-800 flex items-center justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setIsModalOpen(false)}
                  className="px-4 py-2 rounded-xl text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 text-xs font-bold cursor-pointer"
                >
                  {isAr ? 'إلغاء' : isHe ? 'ביטול' : 'Cancel'}
                </button>
                <button
                  type="submit"
                  disabled={saveMutation.isPending}
                  className="px-6 py-2 rounded-xl bg-brand-teal-600 hover:bg-brand-teal-700 text-white text-xs font-bold shadow-md disabled:opacity-50 flex items-center gap-2 cursor-pointer"
                >
                  {saveMutation.isPending ? (
                    <>
                      <Loader2 className="w-3.5 h-3.5 animate-spin" />
                      <span>{isAr ? 'جاري الحفظ...' : isHe ? 'שומר...' : 'Saving...'}</span>
                    </>
                  ) : (
                    <span>
                      {editingShort
                        ? isAr
                          ? 'حفظ التعديلات'
                          : isHe
                          ? 'שמור שינויים'
                          : 'Save Changes'
                        : isAr
                        ? 'نشر المقطع'
                        : isHe
                        ? 'פרסם סרטון'
                        : 'Publish Short'}
                    </span>
                  )}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Video Preview Modal (Simulates Google Drive Iframe) */}
      {previewVideoUrl && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/85 backdrop-blur-md"
          onClick={() => setPreviewVideoUrl(null)}
        >
          <div
            className="relative w-full max-w-sm sm:max-w-md aspect-[9/16] bg-black rounded-3xl overflow-hidden shadow-2xl border border-white/20"
            onClick={(e) => e.stopPropagation()}
          >
            <button
              onClick={() => setPreviewVideoUrl(null)}
              className="absolute top-3 end-3 z-30 w-9 h-9 rounded-full bg-black/70 hover:bg-black text-white flex items-center justify-center transition-colors cursor-pointer"
            >
              <X className="w-5 h-5" />
            </button>
            <iframe
              src={previewVideoUrl}
              allow="autoplay; fullscreen; encrypted-media"
              className="w-full h-full border-0"
              title="Short Preview"
            />
          </div>
        </div>
      )}
    </div>
  );
};

export default ShortsManagementTab;
