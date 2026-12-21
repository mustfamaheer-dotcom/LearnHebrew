import React, { useState, useEffect } from 'react';
import { api } from '../../lib/api';
import { toast } from '../../store/toastStore';
import {
  X,
  CalendarRange,
  Check,
  Sparkles,
  Sun,
  Moon,
  Clock,
  CheckSquare,
  Square,
} from 'lucide-react';

interface SlotOption {
  start: string;
  end: string;
}

interface BulkOpenSlotsModalProps {
  isOpen: boolean;
  onClose: () => void;
  teacherId?: string;
  currentDay: number;
  zoomLink: string;
  slotsList: SlotOption[];
  language: 'en' | 'he' | 'ar';
  onSuccess: () => void;
}

const DAY_LABELS = [
  { idx: 0, en: 'Sun', he: 'א׳', ar: 'أحد' },
  { idx: 1, en: 'Mon', he: 'ב׳', ar: 'إثنين' },
  { idx: 2, en: 'Tue', he: 'ג׳', ar: 'ثلاثاء' },
  { idx: 3, en: 'Wed', he: 'ד׳', ar: 'أربعاء' },
  { idx: 4, en: 'Thu', he: 'ה׳', ar: 'خميس' },
  { idx: 5, en: 'Fri', he: 'ו׳', ar: 'جمعة' },
  { idx: 6, en: 'Sat', he: 'ש׳', ar: 'سبت' },
];

export const BulkOpenSlotsModal: React.FC<BulkOpenSlotsModalProps> = ({
  isOpen,
  onClose,
  teacherId,
  currentDay,
  zoomLink,
  slotsList,
  language,
  onSuccess,
}) => {
  const isRTL = language === 'he' || language === 'ar';
  const [selectedTimes, setSelectedTimes] = useState<string[]>([]);
  const [selectedDays, setSelectedDays] = useState<number[]>([currentDay]);
  const [repeatMode, setRepeatMode] = useState<'REGULAR' | 'ONE_TIME'>('REGULAR');
  const [submitting, setSubmitting] = useState(false);

  useEffect(() => {
    if (isOpen) {
      setSelectedDays([currentDay]);
      setSelectedTimes([]);
      setRepeatMode('REGULAR');
    }
  }, [isOpen, currentDay]);

  if (!isOpen) return null;

  const toggleTime = (start: string) => {
    setSelectedTimes((prev) =>
      prev.includes(start) ? prev.filter((t) => t !== start) : [...prev, start]
    );
  };

  const toggleDay = (dayIdx: number) => {
    setSelectedDays((prev) =>
      prev.includes(dayIdx) ? prev.filter((d) => d !== dayIdx) : [...prev, dayIdx]
    );
  };

  const selectPresetTimes = (preset: 'morning' | 'afternoon' | 'evening' | 'all' | 'clear') => {
    if (preset === 'clear') {
      setSelectedTimes([]);
      return;
    }
    const filtered = slotsList
      .filter((s) => {
        if (preset === 'morning') return s.start >= '08:00' && s.start < '12:00';
        if (preset === 'afternoon') return s.start >= '12:00' && s.start < '17:00';
        if (preset === 'evening') return s.start >= '17:00' && s.start <= '21:30';
        return true;
      })
      .map((s) => s.start);

    setSelectedTimes((prev) => Array.from(new Set([...prev, ...filtered])));
  };

  const handleConfirm = async () => {
    if (!teacherId) return;
    if (selectedTimes.length === 0) {
      toast.warning(
        language === 'ar'
          ? 'يرجى اختيار وقت واحد على الأقل'
          : language === 'he'
          ? 'נא לבחור לפחות שעה אחת'
          : 'Please select at least one time slot.'
      );
      return;
    }
    if (selectedDays.length === 0) {
      toast.warning(
        language === 'ar'
          ? 'يرجى اختيار يوم واحد على الأقل'
          : language === 'he'
          ? 'נא לבחור לפחות יום אחד'
          : 'Please select at least one day of the week.'
      );
      return;
    }

    setSubmitting(true);
    try {
      const payloadSlots = slotsList
        .filter((s) => selectedTimes.includes(s.start))
        .map((s) => ({ startTime: s.start, endTime: s.end }));

      const res = await api.post(`/teachers/${teacherId}/slots/batch`, {
        daysOfWeek: selectedDays,
        slots: payloadSlots,
        slotType: repeatMode,
        zoomLink: zoomLink || undefined,
      });

      const added = res.data?.addedCount ?? 0;
      toast.success(
        language === 'ar'
          ? `تم فتح ${added} فترة متاحة عبر ${selectedDays.length} يوم بنجاح!`
          : language === 'he'
          ? `נפתחו ${added} משבצות זמן בהצלחה ב-${selectedDays.length} ימים!`
          : `Opened ${added} availability slot(s) across ${selectedDays.length} day(s)!`
      );
      onSuccess();
      onClose();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to open selected slots.');
    } finally {
      setSubmitting(false);
    }
  };

  const totalCombinations = selectedTimes.length * selectedDays.length;

  return (
    <div
      className="fixed inset-0 z-[90] flex items-center justify-center p-3 sm:p-4 bg-slate-950/70 backdrop-blur-sm overflow-y-auto"
      onClick={onClose}
    >
      <div
        onClick={(e) => e.stopPropagation()}
        dir={isRTL ? 'rtl' : 'ltr'}
        className="bg-white dark:bg-slate-900 rounded-3xl max-w-2xl w-full shadow-2xl border border-slate-200 dark:border-slate-800 overflow-hidden my-auto flex flex-col max-h-[90vh]"
      >
        {/* Header */}
        <div className="p-5 sm:p-6 bg-gradient-to-r from-brand-teal-800 via-teal-700 to-emerald-700 text-white flex items-center justify-between shrink-0">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-2xl bg-white/20 flex items-center justify-center">
              <CalendarRange className="w-5 h-5 text-brand-olive-300" />
            </div>
            <div>
              <h3 className="text-base sm:text-lg font-extrabold leading-tight">
                {language === 'ar'
                  ? 'فتح عدة أوقات وأيام معاً (شهري متكرر)'
                  : language === 'he'
                  ? 'פתיחת מספר שעות וימים בבת אחת'
                  : 'Bulk Open Multiple Slots & Days'}
              </h3>
              <p className="text-xs text-teal-100 mt-0.5">
                {language === 'ar'
                  ? 'اختر الأوقات والأيام التي تريدها وافتحها كلها بضغطة زر واحدة.'
                  : language === 'he'
                  ? 'בחר את השעות והימים ופתח את כולם בלחיצה אחת.'
                  : 'Select multiple time slots & apply them across chosen days in one click.'}
              </p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="p-2 rounded-xl hover:bg-white/20 text-white cursor-pointer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Body */}
        <div className="p-5 sm:p-6 space-y-5 overflow-y-auto flex-1 text-xs">
          {/* Step 1: Select Time Slots */}
          <div className="space-y-3">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="font-extrabold text-sm text-slate-900 dark:text-white flex items-center gap-1.5">
                <Clock className="w-4 h-4 text-teal-600" />
                <span>
                  1. {language === 'ar' ? 'اختر الأوقات' : language === 'he' ? 'בחר שעות' : 'Select Time Slots'} ({selectedTimes.length})
                </span>
              </span>

              <div className="flex flex-wrap items-center gap-1.5">
                <button
                  type="button"
                  onClick={() => selectPresetTimes('morning')}
                  className="px-2.5 py-1 rounded-lg bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 border border-amber-200 dark:border-amber-800 font-bold text-[11px] inline-flex items-center gap-1 cursor-pointer"
                >
                  <Sun className="w-3 h-3" />
                  Morning
                </button>
                <button
                  type="button"
                  onClick={() => selectPresetTimes('afternoon')}
                  className="px-2.5 py-1 rounded-lg bg-orange-50 dark:bg-orange-950/40 text-orange-700 dark:text-orange-300 border border-orange-200 dark:border-orange-800 font-bold text-[11px] cursor-pointer"
                >
                  Afternoon
                </button>
                <button
                  type="button"
                  onClick={() => selectPresetTimes('evening')}
                  className="px-2.5 py-1 rounded-lg bg-indigo-50 dark:bg-indigo-950/40 text-indigo-700 dark:text-indigo-300 border border-indigo-200 dark:border-indigo-800 font-bold text-[11px] inline-flex items-center gap-1 cursor-pointer"
                >
                  <Moon className="w-3 h-3" />
                  Evening
                </button>
                <button
                  type="button"
                  onClick={() => selectPresetTimes('all')}
                  className="px-2.5 py-1 rounded-lg bg-teal-50 dark:bg-teal-950/40 text-teal-700 dark:text-teal-300 border border-teal-200 dark:border-teal-800 font-bold text-[11px] cursor-pointer"
                >
                  All
                </button>
                <button
                  type="button"
                  onClick={() => selectPresetTimes('clear')}
                  className="px-2.5 py-1 rounded-lg bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300 font-bold text-[11px] cursor-pointer"
                >
                  Clear
                </button>
              </div>
            </div>

            <div className="grid grid-cols-3 sm:grid-cols-4 md:grid-cols-5 gap-2">
              {slotsList.map((slot) => {
                const isSelected = selectedTimes.includes(slot.start);
                return (
                  <button
                    key={slot.start}
                    type="button"
                    onClick={() => toggleTime(slot.start)}
                    className={`py-2 px-2 rounded-xl border font-bold text-xs flex items-center justify-center gap-1.5 transition cursor-pointer ${
                      isSelected
                        ? 'bg-teal-600 text-white border-teal-600 shadow-xs'
                        : 'bg-slate-50 dark:bg-slate-800/60 text-slate-700 dark:text-slate-200 border-slate-200 dark:border-slate-700 hover:border-teal-400'
                    }`}
                  >
                    {isSelected ? (
                      <CheckSquare className="w-3.5 h-3.5 shrink-0" />
                    ) : (
                      <Square className="w-3.5 h-3.5 text-slate-400 shrink-0" />
                    )}
                    <span className="font-mono">{slot.start}</span>
                  </button>
                );
              })}
            </div>
          </div>

          {/* Step 2: Select Days of the Week */}
          <div className="space-y-2.5 pt-2 border-t border-slate-100 dark:border-slate-800">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="font-extrabold text-sm text-slate-900 dark:text-white">
                2. {language === 'ar' ? 'اختر الأيام' : language === 'he' ? 'בחר ימים בשבוע' : 'Apply to Days of the Week'} ({selectedDays.length})
              </span>
              <div className="flex items-center gap-1.5">
                <button
                  type="button"
                  onClick={() => setSelectedDays([0, 1, 2, 3, 4])}
                  className="px-2.5 py-1 rounded-lg bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-200 font-bold text-[11px] cursor-pointer"
                >
                  Sun–Thu
                </button>
                <button
                  type="button"
                  onClick={() => setSelectedDays([0, 1, 2, 3, 4, 5, 6])}
                  className="px-2.5 py-1 rounded-lg bg-teal-50 dark:bg-teal-950/40 text-teal-700 dark:text-teal-300 border border-teal-200 dark:border-teal-800 font-bold text-[11px] cursor-pointer"
                >
                  Every Day
                </button>
              </div>
            </div>

            <div className="grid grid-cols-7 gap-2">
              {DAY_LABELS.map((d) => {
                const isSelected = selectedDays.includes(d.idx);
                return (
                  <button
                    key={d.idx}
                    type="button"
                    onClick={() => toggleDay(d.idx)}
                    className={`py-2.5 rounded-xl border font-extrabold text-xs transition cursor-pointer flex flex-col items-center justify-center gap-0.5 ${
                      isSelected
                        ? 'bg-emerald-600 text-white border-emerald-600 shadow-xs'
                        : 'bg-slate-50 dark:bg-slate-800/60 text-slate-600 dark:text-slate-300 border-slate-200 dark:border-slate-700 hover:border-emerald-400'
                    }`}
                  >
                    <span>{language === 'ar' ? d.ar : language === 'he' ? d.he : d.en}</span>
                    {isSelected && <Check className="w-3 h-3" />}
                  </button>
                );
              })}
            </div>
          </div>

          {/* Step 3: Repeat Schedule */}
          <div className="space-y-2 pt-2 border-t border-slate-100 dark:border-slate-800">
            <span className="font-extrabold text-sm text-slate-900 dark:text-white block">
              3. {language === 'ar' ? 'تكرار المواعيد' : language === 'he' ? 'תדירות' : 'Repeat Schedule'}
            </span>
            <div className="grid grid-cols-2 gap-2.5">
              <button
                type="button"
                onClick={() => setRepeatMode('REGULAR')}
                className={`p-3 rounded-xl border text-start transition cursor-pointer ${
                  repeatMode === 'REGULAR'
                    ? 'bg-teal-50 dark:bg-teal-950/40 border-teal-500 ring-2 ring-teal-500/20'
                    : 'bg-slate-50 dark:bg-slate-800/40 border-slate-200 dark:border-slate-700'
                }`}
              >
                <span className="font-extrabold text-slate-900 dark:text-white block">
                  {language === 'ar' ? 'متكرر أسبوعياً (طوال الشهر)' : language === 'he' ? 'קבוע מדי שבוע (כל החודש)' : 'Recurring Weekly (All Month)'}
                </span>
                <span className="text-[11px] text-slate-500">
                  Open every week on the selected days
                </span>
              </button>

              <button
                type="button"
                onClick={() => setRepeatMode('ONE_TIME')}
                className={`p-3 rounded-xl border text-start transition cursor-pointer ${
                  repeatMode === 'ONE_TIME'
                    ? 'bg-amber-50 dark:bg-amber-950/40 border-amber-500 ring-2 ring-amber-500/20'
                    : 'bg-slate-50 dark:bg-slate-800/40 border-slate-200 dark:border-slate-700'
                }`}
              >
                <span className="font-extrabold text-slate-900 dark:text-white block">
                  {language === 'ar' ? 'مرة واحدة فقط' : language === 'he' ? 'חד פעמי' : 'One-Time Slots'}
                </span>
                <span className="text-[11px] text-slate-500">
                  Single-occurrence availability
                </span>
              </button>
            </div>
          </div>
        </div>

        {/* Footer */}
        <div className="p-4 sm:p-5 bg-slate-50 dark:bg-slate-800/40 border-t border-slate-200 dark:border-slate-800 flex items-center justify-between gap-3 shrink-0">
          <span className="text-xs font-bold text-slate-600 dark:text-slate-300">
            {totalCombinations > 0
              ? `${selectedTimes.length} slots × ${selectedDays.length} days = ${totalCombinations} slots`
              : language === 'ar'
              ? 'اختر الأوقات والأيام للبدء'
              : 'Select slots and days to continue'}
          </span>

          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={onClose}
              className="px-4 py-2.5 rounded-xl bg-white dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-200 font-bold text-xs cursor-pointer"
            >
              Cancel
            </button>
            <button
              type="button"
              disabled={submitting || totalCombinations === 0}
              onClick={handleConfirm}
              className="px-5 py-2.5 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-extrabold text-xs flex items-center gap-1.5 shadow-sm cursor-pointer disabled:opacity-50"
            >
              <Sparkles className="w-4 h-4" />
              <span>
                {submitting
                  ? 'Opening...'
                  : language === 'ar'
                  ? `فتح ${totalCombinations} موعد`
                  : language === 'he'
                  ? `פתח ${totalCombinations} שעות`
                  : `Open ${totalCombinations} Slots`}
              </span>
            </button>
          </div>
        </div>
      </div>
    </div>
  );
};

export default BulkOpenSlotsModal;
