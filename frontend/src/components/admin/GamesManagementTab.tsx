import React, { useState, useMemo } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { toast } from '../../store/toastStore';
import { confirmDialog } from '../../store/confirmDialogStore';
import { PageHeaderBanner } from '../common/PageHeaderBanner';
import {
  Gamepad2,
  Plus,
  Edit3,
  Trash2,
  Search,
  RefreshCw,
  X,
  Save,
  Sparkles,
} from 'lucide-react';

const GAME_TYPES = [
  { value: 'MATCHING', label: 'Matching Pairs' },
  { value: 'QUIZ', label: 'Quiz (MCQ)' },
  { value: 'FLASHCARD', label: 'Flashcards' },
  { value: 'WORD_SCRAMBLE', label: 'Word Scramble' },
  { value: 'SENTENCE_BUILDER', label: 'Sentence Builder' },
  { value: 'SPEED_ROUND', label: 'Speed Round' },
];

const LEVEL_OPTIONS = [
  { value: 'BEGINNER', code: 'A1', label: 'A1 — Beginner' },
  { value: 'ELEMENTARY', code: 'A2', label: 'A2 — Elementary' },
  { value: 'INTERMEDIATE', code: 'B1', label: 'B1 — Intermediate' },
  { value: 'UPPER_INTERMEDIATE', code: 'B2', label: 'B2 — Upper Intermediate' },
  { value: 'ADVANCED', code: 'C1', label: 'C1 — Advanced' },
  { value: 'FLUENT', code: 'C2', label: 'C2 — Fluent' },
];

export const GamesManagementTab: React.FC = () => {
  const { language } = useTranslation();
  const isHe = language === 'he';
  const isAr = language === 'ar';
  const queryClient = useQueryClient();

  const [langFilter, setLangFilter] = useState<'ALL' | 'en' | 'he'>('ALL');
  const [searchTerm, setSearchTerm] = useState('');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingGame, setEditingGame] = useState<any | null>(null);

  const [form, setForm] = useState({
    title: '',
    titleHe: '',
    description: '',
    gameType: 'MATCHING',
    targetLanguage: 'en',
    level: 'BEGINNER',
    pointsReward: 25,
    isActive: true,
    itemsText: '',
  });

  const { data: games = [], isLoading } = useQuery({
    queryKey: ['adminGamesList'],
    queryFn: async () => {
      const res = await api.get('/games');
      return res.data?.games || [];
    },
  });

  const saveMutation = useMutation({
    mutationFn: async (payload: any) => {
      if (editingGame) {
        return api.put(`/games/${editingGame.id}`, payload);
      }
      return api.post('/games', payload);
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['adminGamesList'] });
      queryClient.invalidateQueries({ queryKey: ['games'] });
      setIsModalOpen(false);
      setEditingGame(null);
      toast.success(
        editingGame
          ? isAr ? 'تم تحديث اللعبة بنجاح' : isHe ? 'המשחק עודכן בהצלחה' : 'Game updated successfully'
          : isAr ? 'تم إنشاء اللعبة بنجاح' : isHe ? 'המשחק נוצר בהצלחה' : 'Game created successfully'
      );
    },
    onError: (err: any) => {
      toast.error(err?.response?.data?.error || err?.response?.data?.message || 'Failed to save game');
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (id: string) => api.delete(`/games/${id}`),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['adminGamesList'] });
      queryClient.invalidateQueries({ queryKey: ['games'] });
      toast.success(isAr ? 'تم حذف اللعبة' : isHe ? 'המשחק נמחק' : 'Game deleted');
    },
    onError: (err: any) => {
      toast.error(err?.response?.data?.error || 'Failed to delete game');
    },
  });

  const filteredGames = useMemo(() => {
    const q = searchTerm.trim().toLowerCase();
    return (games as any[]).filter((g) => {
      if (langFilter !== 'ALL' && g.targetLanguage !== langFilter) return false;
      if (!q) return true;
      return (
        String(g.title || '').toLowerCase().includes(q) ||
        String(g.titleHe || '').toLowerCase().includes(q) ||
        String(g.gameType || '').toLowerCase().includes(q)
      );
    });
  }, [games, langFilter, searchTerm]);

  const openCreateModal = () => {
    setEditingGame(null);
    setForm({
      title: '',
      titleHe: '',
      description: '',
      gameType: 'MATCHING',
      targetLanguage: 'en',
      level: 'BEGINNER',
      pointsReward: 25,
      isActive: true,
      itemsText: 'apple = תפוח\nbread = לחם\nwater = מים\nbook = ספר',
    });
    setIsModalOpen(true);
  };

  const openEditModal = (g: any) => {
    setEditingGame(g);
    let previewText = '';
    const cfg = g.configJson || {};
    if (Array.isArray(cfg.pairs)) {
      previewText = cfg.pairs.map((p: any) => `${p.left || p.english || p.hebrew || ''} = ${p.right || p.hebrew || p.english || ''}`).join('\n');
    } else if (Array.isArray(cfg.cards)) {
      previewText = cfg.cards.map((c: any) => `${c.front || c.english || c.hebrew || ''} = ${c.back || c.hebrew || c.english || ''}`).join('\n');
    } else if (Array.isArray(cfg.words)) {
      previewText = cfg.words.map((w: any) => `${w.word || ''} = ${w.hint || w.translation || ''}`).join('\n');
    } else if (Array.isArray(cfg.sentences)) {
      previewText = cfg.sentences.map((s: any) => `${s.sentence || ''} = ${s.translation || ''}`).join('\n');
    }
    setForm({
      title: g.title || '',
      titleHe: g.titleHe || '',
      description: g.description || '',
      gameType: g.gameType || 'MATCHING',
      targetLanguage: g.targetLanguage || 'he',
      level: g.level || 'BEGINNER',
      pointsReward: Number(g.pointsReward) || 25,
      isActive: g.isActive !== false,
      itemsText: previewText,
    });
    setIsModalOpen(true);
  };

  const handleSave = () => {
    if (!form.title.trim()) {
      toast.warning(isAr ? 'أدخل عنوان اللعبة' : isHe ? 'הזן שם משחק' : 'Please enter a game title');
      return;
    }

    const lines = form.itemsText
      .split('\n')
      .map((l) => l.trim())
      .filter((l) => l.includes('='));
    const parsedPairs = lines.map((line) => {
      const [left, ...rest] = line.split('=');
      return {
        left: left.trim(),
        right: rest.join('=').trim(),
      };
    });

    let configJson: any = editingGame?.configJson || {};
    if (parsedPairs.length > 0) {
      if (form.gameType === 'MATCHING') {
        configJson = {
          pairs: parsedPairs.map((p) => ({
            left: p.left,
            right: p.right,
            english: form.targetLanguage === 'en' ? p.left : p.right,
            hebrew: form.targetLanguage === 'he' ? p.left : p.right,
          })),
        };
      } else if (form.gameType === 'FLASHCARD') {
        configJson = {
          cards: parsedPairs.map((p) => ({
            front: p.left,
            back: p.right,
            english: form.targetLanguage === 'en' ? p.left : p.right,
            hebrew: form.targetLanguage === 'he' ? p.left : p.right,
          })),
        };
      } else if (form.gameType === 'WORD_SCRAMBLE') {
        configJson = {
          words: parsedPairs.map((p) => ({
            word: p.left,
            hint: p.right,
            clue: p.right,
            translation: p.right,
          })),
        };
      } else if (form.gameType === 'SENTENCE_BUILDER') {
        configJson = {
          sentences: parsedPairs.map((p) => ({
            sentence: p.left,
            translation: p.right,
            words: p.left.split(/\s+/).filter(Boolean),
          })),
        };
      } else if (form.gameType === 'QUIZ' || form.gameType === 'SPEED_ROUND') {
        configJson = {
          questions: parsedPairs.map((p) => {
            const distractors = parsedPairs
              .filter((x) => x.left !== p.left)
              .slice(0, 3)
              .map((x) => x.right);
            const opts = [p.right, ...distractors];
            return {
              question: p.left,
              prompt: p.left,
              options: opts,
              correctIndex: 0,
              answer: p.right,
            };
          }),
          ...(form.gameType === 'SPEED_ROUND' ? { timeLimitSeconds: 60 } : {}),
        };
      }
    }

    saveMutation.mutate({
      title: form.title.trim(),
      titleHe: form.titleHe.trim() || undefined,
      description: form.description.trim() || undefined,
      gameType: form.gameType,
      targetLanguage: form.targetLanguage,
      level: form.level,
      pointsReward: Number(form.pointsReward) || 25,
      isActive: form.isActive,
      configJson,
    });
  };

  const handleDelete = async (g: any) => {
    const confirmed = await confirmDialog({
      title: isAr ? 'حذف اللعبة' : isHe ? 'מחיקת משחק' : 'Delete Game',
      message: isAr
        ? `هل تريد حذف اللعبة "${g.title}" نهائياً؟`
        : isHe
        ? `האם למחוק לצמיתות את "${g.title}"?`
        : `Permanently delete "${g.title}"?`,
      confirmText: isAr ? 'حذف' : isHe ? 'מחק' : 'Delete',
      cancelText: isAr ? 'إلغاء' : isHe ? 'ביטול' : 'Cancel',
      variant: 'danger',
    });
    if (confirmed) deleteMutation.mutate(g.id);
  };

  return (
    <div className="space-y-6">
      <PageHeaderBanner
        badgeIcon={Gamepad2}
        badgeText={isAr ? 'إدارة الألعاب التفاعلية' : isHe ? 'ניהול משחקים אינטראקטיביים' : 'Interactive Games Manager'}
        statusText={`${(games as any[]).length} ${isAr ? 'لعبة' : isHe ? 'משחקים' : 'Games'}`}
        title={isAr ? 'بنك الألعاب (إنجليزي وعبري)' : isHe ? 'בנק המשחקים (אנגלית ועברית)' : 'Games Bank (English & Hebrew)'}
        description={
          isAr
            ? 'أضف أو عدّل أو احذف الألعاب التعليمية لكل لغة ومستوى (A1–C2). تظهر تلقائياً للطلاب حسب لغاتهم.'
            : isHe
            ? 'צור, ערוך ומחק משחקי למידה לכל שפה ורמה (A1–C2). המשחקים מוצגים אוטומטית לתלמידים לפי המסלול שלהם.'
            : 'Create, edit, and manage interactive games for English and Hebrew across all CEFR levels (A1–C2).'
        }
        action={
          <button
            type="button"
            onClick={openCreateModal}
            className="flex items-center gap-2 px-5 py-2.5 bg-brand-olive-500 hover:bg-brand-olive-400 text-slate-950 font-black rounded-xl text-xs sm:text-sm transition shadow-lg cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            <span>{isAr ? 'إضافة لعبة جديدة' : isHe ? 'הוסף משחק חדש' : 'Add Game'}</span>
          </button>
        }
      />

      {/* Filters */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-2">
          {(['ALL', 'en', 'he'] as const).map((code) => (
            <button
              key={code}
              type="button"
              onClick={() => setLangFilter(code)}
              className={`px-3.5 py-1.5 rounded-xl text-xs font-bold border transition cursor-pointer ${
                langFilter === code
                  ? 'bg-brand-teal-800 text-white border-brand-teal-800 shadow-xs'
                  : 'bg-white dark:bg-slate-900 text-slate-600 dark:text-slate-300 border-slate-200 dark:border-slate-700'
              }`}
            >
              {code === 'ALL'
                ? isAr ? 'الكل' : isHe ? 'הכל' : 'All'
                : code === 'en'
                ? '🇺🇸 English'
                : '🇮🇱 Hebrew'}
            </button>
          ))}
        </div>

        <div className="relative w-full sm:w-64">
          <Search className="w-4 h-4 text-slate-400 absolute start-3 top-1/2 -translate-y-1/2" />
          <input
            type="text"
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            placeholder={isAr ? 'بحث عن لعبة...' : isHe ? 'חפש משחק...' : 'Search games...'}
            className="w-full ps-9 pe-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-xs font-semibold text-slate-900 dark:text-white"
          />
        </div>
      </div>

      {/* Games Grid */}
      {isLoading ? (
        <div className="p-12 text-center text-slate-400 text-xs">Loading games...</div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {filteredGames.map((g: any) => (
            <div
              key={g.id}
              className="p-5 rounded-3xl bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 shadow-xs flex flex-col justify-between gap-4 hover:shadow-md transition"
            >
              <div className="space-y-2">
                <div className="flex items-center justify-between gap-2 flex-wrap">
                  <div className="flex items-center gap-1.5">
                    <span className="px-2 py-0.5 rounded-md bg-slate-100 dark:bg-slate-800 text-[10px] font-black text-slate-700 dark:text-slate-200">
                      {g.targetLanguage === 'en' ? '🇺🇸 EN' : '🇮🇱 HE'}
                    </span>
                    <span className="px-2 py-0.5 rounded-md bg-teal-50 dark:bg-teal-950/60 text-teal-700 dark:text-teal-300 text-[10px] font-bold">
                      {g.levelModel?.code || g.level}
                    </span>
                  </div>
                  <span className="text-[10px] font-extrabold text-amber-600 dark:text-amber-400">
                    +{g.pointsReward} pts
                  </span>
                </div>
                <h4 className="font-extrabold text-sm text-slate-900 dark:text-white">
                  {g.targetLanguage === 'he' || isHe ? g.titleHe || g.title : g.title}
                </h4>
                <p className="text-[11px] text-slate-500 dark:text-slate-400 line-clamp-2">
                  {g.description || g.gameType}
                </p>
              </div>

              <div className="flex items-center justify-between pt-3 border-t border-slate-100 dark:border-slate-800">
                <span className="text-[10px] font-mono uppercase text-slate-400">{g.gameType}</span>
                <div className="flex items-center gap-1.5">
                  <button
                    type="button"
                    onClick={() => openEditModal(g)}
                    className="px-2.5 py-1.5 rounded-lg bg-brand-teal-50 hover:bg-brand-teal-100 dark:bg-brand-teal-950/60 text-brand-teal-800 dark:text-brand-teal-300 text-[11px] font-bold flex items-center gap-1 cursor-pointer"
                  >
                    <Edit3 className="w-3.5 h-3.5" />
                    <span>{isAr ? 'تعديل' : isHe ? 'ערוך' : 'Edit'}</span>
                  </button>
                  <button
                    type="button"
                    onClick={() => handleDelete(g)}
                    className="p-1.5 rounded-lg bg-rose-50 hover:bg-rose-100 dark:bg-rose-950/60 text-rose-600 dark:text-rose-400 cursor-pointer"
                    title="Delete"
                  >
                    <Trash2 className="w-3.5 h-3.5" />
                  </button>
                </div>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Create / Edit Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 z-50 bg-slate-950/70 backdrop-blur-xs flex items-center justify-center p-4">
          <div className="w-full max-w-lg bg-white dark:bg-slate-900 rounded-3xl p-6 shadow-2xl border border-slate-200 dark:border-slate-800 space-y-4 max-h-[90vh] overflow-y-auto">
            <div className="flex items-center justify-between">
              <h3 className="font-black text-base text-slate-900 dark:text-white flex items-center gap-2">
                <Sparkles className="w-4 h-4 text-brand-teal-600" />
                <span>
                  {editingGame
                    ? isAr ? 'تعديل اللعبة' : isHe ? 'עריכת משחק' : 'Edit Game'
                    : isAr ? 'إضافة لعبة جديدة' : isHe ? 'יצירת משחק חדש' : 'Create New Game'}
                </span>
              </h3>
              <button
                type="button"
                onClick={() => setIsModalOpen(false)}
                className="p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-400"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <div className="grid grid-cols-2 gap-3">
              <div>
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Title</label>
                <input
                  value={form.title}
                  onChange={(e) => setForm({ ...form, title: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-semibold"
                  placeholder="Travel Memory"
                />
              </div>
              <div>
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Hebrew Title (optional)</label>
                <input
                  value={form.titleHe}
                  onChange={(e) => setForm({ ...form, titleHe: e.target.value })}
                  dir="rtl"
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-semibold"
                />
              </div>
            </div>

            <div className="grid grid-cols-3 gap-3">
              <div>
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Language</label>
                <select
                  value={form.targetLanguage}
                  onChange={(e) => setForm({ ...form, targetLanguage: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-semibold"
                >
                  <option value="en">🇺🇸 English</option>
                  <option value="he">🇮🇱 Hebrew</option>
                </select>
              </div>
              <div>
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Level</label>
                <select
                  value={form.level}
                  onChange={(e) => setForm({ ...form, level: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-semibold"
                >
                  {LEVEL_OPTIONS.map((l) => (
                    <option key={l.value} value={l.value}>{l.label}</option>
                  ))}
                </select>
              </div>
              <div>
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Game Type</label>
                <select
                  value={form.gameType}
                  onChange={(e) => setForm({ ...form, gameType: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-semibold"
                >
                  {GAME_TYPES.map((t) => (
                    <option key={t.value} value={t.value}>{t.label}</option>
                  ))}
                </select>
              </div>
            </div>

            <div className="grid grid-cols-3 gap-3">
              <div className="col-span-2">
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Description</label>
                <input
                  value={form.description}
                  onChange={(e) => setForm({ ...form, description: e.target.value })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs"
                />
              </div>
              <div>
                <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">Points</label>
                <input
                  type="number"
                  min={5}
                  value={form.pointsReward}
                  onChange={(e) => setForm({ ...form, pointsReward: Number(e.target.value) })}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-semibold"
                />
              </div>
            </div>

            <div>
              <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300 mb-1">
                Items (`word = translation`, one per line)
              </label>
              <textarea
                rows={6}
                value={form.itemsText}
                onChange={(e) => setForm({ ...form, itemsText: e.target.value })}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-mono"
                placeholder="apple = תפוח&#10;water = מים"
              />
            </div>

            <div className="flex items-center justify-end gap-2 pt-2">
              <button
                type="button"
                onClick={() => setIsModalOpen(false)}
                className="px-4 py-2 rounded-xl text-xs font-bold text-slate-600 hover:bg-slate-100 dark:text-slate-300 dark:hover:bg-slate-800"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={saveMutation.isPending}
                onClick={handleSave}
                className="px-5 py-2.5 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-900 text-white text-xs font-bold flex items-center gap-1.5 disabled:opacity-50 cursor-pointer"
              >
                {saveMutation.isPending ? <RefreshCw className="w-3.5 h-3.5 animate-spin" /> : <Save className="w-3.5 h-3.5" />}
                <span>{editingGame ? 'Save Changes' : 'Create Game'}</span>
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default GamesManagementTab;
