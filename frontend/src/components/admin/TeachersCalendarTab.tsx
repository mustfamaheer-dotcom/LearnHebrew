import React, { useState, useMemo } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { toast } from '../../store/toastStore';
import {
  Calendar as CalendarIcon,
  CalendarDays,
  CalendarRange,
  Clock,
  User,
  Filter,
  Search,
  ChevronLeft,
  ChevronRight,
  CheckCircle2,
  AlertCircle,
  Video,
  X,
  ExternalLink,
  Layers,
  Sparkles,
  Info,
  Check,
  ChevronDown,
} from 'lucide-react';
import {
  formatTo12Hour,
  formatSlotRange12Hour,
  calculateSlotEndTime,
  zonedTimeToUtcIso,
  ISRAEL_TZ_LABEL,
} from '../../lib/timeUtils';

export type CalendarViewMode = 'matrix' | 'detailed';
export type LessonFilterCategory = 'ALL' | 'REGULAR' | 'ONE_TIME';

interface TeachersCalendarTabProps {
  initialTeacherId?: string;
  isTeacherSelfView?: boolean;
}

const DAYS_HEADER = [
  { dayIndex: 1, labelEn: 'Mon', labelHe: 'שני', labelAr: 'الإثنين', fullEn: 'Monday', fullHe: 'יום שני', fullAr: 'يوم الإثنين' },
  { dayIndex: 2, labelEn: 'Tue', labelHe: 'שלישי', labelAr: 'الثلاثاء', fullEn: 'Tuesday', fullHe: 'יום שלישי', fullAr: 'يوم الثلاثاء' },
  { dayIndex: 3, labelEn: 'Wed', labelHe: 'רביעי', labelAr: 'الأربعاء', fullEn: 'Wednesday', fullHe: 'יום רביעי', fullAr: 'يوم الأربعاء' },
  { dayIndex: 4, labelEn: 'Thu', labelHe: 'חמישי', labelAr: 'الخميس', fullEn: 'Thursday', fullHe: 'יום חמישי', fullAr: 'يوم الخميس' },
  { dayIndex: 5, labelEn: 'Fri', labelHe: 'שישי', labelAr: 'الجمعة', fullEn: 'Friday', fullHe: 'יום שישי', fullAr: 'يوم الجمعة' },
  { dayIndex: 6, labelEn: 'Sat', labelHe: 'שבת', labelAr: 'السبت', fullEn: 'Saturday', fullHe: 'יום שבת', fullAr: 'يوم السبت' },
  { dayIndex: 0, labelEn: 'Sun', labelHe: 'ראשון', labelAr: 'الأحد', fullEn: 'Sunday', fullHe: 'יום ראשון', fullAr: 'يوم الأحد' },
];

/** Format a local Date as YYYY-MM-DD without UTC midnight shift */
function formatLocalDateStr(d: Date): string {
  const y = d.getFullYear();
  const m = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${y}-${m}-${day}`;
}

/** Parse YYYY-MM-DD as local midnight (prevents off-by-one weekday shifts) */
function parseLocalDateStr(dStr: string): Date {
  const [y, m, day] = dStr.split('-').map(Number);
  return new Date(y, (m || 1) - 1, day || 1);
}

/** Hoisted single Intl.DateTimeFormat instance (avoids 1,000+ slow constructor calls per render) */
const ISRAEL_DTF = new Intl.DateTimeFormat('en-CA', {
  timeZone: 'Asia/Jerusalem',
  year: 'numeric',
  month: '2-digit',
  day: '2-digit',
  hour: '2-digit',
  minute: '2-digit',
  hour12: false,
});

/** Convert an ISO timestamp to Israel (Asia/Jerusalem) date & HH:mm */
function getIsraelDateAndTime(isoStr: string): { dateStr: string; timeStr: string; startMins: number } {
  const date = new Date(isoStr);
  const parts = ISRAEL_DTF.formatToParts(date);
  let y = '0000', mo = '01', d = '01', hh = '00', mm = '00';
  for (let i = 0; i < parts.length; i++) {
    const p = parts[i];
    if (p.type === 'year') y = p.value;
    else if (p.type === 'month') mo = p.value;
    else if (p.type === 'day') d = p.value;
    else if (p.type === 'hour') hh = p.value === '24' ? '00' : p.value;
    else if (p.type === 'minute') mm = p.value;
  }
  return {
    dateStr: `${y}-${mo}-${d}`,
    timeStr: `${hh}:${mm}`,
    startMins: Number(hh) * 60 + Number(mm),
  };
}

function timeToMinutes(t: string): number {
  const [h, m] = t.split(':').map(Number);
  return (h || 0) * 60 + (m || 0);
}

function addMinutesToTime(t: string, add: number): string {
  const total = timeToMinutes(t) + add;
  const h = Math.floor(total / 60) % 24;
  const m = total % 60;
  return `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
}

function normalizeDuration(raw?: number | null): 25 | 40 | 55 {
  if (raw === 55) return 55;
  if (raw === 40) return 40;
  return 25;
}

export interface StudentPackageSummary {
  durationMinutes: 25 | 40 | 55;
  sessionTypeId?: string;
  packageName: string | null;
  remainingLessons: number;
  totalLessons: number;
  usedLessons: number;
  maxWeeklyRegular: number;
  hasActivePackage: boolean;
}

function extractStudentPackageInfo(student: any): StudentPackageSummary {
  const balances: any[] = Array.isArray(student?.sessionBalances) ? student.sessionBalances : [];
  const activeBalances = balances.filter((sb) => Number(sb.balance || 0) > 0);
  const activePkg = Array.isArray(student?.packages) ? student.packages[0] : null;
  const pkgItems: any[] = Array.isArray(activePkg?.package?.sessionItems) ? activePkg.package.sessionItems : [];

  // Resolve duration: active positive session balance -> active package session item -> default 25
  const primaryBalance = activeBalances[0] || balances[0];
  const primaryPkgItem = pkgItems[0];
  const rawDuration =
    primaryBalance?.sessionType?.durationMinutes ??
    primaryPkgItem?.sessionType?.durationMinutes ??
    25;
  const durationMinutes = normalizeDuration(Number(rawDuration));
  const sessionTypeId = primaryBalance?.sessionType?.id || primaryPkgItem?.sessionType?.id;

  const totalBalanceCredits = balances.reduce((sum, sb) => sum + Number(sb.balance || 0), 0);
  const pkgTotal = Number(activePkg?.lessonsTotal || activePkg?.package?.totalLessons || 0);
  const pkgUsed = Number(activePkg?.lessonsUsed || 0);
  const pkgRemaining = Math.max(0, pkgTotal - pkgUsed);

  const remainingLessons = totalBalanceCredits > 0 ? totalBalanceCredits : pkgRemaining;
  const totalLessons = pkgTotal > 0 ? pkgTotal : remainingLessons;
  const usedLessons = pkgTotal > 0 ? Math.min(pkgTotal, pkgUsed) : 0;

  let maxWeeklyRegular = 1;
  if (totalLessons >= 4) {
    maxWeeklyRegular = Math.min(7, Math.max(1, Math.floor(totalLessons / 4)));
  } else {
    maxWeeklyRegular = Math.min(7, Math.max(1, Math.floor(remainingLessons / 4)));
  }

  return {
    durationMinutes,
    sessionTypeId,
    packageName: activePkg?.package?.name || null,
    remainingLessons,
    totalLessons,
    usedLessons,
    maxWeeklyRegular,
    hasActivePackage: Boolean(activePkg || remainingLessons > 0),
  };
}

export const TeachersCalendarTab: React.FC<TeachersCalendarTabProps> = ({
  initialTeacherId,
  isTeacherSelfView = false,
}) => {
  const { language } = useTranslation();
  const queryClient = useQueryClient();
  const isHe = language === 'he';
  const isAr = language === 'ar';
  const isRtl = isHe || isAr;

  // 1. View & Filter States
  const [viewMode, setViewMode] = useState<CalendarViewMode>('matrix');
  const [categoryFilter, setCategoryFilter] = useState<LessonFilterCategory>('ALL');
  const [hideInactiveRows, setHideInactiveRows] = useState(true);
  const [teacherSearchQuery, setTeacherSearchQuery] = useState('');
  const [isTeacherDropdownOpen, setIsTeacherDropdownOpen] = useState(false);

  // Detailed View: Week Navigation state (defaults to Monday of current week)
  const [currentWeekOffset, setCurrentWeekOffset] = useState(0);

  // Popover state for 4-week matrix cell
  const [activePopover, setActivePopover] = useState<{
    time: string;
    dayIndex: number;
    dayLabel: string;
    targetDates: Array<{
      dateStr: string;
      formattedDate: string;
      isBooked: boolean;
      lesson?: any;
    }>;
  } | null>(null);

  // Modal state for viewing booked lesson details
  const [selectedLessonModal, setSelectedLessonModal] = useState<any | null>(null);

  // Top-level Student Configuration (filters teacher availability dynamically to student's package duration)
  const [configStudentId, setConfigStudentId] = useState<string>('');
  const [configStudentSearch, setConfigStudentSearch] = useState<string>('');
  const [isConfigStudentOpen, setIsConfigStudentOpen] = useState<boolean>(false);
  const [highlightedConfigIdx, setHighlightedConfigIdx] = useState<number>(0);
  const configStudentRef = React.useRef<HTMLDivElement>(null);

  // Multi-slot Regular Weekly Selection (allows picking up to student's package weekly limit in one booking!)
  const [selectedRegularSlots, setSelectedRegularSlots] = useState<
    Array<{ dayOfWeek: number; startTime: string; dayLabel: string }>
  >([]);

  // Quick-booking state inside the 4-Week Slot Breakdown Modal
  const [bookingStudentId, setBookingStudentId] = useState<string>('');
  const [bookingStudentSearch, setBookingStudentSearch] = useState<string>('');
  const [isStudentDropdownOpen, setIsStudentDropdownOpen] = useState<boolean>(false);
  const [highlightedStudentIdx, setHighlightedStudentIdx] = useState<number>(0);
  const studentComboRef = React.useRef<HTMLDivElement>(null);
  const [bookingType, setBookingType] = useState<'REGULAR' | 'ONE_TIME'>('REGULAR');
  const [bookingDuration, setBookingDuration] = useState<25 | 40 | 55>(25);
  const [bookingSingleDateStr, setBookingSingleDateStr] = useState<string>('');

  // Close top-level student combobox on outside click
  React.useEffect(() => {
    if (!isConfigStudentOpen) return;
    const onMouseDown = (e: MouseEvent) => {
      if (configStudentRef.current && !configStudentRef.current.contains(e.target as Node)) {
        setIsConfigStudentOpen(false);
      }
    };
    document.addEventListener('mousedown', onMouseDown);
    return () => document.removeEventListener('mousedown', onMouseDown);
  }, [isConfigStudentOpen]);

  // Close modal student combobox on outside click
  React.useEffect(() => {
    if (!isStudentDropdownOpen) return;
    const onMouseDown = (e: MouseEvent) => {
      if (studentComboRef.current && !studentComboRef.current.contains(e.target as Node)) {
        setIsStudentDropdownOpen(false);
      }
    };
    document.addEventListener('mousedown', onMouseDown);
    return () => document.removeEventListener('mousedown', onMouseDown);
  }, [isStudentDropdownOpen]);

  // Fetch students list for Admin Student Configuration + quick-booking
  const { data: studentsForBooking = [], isLoading: isLoadingStudentsForBooking } = useQuery({
    queryKey: ['adminStudentsForCalendarBooking'],
    queryFn: async () => {
      const res = await api.get('/students');
      return res.data?.students || res.data || [];
    },
    enabled: !isTeacherSelfView,
    staleTime: 60 * 1000,
  });

  const selectedConfigStudent = useMemo(() => {
    const list = Array.isArray(studentsForBooking) ? studentsForBooking : [];
    return list.find((s: any) => s.id === configStudentId) || null;
  }, [studentsForBooking, configStudentId]);

  const selectedConfigPkgInfo = useMemo(() => {
    return selectedConfigStudent ? extractStudentPackageInfo(selectedConfigStudent) : null;
  }, [selectedConfigStudent]);

  // Active schedule duration: automatically adapts to the selected student's package duration (25m / 40m / 55m)
  const activeDurationMinutes: 25 | 40 | 55 = selectedConfigPkgInfo?.durationMinutes || 25;

  const filteredConfigStudents = useMemo(() => {
    const q = configStudentSearch.trim().toLowerCase();
    const list = Array.isArray(studentsForBooking) ? studentsForBooking : [];
    if (!q) return list.slice(0, 30);
    return list
      .filter((s: any) => {
        const name = `${s.user?.firstName || ''} ${s.user?.lastName || ''}`.toLowerCase();
        const email = (s.user?.email || '').toLowerCase();
        const phone = (s.user?.phone || '').toLowerCase();
        return name.includes(q) || email.includes(q) || phone.includes(q);
      })
      .slice(0, 30);
  }, [studentsForBooking, configStudentSearch]);

  // Reset booking selection whenever a new slot popover opens (pre-filling top-level selected student & package duration)
  React.useEffect(() => {
    if (activePopover) {
      const openWeeks = activePopover.targetDates.filter((w) => !w.isBooked);
      const preferredType: 'REGULAR' | 'ONE_TIME' =
        categoryFilter === 'ONE_TIME'
          ? 'ONE_TIME'
          : openWeeks.length === 4
          ? 'REGULAR'
          : 'ONE_TIME';
      setBookingType(preferredType);
      setBookingSingleDateStr(openWeeks[0]?.dateStr || '');
      setBookingStudentSearch('');
      setBookingStudentId(configStudentId || '');
      setBookingDuration(selectedConfigPkgInfo?.durationMinutes || 25);
      setIsStudentDropdownOpen(false);
      setHighlightedStudentIdx(0);
    }
  }, [activePopover, configStudentId, selectedConfigPkgInfo, categoryFilter]);

  const selectedBookingStudent = useMemo(() => {
    const list = Array.isArray(studentsForBooking) ? studentsForBooking : [];
    return list.find((s: any) => s.id === bookingStudentId) || null;
  }, [studentsForBooking, bookingStudentId]);

  const selectedBookingPkgInfo = useMemo(() => {
    return selectedBookingStudent ? extractStudentPackageInfo(selectedBookingStudent) : null;
  }, [selectedBookingStudent]);

  const filteredStudentsForBooking = useMemo(() => {
    const q = bookingStudentSearch.trim().toLowerCase();
    const list = Array.isArray(studentsForBooking) ? studentsForBooking : [];
    if (!q) return list.slice(0, 30);
    return list
      .filter((s: any) => {
        const name = `${s.user?.firstName || ''} ${s.user?.lastName || ''}`.toLowerCase();
        const email = (s.user?.email || '').toLowerCase();
        const phone = (s.user?.phone || '').toLowerCase();
        return name.includes(q) || email.includes(q) || phone.includes(q);
      })
      .slice(0, 30);
  }, [studentsForBooking, bookingStudentSearch]);

  const confirmCalendarBookingMutation = useMutation({
    mutationFn: async () => {
      if (!activePopover || !activeTeacher?.id || !bookingStudentId) {
        throw new Error('Please select a student first.');
      }
      if (bookingType === 'REGULAR') {
        return api.post('/lessons/regular', {
          teacherId: activeTeacher.id,
          studentId: bookingStudentId,
          durationMinutes: bookingDuration,
          ...(selectedBookingPkgInfo?.durationMinutes === bookingDuration && selectedBookingPkgInfo?.sessionTypeId
            ? { sessionTypeId: selectedBookingPkgInfo.sessionTypeId }
            : {}),
          recurringSlots: [
            {
              dayOfWeek: activePopover.dayIndex,
              startTime: activePopover.time,
            },
          ],
        });
      }
      const targetDate = bookingSingleDateStr || activePopover.targetDates.find((w) => !w.isBooked)?.dateStr;
      if (!targetDate) {
        throw new Error('No available date selected.');
      }
      return api.post('/lessons', {
        teacherId: activeTeacher.id,
        studentId: bookingStudentId,
        scheduledAt: zonedTimeToUtcIso(targetDate, activePopover.time),
        durationMinutes: bookingDuration,
        lessonType: 'ONE_TIME',
      });
    },
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: ['teacherCalendarData'] });
      queryClient.invalidateQueries({ queryKey: ['lessons'] });
      queryClient.invalidateQueries({ queryKey: ['adminStudentsForCalendarBooking'] });
      toast.success(
        bookingType === 'REGULAR'
          ? isAr
            ? 'تم تأكيد الحجز الأسبوعي المنتظم (4 أسابيع) بنجاح!'
            : isHe
            ? 'החוג השבועי הקבוע (4 שבועות) נקבע בהצלחה!'
            : 'Regular 4-week booking confirmed successfully!'
          : isAr
          ? 'تم تأكيد حجز الدرس الفردي بنجاح!'
          : isHe
          ? 'השיעור הבודד נקבע בהצלחה!'
          : 'Single lesson booking confirmed successfully!'
      );
      setActivePopover(null);
    },
    onError: (err: any) => {
      const msg =
        err?.response?.data?.message ||
        err?.response?.data?.error ||
        err?.message ||
        (isAr ? 'فشل تأكيد الحجز' : isHe ? 'שגיאה בביצוע ההזמנה' : 'Failed to confirm booking');
      toast.error(msg);
    },
  });

  // 2. Fetch All Teachers
  const { data: teachers = [], isLoading: isLoadingTeachers } = useQuery({
    queryKey: ['teachersListForCalendar'],
    queryFn: async () => {
      const res = await api.get('/teachers');
      return res.data.teachers || [];
    },
  });

  // Selected Teacher state
  const [selectedTeacherId, setSelectedTeacherId] = useState<string>(() => {
    return initialTeacherId || '';
  });

  // Automatically select first teacher once loaded if none selected
  React.useEffect(() => {
    if (!selectedTeacherId && teachers.length > 0) {
      setSelectedTeacherId(initialTeacherId || teachers[0].id);
    }
  }, [teachers, selectedTeacherId, initialTeacherId]);

  const activeTeacher = useMemo(() => {
    return teachers.find((t: any) => t.id === selectedTeacherId || t.userId === selectedTeacherId) || teachers[0];
  }, [teachers, selectedTeacherId]);

  // Clear multi-slot selection when switching teacher or student
  React.useEffect(() => {
    setSelectedRegularSlots([]);
  }, [selectedTeacherId, configStudentId]);

  const maxWeeklyAllowedForConfig = selectedConfigPkgInfo?.maxWeeklyRegular || 1;

  const toggleRegularSlot = (dayIndex: number, startTime: string, dayLabel: string) => {
    setSelectedRegularSlots((prev) => {
      const exists = prev.some((s) => s.dayOfWeek === dayIndex && s.startTime === startTime);
      if (exists) {
        return prev.filter((s) => !(s.dayOfWeek === dayIndex && s.startTime === startTime));
      }
      if (prev.length >= maxWeeklyAllowedForConfig) {
        toast.error(
          isAr
            ? `باقة الطالب تسمح بحد أقصى ${maxWeeklyAllowedForConfig} موعد أسبوعي منتظم في المرة الواحدة.`
            : isHe
            ? `חבילת התלמיד מאפשרת עד ${maxWeeklyAllowedForConfig} מועדים קבועים בשבוע.`
            : `This student's package allows up to ${maxWeeklyAllowedForConfig} weekly regular slot${maxWeeklyAllowedForConfig > 1 ? 's' : ''} at a time.`
        );
        return prev;
      }
      return [...prev, { dayOfWeek: dayIndex, startTime, dayLabel }];
    });
  };

  const confirmMultiRegularBookingMutation = useMutation({
    mutationFn: async () => {
      if (!activeTeacher?.id || !configStudentId || selectedRegularSlots.length === 0) {
        throw new Error('Please select a student and at least one weekly slot.');
      }
      return api.post('/lessons/regular', {
        teacherId: activeTeacher.id,
        studentId: configStudentId,
        durationMinutes: activeDurationMinutes,
        ...(selectedConfigPkgInfo?.sessionTypeId ? { sessionTypeId: selectedConfigPkgInfo.sessionTypeId } : {}),
        recurringSlots: selectedRegularSlots.map((s) => ({
          dayOfWeek: s.dayOfWeek,
          startTime: s.startTime,
        })),
      });
    },
    onSuccess: () => {
      const count = selectedRegularSlots.length;
      queryClient.invalidateQueries({ queryKey: ['teacherCalendarData'] });
      queryClient.invalidateQueries({ queryKey: ['lessons'] });
      queryClient.invalidateQueries({ queryKey: ['adminStudentsForCalendarBooking'] });
      toast.success(
        isAr
          ? `تم تأكيد الحجز المنتظم لـ ${count} موعد أسبوعي (${count * 4} حصة) بنجاح!`
          : isHe
          ? `נקבעו בהצלחה ${count} מועדים שבועיים קבועים (${count * 4} שיעורים)!`
          : `Confirmed ${count} weekly regular slot${count > 1 ? 's' : ''} (${count * 4} lessons across 4 weeks)!`
      );
      setSelectedRegularSlots([]);
    },
    onError: (err: any) => {
      const msg =
        err?.response?.data?.message ||
        err?.response?.data?.error ||
        err?.message ||
        (isAr ? 'فشل تأكيد الحجز المنتظم' : isHe ? 'שגיאה בביצוע ההזמנה הקבועה' : 'Failed to confirm regular booking');
      toast.error(msg);
    },
  });

  // 3. Fetch Selected Teacher's Calendar (slots & lessons)
  const { data: calendarData, isLoading: isLoadingCalendar } = useQuery({
    queryKey: ['teacherCalendarData', activeTeacher?.id],
    queryFn: async () => {
      if (!activeTeacher?.id) return { slots: [], lessons: [] };
      const res = await api.get(`/teachers/${activeTeacher.id}/calendar`);
      return res.data;
    },
    enabled: !!activeTeacher?.id,
  });

  const slots: any[] = calendarData?.slots || [];
  const lessons: any[] = calendarData?.lessons || [];

  // Filter lessons based on category filter
  const activeLessons = useMemo(() => {
    return lessons.filter((l: any) => {
      if (l.status === 'CANCELLED_BY_STUDENT' || l.status === 'CANCELLED_BY_TEACHER') return false;
      if (categoryFilter === 'REGULAR' && l.lessonType !== 'REGULAR') return false;
      if (categoryFilter === 'ONE_TIME' && l.lessonType !== 'ONE_TIME') return false;
      return true;
    });
  }, [lessons, categoryFilter]);

  // Pre-calculate 4 upcoming dates + formatted labels ONCE per language (zero per-cell Date formatting)
  const day4WeekDates = useMemo(() => {
    const locale = isAr ? 'ar-EG' : isHe ? 'he-IL' : 'en-US';
    const fullFmt = new Intl.DateTimeFormat(locale, { weekday: 'short', month: 'short', day: 'numeric' });
    const shortFmt = new Intl.DateTimeFormat(locale, { month: 'numeric', day: 'numeric' });
    const map: Record<number, Array<{ dateStr: string; formattedDate: string; shortDate: string }>> = {};
    const now = new Date();
    now.setHours(0, 0, 0, 0);

    DAYS_HEADER.forEach(({ dayIndex }) => {
      const dates: Array<{ dateStr: string; formattedDate: string; shortDate: string }> = [];
      const currentDay = now.getDay();
      let diff = dayIndex - currentDay;
      if (diff < 0) diff += 7;

      const base = new Date(now);
      base.setDate(now.getDate() + diff);

      for (let w = 0; w < 4; w++) {
        const d = new Date(base);
        d.setDate(base.getDate() + w * 7);
        dates.push({
          dateStr: formatLocalDateStr(d),
          formattedDate: fullFmt.format(d),
          shortDate: shortFmt.format(d),
        });
      }
      map[dayIndex] = dates;
    });
    return map;
  }, [isAr, isHe]);

  // Compute all unique start times present in teacher's slots
  const uniqueTimes = useMemo(() => {
    const timeSet = new Set<string>();
    slots.forEach((s: any) => {
      if (s.startTime) timeSet.add(s.startTime);
    });

    if (!hideInactiveRows || timeSet.size === 0) {
      const fullTimes: string[] = [];
      for (let h = 8; h <= 21; h++) {
        fullTimes.push(`${String(h).padStart(2, '0')}:00`);
        fullTimes.push(`${String(h).padStart(2, '0')}:30`);
      }
      return fullTimes;
    }

    return Array.from(timeSet).sort();
  }, [slots, hideInactiveRows]);

  // Pre-index teacher slots for O(1) lookup (eliminates thousands of .some()/.find() scans per render)
  const slotIndex = useMemo(() => {
    const recurringSet = new Set<string>(); // `${dayOfWeek}|${startTime}`
    const dateSlotMap = new Map<string, any>(); // `${dateStr}|${startTime}` -> slot
    for (let i = 0; i < slots.length; i++) {
      const s = slots[i];
      if (!s.startTime) continue;
      if (typeof s.dayOfWeek === 'number') {
        recurringSet.add(`${s.dayOfWeek}|${s.startTime}`);
      }
      if (s.date) {
        const dStr = formatLocalDateStr(new Date(s.date));
        dateSlotMap.set(`${dStr}|${s.startTime}`, s);
      }
    }
    return { recurringSet, dateSlotMap };
  }, [slots]);

  // Pre-index active lessons by Asia/Jerusalem dateStr ONCE (eliminates 1,000+ Intl.DateTimeFormat calls per render)
  const lessonsByDate = useMemo(() => {
    const map = new Map<string, Array<{ lesson: any; startMins: number; endMins: number }>>();
    for (let i = 0; i < activeLessons.length; i++) {
      const l = activeLessons[i];
      if (!l.scheduledAt) continue;
      const { dateStr, startMins } = getIsraelDateAndTime(l.scheduledAt);
      const endMins = startMins + Number(l.durationMinutes || 25);
      let list = map.get(dateStr);
      if (!list) {
        list = [];
        map.set(dateStr, list);
      }
      list.push({ lesson: l, startMins, endMins });
    }
    return map;
  }, [activeLessons]);

  // Pre-compute the entire 4-Week Matrix in ONE memoized pass (zero work on keystrokes/modal clicks)
  const matrixBreakdowns = useMemo(() => {
    const result = new Map<
      string,
      {
        hasSlotConfigured: boolean;
        weekDetails: Array<{
          dateStr: string;
          formattedDate: string;
          shortDate: string;
          isBooked: boolean;
          lesson?: any;
        }>;
        unavailableCount: number;
        allAvailable: boolean;
        allUnavailable: boolean;
      } | null
    >();

    const needsTwoBlocks = activeDurationMinutes > 30;
    const hasStudentFilter = Boolean(selectedConfigStudent);

    const hasTeacherSlotAt = (
      dayIndex: number,
      targetDates: Array<{ dateStr: string }>,
      checkTime: string
    ) => {
      if (slotIndex.recurringSet.has(`${dayIndex}|${checkTime}`)) return true;
      for (let i = 0; i < targetDates.length; i++) {
        if (slotIndex.dateSlotMap.has(`${targetDates[i].dateStr}|${checkTime}`)) return true;
      }
      return false;
    };

    for (let tIdx = 0; tIdx < uniqueTimes.length; tIdx++) {
      const timeStr = uniqueTimes[tIdx];
      const nextBlockTime = needsTwoBlocks ? addMinutesToTime(timeStr, 30) : '';
      const slotStartMins = timeToMinutes(timeStr);
      const slotEndMins = slotStartMins + activeDurationMinutes;

      for (let dIdx = 0; dIdx < DAYS_HEADER.length; dIdx++) {
        const dayIndex = DAYS_HEADER[dIdx].dayIndex;
        const key = `${dayIndex}|${timeStr}`;
        const targetDates = day4WeekDates[dayIndex] || [];

        if (!hasTeacherSlotAt(dayIndex, targetDates, timeStr)) {
          result.set(key, null);
          continue;
        }

        const hasSecondBlock = !needsTwoBlocks || hasTeacherSlotAt(dayIndex, targetDates, nextBlockTime);
        if (hasStudentFilter && needsTwoBlocks && !hasSecondBlock) {
          result.set(key, null);
          continue;
        }

        let unavailableCount = 0;
        const weekDetails = targetDates.map((td) => {
          const dayLessons = lessonsByDate.get(td.dateStr);
          let bookedLesson: any = undefined;
          if (dayLessons) {
            for (let k = 0; k < dayLessons.length; k++) {
              const dl = dayLessons[k];
              if (slotStartMins < dl.endMins && slotEndMins > dl.startMins) {
                bookedLesson = dl.lesson;
                break;
              }
            }
          }

          const s1 = slotIndex.dateSlotMap.get(`${td.dateStr}|${timeStr}`);
          const blocked1 = s1?.isBooked === true || s1?.isAvailable === false;
          const s2 = needsTwoBlocks ? slotIndex.dateSlotMap.get(`${td.dateStr}|${nextBlockTime}`) : undefined;
          const blocked2 = needsTwoBlocks && (!hasSecondBlock || s2?.isBooked === true || s2?.isAvailable === false);

          const isBooked = !!bookedLesson || blocked1 || blocked2;
          if (isBooked) unavailableCount++;

          return {
            dateStr: td.dateStr,
            formattedDate: td.formattedDate,
            shortDate: td.shortDate,
            isBooked,
            lesson: bookedLesson,
          };
        });

        result.set(key, {
          hasSlotConfigured: true,
          weekDetails,
          unavailableCount,
          allAvailable: unavailableCount === 0,
          allUnavailable: unavailableCount === 4,
        });
      }
    }

    return result;
  }, [uniqueTimes, activeDurationMinutes, selectedConfigStudent, slotIndex, lessonsByDate, day4WeekDates]);

  // Detailed Weekly Calendar Dates calculation (7 days of selected week)
  const detailedWeekDates = useMemo(() => {
    const today = new Date();
    today.setHours(0, 0, 0, 0);

    // Calculate Monday of current week offset
    const currentDay = today.getDay(); // 0 = Sun
    const mondayOffset = currentDay === 0 ? -6 : 1 - currentDay;

    const monday = new Date(today);
    monday.setDate(today.getDate() + mondayOffset + currentWeekOffset * 7);

    const weekDays: Array<{
      date: Date;
      dateStr: string;
      dayIndex: number;
      dayLabel: string;
      dayNumber: number;
      monthName: string;
      isToday: boolean;
    }> = [];

    for (let i = 0; i < 7; i++) {
      const d = new Date(monday);
      d.setDate(monday.getDate() + i);
      const dStr = formatLocalDateStr(d);
      const isToday = d.toDateString() === new Date().toDateString();

      weekDays.push({
        date: d,
        dateStr: dStr,
        dayIndex: d.getDay(),
        dayLabel: d.toLocaleDateString(isAr ? 'ar-EG' : isHe ? 'he-IL' : 'en-US', { weekday: 'short' }),
        dayNumber: d.getDate(),
        monthName: d.toLocaleDateString(isAr ? 'ar-EG' : isHe ? 'he-IL' : 'en-US', { month: 'short' }),
        isToday,
      });
    }

    return weekDays;
  }, [currentWeekOffset, isHe, isAr]);

  // Current month/year label for Detailed View header
  const weekMonthYearLabel = useMemo(() => {
    if (detailedWeekDates.length === 0) return '';
    const firstDay = detailedWeekDates[0].date;
    const lastDay = detailedWeekDates[6].date;
    const month1 = firstDay.toLocaleDateString(isAr ? 'ar-EG' : isHe ? 'he-IL' : 'en-US', { month: 'long', year: 'numeric' });
    const month2 = lastDay.toLocaleDateString(isAr ? 'ar-EG' : isHe ? 'he-IL' : 'en-US', { month: 'long', year: 'numeric' });
    return month1 === month2 ? month1 : `${month1} – ${month2}`;
  }, [detailedWeekDates, isHe, isAr]);

  // Filtered teachers list for searchable dropdown
  const filteredTeachers = useMemo(() => {
    if (!teacherSearchQuery.trim()) return teachers;
    const q = teacherSearchQuery.toLowerCase();
    return teachers.filter((t: any) => {
      const name = `${t.user?.firstName || ''} ${t.user?.lastName || ''}`.toLowerCase();
      const bio = (t.bio || '').toLowerCase();
      return name.includes(q) || bio.includes(q);
    });
  }, [teachers, teacherSearchQuery]);

  // Total configured slots count in active view
  const totalConfiguredSlotsCount = useMemo(() => {
    return slots.filter((s: any) => s.isAvailable !== false).length;
  }, [slots]);

  return (
    <div className="space-y-6">
      {/* TOP HEADER CONTROLS CARD */}
      <div className="bg-white dark:bg-slate-900 rounded-3xl p-5 sm:p-7 border border-slate-200/80 dark:border-slate-800 shadow-xs space-y-5">
        
        {/* Row 1: Title, View Switcher & Teacher Dropdown */}
        <div className="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
          
          {/* Left: Title & Mode Switcher */}
          <div className="flex flex-col sm:flex-row sm:items-center gap-3">
            <div className="flex items-center gap-2.5">
              <div className="w-10 h-10 rounded-2xl bg-gradient-to-br from-brand-teal-700 to-indigo-700 text-white flex items-center justify-center font-bold shadow-xs ring-2 ring-brand-teal-400/30">
                <CalendarRange className="w-5 h-5 text-brand-olive-300" />
              </div>
              <div>
                <h2 className="text-base sm:text-lg font-black text-slate-900 dark:text-white leading-tight">
                  {viewMode === 'matrix'
                    ? (isAr ? 'مصفوفة توفر المعلم (4 أسابيع)' : isHe ? 'לוח זמינות ומועדים (4 שבועות)' : 'Teacher 4-Week Availability Matrix')
                    : (isAr ? 'التقويم الأسبوعي المفصل' : isHe ? 'לוח שבועי מפורט (Weekly Calendar)' : 'Weekly Calendar')}
                </h2>
                <p className="text-[11px] text-slate-500 dark:text-slate-400 font-medium">
                  {isAr
                    ? 'متابعة فترات المعلم، والحصص الأسبوعية الثابتة (Regular)، والحصص الفردية (One-Time)'
                    : isHe
                    ? 'מעקב מדויק אחר זמינות המורים, שיעורים קבועים (Regular) ושיעורים בודדים (One-Time)'
                    : 'Monitor teacher time slots, recurring regular classes, and one-time lessons'}
                </p>
              </div>
            </div>

            {/* View Switcher Pills */}
            <div className="p-1 rounded-2xl bg-slate-100 dark:bg-slate-800 flex items-center gap-1 border border-slate-200 dark:border-slate-700 self-start sm:self-auto">
              <button
                type="button"
                onClick={() => setViewMode('matrix')}
                className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${
                  viewMode === 'matrix'
                    ? 'bg-white dark:bg-slate-900 text-brand-teal-800 dark:text-brand-teal-300 shadow-xs'
                    : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
                }`}
              >
                <Layers className="w-3.5 h-3.5" />
                <span>{isAr ? 'مصفوفة 4 أسابيع' : isHe ? 'תצוגת 4 שבועות (Matrix)' : '4-Week Matrix'}</span>
              </button>
              <button
                type="button"
                onClick={() => setViewMode('detailed')}
                className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${
                  viewMode === 'detailed'
                    ? 'bg-white dark:bg-slate-900 text-brand-teal-800 dark:text-brand-teal-300 shadow-xs'
                    : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
                }`}
              >
                <CalendarDays className="w-3.5 h-3.5" />
                <span>{isAr ? 'التقويم الأسبوعي' : isHe ? 'לוח שבועי מפורט' : 'Weekly Calendar'}</span>
              </button>
            </div>
          </div>

          {/* Right: Teacher Selector Dropdown (with search) */}
          {!isTeacherSelfView && (
            <div className="relative min-w-[260px] sm:min-w-[300px]">
              <label className="block text-[10px] font-black uppercase tracking-wider text-slate-400 mb-1">
                {isAr ? 'اختر المعلم للمتابعة:' : isHe ? 'בחר מורה לצפייה בלוח:' : 'Select Teacher to Monitor:'}
              </label>

              <button
                type="button"
                onClick={() => setIsTeacherDropdownOpen(!isTeacherDropdownOpen)}
                className="w-full p-2.5 rounded-2xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 hover:bg-slate-100 dark:hover:bg-slate-750 flex items-center justify-between gap-3 text-start transition-all shadow-2xs"
              >
                <div className="flex items-center gap-2.5 overflow-hidden">
                  <div className="w-8 h-8 rounded-xl bg-gradient-to-br from-brand-teal-700 to-indigo-700 text-white font-black text-xs flex items-center justify-center shrink-0">
                    {activeTeacher?.user?.firstName?.charAt(0) || 'T'}
                  </div>
                  <div className="truncate">
                    <p className="font-extrabold text-xs text-slate-900 dark:text-white truncate">
                      {activeTeacher ? `${activeTeacher.user?.firstName} ${activeTeacher.user?.lastName}` : (isAr ? 'اختر معلماً' : isHe ? 'בחר מורה' : 'Select Teacher')}
                    </p>
                    <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                      {activeTeacher?.specialties?.join(', ') || (isAr ? 'معلم لغة عبرية معتمد' : isHe ? 'מורה מוסמך לעברית' : 'Certified Hebrew Instructor')}
                    </p>
                  </div>
                </div>
                <ChevronDown className={`w-4 h-4 text-slate-400 transition-transform ${isTeacherDropdownOpen ? 'rotate-180' : ''}`} />
              </button>

              {/* Dropdown Menu */}
              {isTeacherDropdownOpen && (
                <div className="absolute top-full mt-2 start-0 w-full z-40 bg-white dark:bg-slate-900 rounded-2xl border border-slate-200 dark:border-slate-700 shadow-2xl p-2 space-y-2 animate-in fade-in slide-in-from-top-2 duration-150">
                  <div className="relative">
                    <Search className="w-3.5 h-3.5 text-slate-400 absolute start-2.5 top-2.5" />
                    <input
                      type="text"
                      placeholder={isAr ? 'بحث عن معلم...' : isHe ? 'חיפוש מורה...' : 'Search teacher...'}
                      value={teacherSearchQuery}
                      onChange={(e) => setTeacherSearchQuery(e.target.value)}
                      className="w-full ps-8 pe-3 py-1.5 rounded-xl bg-slate-50 dark:bg-slate-800 text-xs font-semibold text-slate-900 dark:text-white border border-slate-200 dark:border-slate-700 focus:outline-none focus:border-brand-teal-600"
                    />
                  </div>

                  <div className="max-h-56 overflow-y-auto space-y-1 p-0.5">
                    {filteredTeachers.map((t: any) => {
                      const isSelected = t.id === activeTeacher?.id;
                      return (
                        <button
                          key={t.id}
                          type="button"
                          onClick={() => {
                            setSelectedTeacherId(t.id);
                            setIsTeacherDropdownOpen(false);
                            setActivePopover(null);
                          }}
                          className={`w-full p-2 rounded-xl text-start flex items-center justify-between gap-2 transition-all ${
                            isSelected
                              ? 'bg-brand-teal-50 dark:bg-brand-teal-950/70 text-brand-teal-800 dark:text-brand-teal-300 font-bold'
                              : 'hover:bg-slate-50 dark:hover:bg-slate-800 text-slate-700 dark:text-slate-200'
                          }`}
                        >
                          <div className="flex items-center gap-2 overflow-hidden">
                            <div className="w-7 h-7 rounded-lg bg-brand-teal-700 text-white font-bold text-[10px] flex items-center justify-center shrink-0">
                              {t.user?.firstName?.charAt(0) || 'T'}
                            </div>
                            <span className="text-xs truncate">{t.user?.firstName} {t.user?.lastName}</span>
                          </div>
                          {isSelected && <Check className="w-4 h-4 text-brand-teal-600 shrink-0" />}
                        </button>
                      );
                    })}
                  </div>
                </div>
              )}
            </div>
          )}
        </div>

        {/* Row 2: Filtering by Category (All / Regular / One-Time) & Row Toggles */}
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pt-3 border-t border-slate-100 dark:border-slate-800">
          
          {/* Categorize Pills (All vs Regular vs One-Time) */}
          <div className="flex items-center gap-1.5 p-1 bg-slate-100 dark:bg-slate-800 rounded-2xl border border-slate-200 dark:border-slate-700 overflow-x-auto">
            <button
              type="button"
              onClick={() => setCategoryFilter('ALL')}
              className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all whitespace-nowrap cursor-pointer ${
                categoryFilter === 'ALL'
                  ? 'bg-white dark:bg-slate-900 text-brand-teal-800 dark:text-brand-teal-300 shadow-xs'
                  : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
              }`}
            >
              {isAr ? 'جميع الفترات والحجوزات' : isHe ? 'כל השיעורים והמשבצות' : 'All Slots & Bookings'}
            </button>
            <button
              type="button"
              onClick={() => setCategoryFilter('REGULAR')}
              className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all whitespace-nowrap cursor-pointer ${
                categoryFilter === 'REGULAR'
                  ? 'bg-white dark:bg-slate-900 text-indigo-600 dark:text-indigo-400 shadow-xs'
                  : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
              }`}
            >
              {isAr ? 'الحصص المنتظمة فقط (Regular)' : isHe ? 'חוגים שבועיים קבועים (Regular)' : 'Regular Class Only'}
            </button>
            <button
              type="button"
              onClick={() => setCategoryFilter('ONE_TIME')}
              className={`px-3 py-1.5 rounded-xl text-xs font-bold transition-all whitespace-nowrap cursor-pointer ${
                categoryFilter === 'ONE_TIME'
                  ? 'bg-white dark:bg-slate-900 text-amber-600 dark:text-amber-400 shadow-xs'
                  : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
              }`}
            >
              {isAr ? 'الحصص الفردية فقط (One-Time)' : isHe ? 'שיעורים בודדים (One-Time)' : 'One-Time Lessons'}
            </button>
          </div>

          {/* Right: Hide inactive rows toggle / Navigation for detailed view */}
          <div className="flex items-center gap-3">
            {viewMode === 'matrix' ? (
              <label className="flex items-center gap-2 cursor-pointer text-xs font-bold text-slate-700 dark:text-slate-300 select-none">
                <input
                  type="checkbox"
                  checked={hideInactiveRows}
                  onChange={(e) => setHideInactiveRows(e.target.checked)}
                  className="w-4 h-4 rounded text-brand-teal-700 focus:ring-brand-teal-600 border-slate-300 dark:border-slate-700"
                />
                <span>{isAr ? 'إخفاء الأوقات غير المتاحة (موجز)' : isHe ? 'הסתר שעות ללא זמינות (קומפקטי)' : 'Hide empty time rows'}</span>
              </label>
            ) : (
              /* Week Navigation Controls for Detailed View */
              <div className="flex items-center gap-2">
                <span className="font-extrabold text-xs text-slate-800 dark:text-slate-200">
                  {weekMonthYearLabel}
                </span>
                <div className="flex items-center gap-1 bg-slate-100 dark:bg-slate-800 p-1 rounded-xl border border-slate-200 dark:border-slate-700">
                  <button
                    type="button"
                    onClick={() => setCurrentWeekOffset((prev) => prev - 1)}
                    className="p-1 rounded-lg text-slate-600 dark:text-slate-300 hover:bg-white dark:hover:bg-slate-700 transition-colors"
                    title={isAr ? 'الأسبوع السابق' : isHe ? 'שבוע קודם' : 'Previous Week'}
                  >
                    <ChevronLeft className="w-4 h-4" />
                  </button>
                  <button
                    type="button"
                    onClick={() => setCurrentWeekOffset(0)}
                    className="px-2 py-0.5 rounded-lg text-[11px] font-bold text-slate-700 dark:text-slate-200 hover:bg-white dark:hover:bg-slate-700 transition-colors"
                  >
                    {isAr ? 'هذا الأسبوع' : isHe ? 'השבוע' : 'Today'}
                  </button>
                  <button
                    type="button"
                    onClick={() => setCurrentWeekOffset((prev) => prev + 1)}
                    className="p-1 rounded-lg text-slate-600 dark:text-slate-300 hover:bg-white dark:hover:bg-slate-700 transition-colors"
                    title={isAr ? 'الأسبوع القادم' : isHe ? 'שבוע הבא' : 'Next Week'}
                  >
                    <ChevronRight className="w-4 h-4" />
                  </button>
                </div>
              </div>
            )}
          </div>
        </div>
      </div>

      {/* STUDENT CONFIGURATION CARD (Filters schedule dynamically by Student's Package Duration) */}
      {!isTeacherSelfView && (
        <div className="bg-white dark:bg-slate-900 rounded-3xl p-5 sm:p-6 border border-slate-200/80 dark:border-slate-800 shadow-xs space-y-4">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-2">
            <div>
              <h3 className="text-sm sm:text-base font-black text-slate-900 dark:text-white flex items-center gap-2">
                <User className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400" />
                <span>
                  {isAr ? 'اختيار الطالب وتصفية الجدول حسب الباقة' : isHe ? 'בחירת תלמיד וסינון הלוח לפי החבילה' : 'Student Configuration (Package-Based Schedule)'}
                </span>
              </h3>
              <p className="text-[11px] text-slate-500 dark:text-slate-400 mt-0.5">
                {isAr
                  ? 'اختر الطالب لإعادة عرض فترات المعلم تلقائياً وفقاً لمدة باقة الطالب (25 / 40 / 55 دقيقة) ورصيده المتبقي.'
                  : isHe
                  ? 'בחר תלמיד כדי לסנן את זמינות המורה אוטומטית לפי אורך השיעור בחבילה (25 / 40 / 55 דק׳) והיתרה.'
                  : 'Select a student to automatically recalculate the teacher’s schedule for their package duration (25m / 40m / 55m) and remaining credits.'}
              </p>
            </div>
            {selectedConfigStudent && (
              <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-brand-teal-50 dark:bg-brand-teal-950/70 border border-brand-teal-200 dark:border-brand-teal-800 text-brand-teal-800 dark:text-brand-teal-300 text-[11px] font-black self-start sm:self-auto">
                <Clock className="w-3.5 h-3.5" />
                <span>
                  {isAr
                    ? `عرض الفترات المناسبة لـ ${activeDurationMinutes} دقيقة`
                    : isHe
                    ? `מציג זמינות ל-${activeDurationMinutes} דק׳`
                    : `Filtered for ${activeDurationMinutes}-min package`}
                </span>
              </span>
            )}
          </div>

          <div className="grid grid-cols-1 lg:grid-cols-12 gap-4 items-start">
            {/* Searchable Student Selector */}
            <div className="lg:col-span-5 relative" ref={configStudentRef}>
              {selectedConfigStudent ? (
                <div className="flex items-center justify-between gap-2.5 px-3.5 py-2.5 rounded-2xl border-2 border-brand-teal-600 dark:border-brand-teal-500 bg-brand-teal-50/30 dark:bg-brand-teal-950/30 shadow-2xs">
                  <div className="flex items-center gap-2.5 min-w-0">
                    <div className="w-8 h-8 rounded-xl bg-[#062934] text-brand-olive-300 text-xs font-black flex items-center justify-center shrink-0 uppercase">
                      {`${selectedConfigStudent.user?.firstName?.[0] || ''}${selectedConfigStudent.user?.lastName?.[0] || ''}` || 'S'}
                    </div>
                    <div className="min-w-0">
                      <p className="text-xs font-black text-slate-900 dark:text-white truncate">
                        {`${selectedConfigStudent.user?.firstName || ''} ${selectedConfigStudent.user?.lastName || ''}`.trim() || 'Student'}
                      </p>
                      <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                        {selectedConfigStudent.user?.email || '—'}
                      </p>
                    </div>
                  </div>
                  <button
                    type="button"
                    onClick={() => {
                      setConfigStudentId('');
                      setConfigStudentSearch('');
                      setActivePopover(null);
                    }}
                    title={isAr ? 'مسح اختيار الطالب' : isHe ? 'נקה בחירת תלמיד' : 'Clear selected student'}
                    className="p-1.5 rounded-xl text-slate-400 hover:text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 transition-colors cursor-pointer shrink-0"
                  >
                    <X className="w-4 h-4" />
                  </button>
                </div>
              ) : (
                <div className="relative">
                  <Search className="w-4 h-4 text-slate-400 absolute top-1/2 -translate-y-1/2 start-3.5 pointer-events-none" />
                  <input
                    type="text"
                    value={configStudentSearch}
                    onFocus={() => setIsConfigStudentOpen(true)}
                    onChange={(e) => {
                      setConfigStudentSearch(e.target.value);
                      setIsConfigStudentOpen(true);
                      setHighlightedConfigIdx(0);
                    }}
                    onKeyDown={(e) => {
                      if (!isConfigStudentOpen && (e.key === 'ArrowDown' || e.key === 'Enter')) {
                        setIsConfigStudentOpen(true);
                        return;
                      }
                      if (e.key === 'ArrowDown') {
                        e.preventDefault();
                        setHighlightedConfigIdx((prev) =>
                          Math.min(prev + 1, Math.max(0, filteredConfigStudents.length - 1))
                        );
                      } else if (e.key === 'ArrowUp') {
                        e.preventDefault();
                        setHighlightedConfigIdx((prev) => Math.max(prev - 1, 0));
                      } else if (e.key === 'Enter' && filteredConfigStudents[highlightedConfigIdx]) {
                        e.preventDefault();
                        setConfigStudentId(filteredConfigStudents[highlightedConfigIdx].id);
                        setConfigStudentSearch('');
                        setIsConfigStudentOpen(false);
                        setActivePopover(null);
                      } else if (e.key === 'Escape') {
                        setIsConfigStudentOpen(false);
                      }
                    }}
                    placeholder={
                      isAr
                        ? 'ابحث واختر الطالب لعرض الجدول حسب باقته...'
                        : isHe
                        ? 'חפש ובחר תלמיד לסינון הלוח לפי החבילה...'
                        : 'Select student by name or email to match their package...'
                    }
                    className="w-full ps-10 pe-9 py-2.5 rounded-2xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-850 text-xs font-semibold text-slate-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30 focus:border-brand-teal-500 transition-all"
                  />
                  <ChevronDown
                    className={`w-4 h-4 text-slate-400 absolute top-1/2 -translate-y-1/2 end-3 pointer-events-none transition-transform ${
                      isConfigStudentOpen ? 'rotate-180' : ''
                    }`}
                  />

                  {isConfigStudentOpen && (
                    <div className="absolute z-40 mt-1.5 w-full max-h-64 overflow-y-auto rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700 shadow-2xl py-1.5 divide-y divide-slate-100/80 dark:divide-slate-800/80">
                      {isLoadingStudentsForBooking ? (
                        <div className="px-3 py-4 text-center text-xs text-slate-400">
                          {isAr ? 'جارٍ تحميل الطلاب...' : isHe ? 'טוען תלמידים...' : 'Loading students...'}
                        </div>
                      ) : filteredConfigStudents.length === 0 ? (
                        <div className="px-3 py-4 text-center text-xs text-slate-400">
                          {isAr ? 'لا يوجد طلاب مطابقون' : isHe ? 'לא נמצאו תלמידים' : 'No matching students'}
                        </div>
                      ) : (
                        filteredConfigStudents.map((s: any, idx: number) => {
                          const fullName = `${s.user?.firstName || ''} ${s.user?.lastName || ''}`.trim() || 'Student';
                          const initials = `${s.user?.firstName?.[0] || ''}${s.user?.lastName?.[0] || ''}` || 'S';
                          const pkgInfo = extractStudentPackageInfo(s);
                          const isHighlighted = idx === highlightedConfigIdx;
                          return (
                            <button
                              key={s.id}
                              type="button"
                              onMouseEnter={() => setHighlightedConfigIdx(idx)}
                              onClick={() => {
                                setConfigStudentId(s.id);
                                setConfigStudentSearch('');
                                setIsConfigStudentOpen(false);
                                setActivePopover(null);
                              }}
                              className={`w-full px-3 py-2.5 text-start flex items-center justify-between gap-2.5 transition-colors cursor-pointer ${
                                isHighlighted
                                  ? 'bg-brand-teal-50 dark:bg-brand-teal-950/60'
                                  : 'hover:bg-slate-50 dark:hover:bg-slate-800/60'
                              }`}
                            >
                              <div className="flex items-center gap-2.5 min-w-0">
                                <div className="w-7 h-7 rounded-lg bg-slate-100 dark:bg-slate-800 text-brand-teal-800 dark:text-brand-teal-300 text-[11px] font-black flex items-center justify-center shrink-0 uppercase">
                                  {initials}
                                </div>
                                <div className="min-w-0">
                                  <p className="text-xs font-bold text-slate-900 dark:text-white truncate">{fullName}</p>
                                  {s.user?.email && (
                                    <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">{s.user.email}</p>
                                  )}
                                </div>
                              </div>
                              <div className="flex items-center gap-1.5 shrink-0">
                                <span className="px-2 py-0.5 rounded-full bg-brand-teal-50 dark:bg-brand-teal-950/70 border border-brand-teal-200 dark:border-brand-teal-800 text-brand-teal-800 dark:text-brand-teal-300 text-[10px] font-black">
                                  {pkgInfo.durationMinutes}m
                                </span>
                                <span
                                  className={`px-2 py-0.5 rounded-full text-[10px] font-extrabold border ${
                                    pkgInfo.remainingLessons > 0
                                      ? 'bg-emerald-50 dark:bg-emerald-950/60 border-emerald-200 dark:border-emerald-800 text-emerald-700 dark:text-emerald-300'
                                      : 'bg-slate-100 dark:bg-slate-800 border-slate-200 dark:border-slate-700 text-slate-500'
                                  }`}
                                >
                                  {pkgInfo.remainingLessons} {isAr ? 'حصة' : isHe ? 'שיעורים' : 'left'}
                                </span>
                              </div>
                            </button>
                          );
                        })
                      )}
                    </div>
                  )}
                </div>
              )}
            </div>

            {/* Selected Student Package Eligibility Strip */}
            <div className="lg:col-span-7">
              {selectedConfigStudent && selectedConfigPkgInfo ? (
                <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5">
                  <div className="p-2.5 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800">
                    <p className="text-[10px] font-bold uppercase tracking-wider text-slate-400">
                      {isAr ? 'الباقة' : isHe ? 'חבילה' : 'Package'}
                    </p>
                    <p className="text-xs font-black text-slate-900 dark:text-white truncate mt-0.5">
                      {selectedConfigPkgInfo.packageName || (isAr ? 'بدون باقة نشطة' : isHe ? 'ללא חבילה פעילה' : 'No Active Pkg')}
                    </p>
                  </div>
                  <div className="p-2.5 rounded-2xl bg-brand-teal-50/70 dark:bg-brand-teal-950/40 border border-brand-teal-200/80 dark:border-brand-teal-800">
                    <p className="text-[10px] font-bold uppercase tracking-wider text-brand-teal-700 dark:text-brand-teal-300">
                      {isAr ? 'مدة الحصة' : isHe ? 'אורך שיעור' : 'Duration'}
                    </p>
                    <p className="text-sm font-black text-brand-teal-900 dark:text-brand-teal-200 mt-0.5">
                      {selectedConfigPkgInfo.durationMinutes} {isAr ? 'دقيقة' : isHe ? 'דק׳' : 'min'}
                    </p>
                  </div>
                  <div className="p-2.5 rounded-2xl bg-emerald-50/70 dark:bg-emerald-950/30 border border-emerald-200/80 dark:border-emerald-800/70">
                    <p className="text-[10px] font-bold uppercase tracking-wider text-emerald-700 dark:text-emerald-300">
                      {isAr ? 'الرصيد المتبقي' : isHe ? 'יתרה' : 'Remaining'}
                    </p>
                    <p className="text-sm font-black text-emerald-800 dark:text-emerald-200 mt-0.5">
                      {selectedConfigPkgInfo.remainingLessons}
                      {selectedConfigPkgInfo.totalLessons > 0 ? ` / ${selectedConfigPkgInfo.totalLessons}` : ''}
                    </p>
                  </div>
                  <div className="p-2.5 rounded-2xl bg-indigo-50/70 dark:bg-indigo-950/30 border border-indigo-200/80 dark:border-indigo-800/70">
                    <p className="text-[10px] font-bold uppercase tracking-wider text-indigo-700 dark:text-indigo-300">
                      {isAr ? 'أسبوعي منتظم' : isHe ? 'קבועים/שבוע' : 'Max Regular'}
                    </p>
                    <p className="text-sm font-black text-indigo-800 dark:text-indigo-200 mt-0.5">
                      {selectedConfigPkgInfo.maxWeeklyRegular} {isAr ? '/ أسبوع' : isHe ? '/ שבוע' : '/ week'}
                    </p>
                  </div>
                </div>
              ) : (
                <div className="p-3 rounded-2xl bg-slate-50/80 dark:bg-slate-850 border border-dashed border-slate-200 dark:border-slate-700 text-xs text-slate-500 dark:text-slate-400 flex items-center gap-2.5">
                  <Info className="w-4 h-4 text-brand-teal-600 shrink-0" />
                  <span>
                    {isAr
                      ? 'الجدول يعرض حالياً المواعيد الافتراضية (25 دقيقة). اختر طالباً لضبط الجدول تلقائياً على مدة باقته (25 / 40 / 55 دقيقة).'
                      : isHe
                      ? 'הלוח מציג כרגע זמינות ברירת מחדל (25 דק׳). בחר תלמיד כדי להתאים אוטומטית לאורך השיעור בחבילה שלו.'
                      : 'Showing default 25-minute slots. Pick a student above to automatically filter availability to their package duration (25m / 40m / 55m).'}
                  </span>
                </div>
              )}
            </div>
          </div>
        </div>
      )}

      {/* VIEW 1: 4-WEEK AVAILABILITY MATRIX (IMAGE 1 & IMAGE 3) */}
      {viewMode === 'matrix' && (
        <div className="space-y-4">
          
          {/* Active Filter Banner (Matching Image 1 exact style) */}
          <div className="p-3.5 sm:p-4 rounded-2xl bg-emerald-50/80 dark:bg-emerald-950/40 border border-emerald-200/80 dark:border-emerald-800/60 flex items-center gap-3 text-xs text-emerald-900 dark:text-emerald-200">
            <CheckCircle2 className="w-4 h-4 text-emerald-600 shrink-0" />
            <p className="font-semibold leading-relaxed">
              <strong>{isAr ? 'تصفية المعلم نشطة:' : isHe ? 'סינון מורה פעיל:' : 'Teacher Filter Active:'}</strong>{' '}
              {isAr
                ? `عرض فترات الوقت للمعلم ${activeTeacher ? `${activeTeacher.user?.firstName} ${activeTeacher.user?.lastName}` : 'المختار'}. كل خلية تعرض دورة شهرية من 4 أسابيع. انقر على أي فترة لعرض التفاصيل الكاملة.`
                : isHe
                ? `מציג את לוח הזמנים של ${activeTeacher ? `${activeTeacher.user?.firstName} ${activeTeacher.user?.lastName}` : 'המורה הנבחר'}. כל משבצת מייצגת מחזור חודשי של 4 שבועות. לחץ על משבצת לצפייה בפירוט התאריכים המלא.`
                : `Showing time slots for ${activeTeacher ? `${activeTeacher.user?.firstName} ${activeTeacher.user?.lastName}` : 'the selected teacher'}. Each cell displays a 4-week monthly cycle. Click any slot to view date-by-date breakdown.`}
            </p>
          </div>

          {/* Slots Summary Pill Banner (Matching Image 1) */}
          <div className="p-3 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800 flex items-center justify-between text-xs font-bold text-slate-700 dark:text-slate-300">
            <div className="flex items-center gap-2">
              <Info className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400" />
              <span>
                {isAr
                  ? `عرض ${uniqueTimes.length} فترة متاحة (${uniqueTimes[0] || '08:00'} – ${uniqueTimes[uniqueTimes.length - 1] || '21:30'})`
                  : isHe
                  ? `מציג ${uniqueTimes.length} שורות זמן פעילות (${uniqueTimes[0] || '08:00'} – ${uniqueTimes[uniqueTimes.length - 1] || '21:30'})`
                  : `Showing ${uniqueTimes.length} available time rows (${uniqueTimes[0] || '08:00'} – ${uniqueTimes[uniqueTimes.length - 1] || '21:30'})`}
              </span>
            </div>
            <div className="flex items-center gap-4 text-[11px]">
              <span className="flex items-center gap-1.5">
                <span className="w-3 h-2 rounded-xs bg-emerald-500 inline-block" />
                <span>{isAr ? 'متاح (4 أسابيع)' : isHe ? 'פנוי (4 שבועות)' : 'Available'}</span>
              </span>
              <span className="flex items-center gap-1.5">
                <span className="w-3 h-2 rounded-xs bg-rose-500 inline-block" />
                <span>{isAr ? 'محجوز' : isHe ? 'תפוס / מוזמן' : 'Booked'}</span>
              </span>
            </div>
          </div>

          {/* Multi-Slot Regular Weekly Booking Bar (active when a student is selected & not in One-Time-only mode) */}
          {!isTeacherSelfView && selectedConfigStudent && categoryFilter !== 'ONE_TIME' && (
            <div className="p-4 sm:p-5 rounded-3xl bg-gradient-to-r from-indigo-50/90 via-white to-brand-teal-50/70 dark:from-indigo-950/40 dark:via-slate-900 dark:to-brand-teal-950/30 border-2 border-indigo-200/80 dark:border-indigo-800/70 shadow-sm space-y-3">
              <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                <div className="flex items-start sm:items-center gap-2.5">
                  <div className="w-9 h-9 rounded-xl bg-indigo-600 text-white flex items-center justify-center shrink-0 font-black text-xs shadow-xs">
                    {selectedRegularSlots.length}/{maxWeeklyAllowedForConfig}
                  </div>
                  <div>
                    <h4 className="text-xs sm:text-sm font-black text-slate-900 dark:text-white">
                      {isAr
                        ? `اختيار المواعيد الأسبوعية المنتظمة لـ ${selectedConfigStudent.user?.firstName || ''}`
                        : isHe
                        ? `בחירת מועדים שבועיים קבועים עבור ${selectedConfigStudent.user?.firstName || ''}`
                        : `Multi-Slot Regular Booking for ${selectedConfigStudent.user?.firstName || ''} ${selectedConfigStudent.user?.lastName || ''}`}
                    </h4>
                    <p className="text-[11px] text-slate-600 dark:text-slate-300 mt-0.5">
                      {selectedRegularSlots.length === 0
                        ? isAr
                          ? `اضغط على أي فترات متاحة (4/4) أدناه لاختيار حتى ${maxWeeklyAllowedForConfig} موعد أسبوعي في حجز واحد (${activeDurationMinutes} دقيقة).`
                          : isHe
                          ? `לחץ על משבצות פנויות (4/4) למטה כדי לבחור עד ${maxWeeklyAllowedForConfig} מועדים שבועיים בהזמנה אחת (${activeDurationMinutes} דק׳).`
                          : `Click any 4/4 Available slots below to select up to ${maxWeeklyAllowedForConfig} weekly slot${maxWeeklyAllowedForConfig > 1 ? 's' : ''} in one booking (${activeDurationMinutes}m each).`
                        : isAr
                        ? `تم اختيار ${selectedRegularSlots.length} من ${maxWeeklyAllowedForConfig} موعد أسبوعي = ${selectedRegularSlots.length * 4} حصة خلال 4 أسابيع (إشعار واحد مجمّع).`
                        : isHe
                        ? `נבחרו ${selectedRegularSlots.length} מתוך ${maxWeeklyAllowedForConfig} מועדים בשבוע = ${selectedRegularSlots.length * 4} שיעורים ב-4 שבועות.`
                        : `${selectedRegularSlots.length} of ${maxWeeklyAllowedForConfig} weekly slot${maxWeeklyAllowedForConfig > 1 ? 's' : ''} selected = ${selectedRegularSlots.length * 4} total lessons over 4 weeks (1 combined confirmation).`}
                    </p>
                  </div>
                </div>

                {selectedRegularSlots.length > 0 && (
                  <div className="flex items-center gap-2 shrink-0">
                    <button
                      type="button"
                      onClick={() => setSelectedRegularSlots([])}
                      className="px-3 py-2 rounded-xl bg-white dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-xs font-bold text-slate-600 dark:text-slate-300 hover:bg-slate-50 cursor-pointer"
                    >
                      {isAr ? 'مسح' : isHe ? 'נקה' : 'Clear'}
                    </button>
                    <button
                      type="button"
                      disabled={confirmMultiRegularBookingMutation.isPending}
                      onClick={() => confirmMultiRegularBookingMutation.mutate()}
                      className="px-4 py-2 rounded-xl bg-brand-olive-500 hover:bg-brand-olive-400 disabled:opacity-50 text-slate-950 font-black text-xs flex items-center gap-1.5 shadow-sm cursor-pointer transition-colors"
                    >
                      <Check className="w-4 h-4" />
                      <span>
                        {confirmMultiRegularBookingMutation.isPending
                          ? isAr
                            ? 'جارٍ الحجز...'
                            : isHe
                            ? 'שומר...'
                            : 'Booking...'
                          : isAr
                          ? `تأكيد حجز ${selectedRegularSlots.length} موعد (${selectedRegularSlots.length * 4} حصة)`
                          : isHe
                          ? `אשר ${selectedRegularSlots.length} מועדים (${selectedRegularSlots.length * 4} שיעורים)`
                          : `Confirm ${selectedRegularSlots.length} Weekly Slot${selectedRegularSlots.length > 1 ? 's' : ''} (${selectedRegularSlots.length * 4} Lessons)`}
                      </span>
                    </button>
                  </div>
                )}
              </div>

              {selectedRegularSlots.length > 0 && (
                <div className="flex flex-wrap items-center gap-2 pt-2 border-t border-indigo-200/60 dark:border-indigo-800/50">
                  {selectedRegularSlots.map((s) => (
                    <span
                      key={`${s.dayOfWeek}|${s.startTime}`}
                      className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-indigo-600 text-white text-[11px] font-extrabold shadow-2xs"
                    >
                      <span>
                        {s.dayLabel} • {s.startTime} ({activeDurationMinutes}m)
                      </span>
                      <button
                        type="button"
                        onClick={() => toggleRegularSlot(s.dayOfWeek, s.startTime, s.dayLabel)}
                        className="hover:bg-indigo-500 rounded-full p-0.5 cursor-pointer"
                      >
                        <X className="w-3 h-3" />
                      </button>
                    </span>
                  ))}
                </div>
              )}
            </div>
          )}

          {/* The 4-Week Matrix Table */}
          <div className="bg-white dark:bg-slate-900 rounded-3xl border border-slate-200/80 dark:border-slate-800 overflow-hidden shadow-xs">
            <div className="overflow-x-auto">
              <table className="w-full text-start text-xs border-collapse">
                <thead className="bg-slate-50 dark:bg-slate-850 text-slate-600 dark:text-slate-300 font-extrabold uppercase tracking-wider border-b border-slate-200/80 dark:border-slate-800">
                  <tr>
                    <th className="py-4 px-4 text-center w-32 sm:w-36 border-e border-slate-200/60 dark:border-slate-800 text-xs sm:text-sm font-black bg-slate-100/60 dark:bg-slate-800/60">
                      <div className="flex flex-col items-center gap-0.5">
                        <Clock className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400 mb-0.5" />
                        <span>{isAr ? 'الوقت' : isHe ? 'שעה' : 'Time'}</span>
                        <span className="text-[10px] text-slate-400 font-medium lowercase">
                          {activeDurationMinutes} {isAr ? 'دقيقة' : isHe ? 'דק׳' : 'min'}
                        </span>
                      </div>
                    </th>
                    {DAYS_HEADER.map((d) => (
                      <th key={d.dayIndex} className="py-4 px-4 text-center border-e border-slate-200/60 dark:border-slate-800 last:border-e-0 min-w-[165px] sm:min-w-[185px]">
                        <div className="flex flex-col items-center gap-0.5">
                          <span className="font-black text-sm text-slate-900 dark:text-slate-100">
                            {isAr ? d.labelAr : isHe ? d.labelHe : d.labelEn}
                          </span>
                          <span className="text-[11px] text-slate-500 dark:text-slate-400 font-medium">
                            {isAr ? d.fullAr : isHe ? d.fullHe : d.fullEn}
                          </span>
                        </div>
                      </th>
                    ))}
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                  {uniqueTimes.map((timeStr) => {
                    return (
                      <tr key={timeStr} className="hover:bg-slate-50/60 dark:hover:bg-slate-800/40 transition-colors">
                        {/* Time Column - Prominent & Large */}
                        <td className="py-4 px-3 font-mono font-black text-xs sm:text-sm text-slate-800 dark:text-slate-100 border-e border-slate-200/60 dark:border-slate-800 whitespace-nowrap bg-slate-50/50 dark:bg-slate-850/50 text-center">
                          <div className="flex flex-col items-center justify-center gap-1">
                            <span className="text-sm sm:text-base font-black text-slate-900 dark:text-white">
                              {timeStr}
                            </span>
                            <span className="text-[10px] text-slate-500 dark:text-slate-400 font-semibold">
                              – {calculateSlotEndTime(timeStr, activeDurationMinutes)}
                            </span>
                            <span className="text-[9px] font-black px-1.5 py-0.5 rounded-md bg-brand-teal-50 dark:bg-brand-teal-950/60 text-brand-teal-800 dark:text-brand-teal-300 border border-brand-teal-200/60 dark:border-brand-teal-800">
                              {activeDurationMinutes}m
                            </span>
                          </div>
                        </td>

                        {/* 7 Days Columns */}
                        {DAYS_HEADER.map((d) => {
                          const breakdown = matrixBreakdowns.get(`${d.dayIndex}|${timeStr}`) || null;

                          if (!breakdown) {
                            return (
                              <td key={d.dayIndex} className="py-3 px-3 text-center text-slate-300 dark:text-slate-600 border-e border-slate-200/60 dark:border-slate-800 last:border-e-0">
                                –
                              </td>
                            );
                          }

                          const isSelectedSlot =
                            activePopover?.time === timeStr && activePopover?.dayIndex === d.dayIndex;
                          const isMultiSelected = selectedRegularSlots.some(
                            (s) => s.dayOfWeek === d.dayIndex && s.startTime === timeStr
                          );

                          const availableCount = 4 - breakdown.unavailableCount;
                          const canMultiSelect =
                            !isTeacherSelfView &&
                            Boolean(selectedConfigStudent) &&
                            categoryFilter !== 'ONE_TIME' &&
                            availableCount === 4;
                          const dayLabelText = isAr ? d.fullAr : isHe ? d.fullHe : d.fullEn;

                          return (
                            <td
                              key={d.dayIndex}
                              className="py-3 px-3 border-e border-slate-200/60 dark:border-slate-800 last:border-e-0"
                            >
                              {/* Large, Prominent, Highly Clear Slot Button */}
                              <div
                                role="button"
                                tabIndex={0}
                                onClick={() => {
                                  if (canMultiSelect) {
                                    toggleRegularSlot(d.dayIndex, timeStr, dayLabelText);
                                  } else {
                                    setActivePopover({
                                      time: timeStr,
                                      dayIndex: d.dayIndex,
                                      dayLabel: dayLabelText,
                                      targetDates: breakdown.weekDetails,
                                    });
                                  }
                                }}
                                onKeyDown={(e) => {
                                  if (e.key === 'Enter' || e.key === ' ') {
                                    e.preventDefault();
                                    if (canMultiSelect) {
                                      toggleRegularSlot(d.dayIndex, timeStr, dayLabelText);
                                    } else {
                                      setActivePopover({
                                        time: timeStr,
                                        dayIndex: d.dayIndex,
                                        dayLabel: dayLabelText,
                                        targetDates: breakdown.weekDetails,
                                      });
                                    }
                                  }
                                }}
                                className={`w-full min-h-[82px] sm:min-h-[88px] p-2 sm:p-2.5 rounded-2xl flex flex-col justify-between border transition-colors cursor-pointer shadow-xs group ${
                                  isMultiSelected
                                    ? 'ring-2 ring-indigo-600 border-indigo-600 bg-indigo-50/90 dark:bg-indigo-950/60 shadow-md'
                                    : isSelectedSlot
                                    ? 'ring-2 ring-brand-teal-500 border-brand-teal-500 bg-brand-teal-50/70 dark:bg-brand-teal-950/70 shadow-md'
                                    : 'bg-slate-50/80 dark:bg-slate-800/70 border-slate-200 dark:border-slate-700/80 hover:border-brand-teal-500 hover:bg-white dark:hover:bg-slate-800'
                                }`}
                                title={
                                  canMultiSelect
                                    ? `${dayLabelText} ${timeStr} • Click to ${isMultiSelected ? 'remove from' : 'add to'} Regular weekly booking`
                                    : `${dayLabelText} ${timeStr} • ${availableCount}/4 available • Click for details`
                                }
                              >
                                {/* Top status header inside slot */}
                                <div className="w-full flex items-center justify-between gap-1 text-[11px] pb-1.5 border-b border-slate-200/60 dark:border-slate-700/60">
                                  {isMultiSelected ? (
                                    <span className="font-black text-[10px] px-2 py-0.5 rounded-full flex items-center gap-1 bg-indigo-600 text-white">
                                      <Check className="w-3 h-3" />
                                      <span>{isAr ? 'محدد' : isHe ? 'נבחר' : 'Selected'}</span>
                                    </span>
                                  ) : (
                                    <span
                                      className={`font-black text-[10px] px-2 py-0.5 rounded-full flex items-center gap-1 ${
                                        availableCount === 4
                                          ? 'bg-emerald-100 dark:bg-emerald-950/70 text-emerald-800 dark:text-emerald-300'
                                          : availableCount === 0
                                          ? 'bg-rose-100 dark:bg-rose-950/70 text-rose-800 dark:text-rose-300'
                                          : 'bg-amber-100 dark:bg-amber-950/70 text-amber-800 dark:text-amber-300'
                                      }`}
                                    >
                                      <span
                                        className={`w-1.5 h-1.5 rounded-full ${
                                          availableCount === 4
                                            ? 'bg-emerald-500'
                                            : availableCount === 0
                                            ? 'bg-rose-500'
                                            : 'bg-amber-500'
                                        }`}
                                      />
                                      <span>
                                        {availableCount}/4 {isAr ? 'متاح' : isHe ? 'פנוי' : 'Available'}
                                      </span>
                                    </span>
                                  )}

                                  <button
                                    type="button"
                                    onClick={(e) => {
                                      e.stopPropagation();
                                      setActivePopover({
                                        time: timeStr,
                                        dayIndex: d.dayIndex,
                                        dayLabel: dayLabelText,
                                        targetDates: breakdown.weekDetails,
                                      });
                                    }}
                                    className="text-[10px] font-bold text-slate-400 hover:text-brand-teal-700 dark:hover:text-brand-teal-400 flex items-center gap-0.5 transition-colors cursor-pointer"
                                  >
                                    <span>{isAr ? 'تفاصيل' : isHe ? 'פירוט' : 'Details'}</span>
                                    <ChevronRight className="w-3 h-3" />
                                  </button>
                                </div>

                                {/* 4 Segmented Week Pill Cards */}
                                <div className="w-full grid grid-cols-4 gap-1.5 pt-1.5">
                                  {breakdown.weekDetails.map((w, idx) => (
                                    <div
                                      key={idx}
                                      className={`h-9 sm:h-10 rounded-lg flex flex-col items-center justify-center transition-all relative overflow-hidden shadow-2xs ${
                                        w.isBooked
                                          ? 'bg-rose-500 group-hover:bg-rose-600 text-white'
                                          : 'bg-emerald-500 group-hover:bg-emerald-600 text-white'
                                      }`}
                                      title={`Week ${idx + 1} (${w.formattedDate}): ${
                                        w.isBooked
                                          ? w.lesson?.student?.user
                                            ? `Booked: ${w.lesson.student.user.firstName} ${w.lesson.student.user.lastName}`
                                            : 'Booked'
                                          : 'Available'
                                      }`}
                                    >
                                      <span className="text-[10px] font-black leading-none">
                                        {isAr ? `أ${idx + 1}` : isHe ? `ש${idx + 1}` : `W${idx + 1}`}
                                      </span>
                                      <span className="text-[8px] font-bold opacity-90 leading-tight mt-0.5 truncate px-0.5">
                                        {w.shortDate || w.dateStr.slice(5)}
                                      </span>
                                    </div>
                                  ))}
                                </div>
                              </div>
                            </td>
                          );
                        })}
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* VIEW 2: DETAILED WEEKLY CALENDAR (MATCHING IMAGE 2 EXACTLY) */}
      {viewMode === 'detailed' && (
        <div className="space-y-4">
          
          {/* Header Bar */}
          <div className="p-4 rounded-3xl bg-slate-50/80 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div className="flex items-center gap-2.5">
              <CalendarDays className="w-5 h-5 text-brand-teal-700 dark:text-brand-teal-400" />
              <div>
                <h3 className="font-extrabold text-sm text-slate-900 dark:text-white">
                  {isAr ? 'التقويم الأسبوعي المفصل حسب الأيام' : isHe ? 'לוח שבועי מפורט לפי תאריכים' : 'Weekly Calendar • Day-by-Day Timeline'}
                </h3>
                <p className="text-[11px] text-slate-500 dark:text-slate-400">
                  {isAr
                    ? `الأسبوع المعروض: ${weekMonthYearLabel} • توقيت القدس`
                    : isHe
                    ? `מוצג שבוע: ${weekMonthYearLabel} • שעון ישראל`
                    : `Active Week: ${weekMonthYearLabel} • ${ISRAEL_TZ_LABEL}`}
                </p>
              </div>
            </div>

            {/* Legend */}
            <div className="flex items-center gap-3 text-xs font-bold">
              <span className="flex items-center gap-1.5">
                <span className="px-2 py-0.5 rounded-md bg-emerald-50 dark:bg-emerald-950/60 border border-emerald-200 dark:border-emerald-800 text-emerald-700 dark:text-emerald-300 text-[10px]">
                  {isAr ? 'متاح' : isHe ? 'פתוח (Open)' : 'Open'}
                </span>
              </span>
              <span className="flex items-center gap-1.5">
                <span className="px-2 py-0.5 rounded-md bg-rose-50 dark:bg-rose-950/60 border border-rose-200 dark:border-rose-800 text-rose-600 dark:text-rose-400 text-[10px]">
                  {isAr ? 'مغلق' : isHe ? 'סגור (Closed)' : 'Closed'}
                </span>
              </span>
              <span className="flex items-center gap-1.5">
                <span className="px-2 py-0.5 rounded-md bg-indigo-50 dark:bg-indigo-950/60 border border-indigo-200 dark:border-indigo-800 text-indigo-700 dark:text-indigo-300 text-[10px]">
                  {isAr ? 'اسم الطالب (محجوز)' : isHe ? 'שם תלמיד (מוזמן)' : 'Student Name (Booked)'}
                </span>
              </span>
            </div>
          </div>

          {/* Detailed Weekly Calendar Grid (Matching Image 2) */}
          <div className="bg-white dark:bg-slate-900 rounded-3xl border border-slate-200/80 dark:border-slate-800 overflow-hidden shadow-xs">
            <div className="overflow-x-auto">
              <table className="w-full text-start text-xs border-collapse">
                <thead className="bg-slate-50 dark:bg-slate-850 text-slate-600 dark:text-slate-300 font-extrabold border-b border-slate-200/80 dark:border-slate-800">
                  <tr>
                    {/* Time Column Header */}
                    <th className="py-3.5 px-4 text-start w-28 border-e border-slate-200/60 dark:border-slate-800">
                      {isAr ? 'الوقت' : isHe ? 'שעה' : 'Time'}
                    </th>

                    {/* 7 Days of the Week with Date Numbers (Image 2 style) */}
                    {detailedWeekDates.map((d) => (
                      <th
                        key={d.dateStr}
                        className={`py-3 px-3 text-center border-e border-slate-200/60 dark:border-slate-800 last:border-e-0 min-w-[125px] ${
                          d.isToday ? 'bg-brand-teal-50/50 dark:bg-brand-teal-950/30' : ''
                        }`}
                      >
                        <div className="text-xs font-bold text-slate-500 dark:text-slate-400">
                          {d.dayLabel}
                        </div>
                        <div className={`text-sm font-black mt-0.5 ${d.isToday ? 'text-brand-teal-800 dark:text-brand-teal-300' : 'text-slate-900 dark:text-white'}`}>
                          {d.dayNumber}
                        </div>
                      </th>
                    ))}
                  </tr>
                </thead>

                <tbody className="divide-y divide-slate-100 dark:divide-slate-800">
                  {uniqueTimes.map((timeStr) => {
                    return (
                      <tr key={timeStr} className="hover:bg-slate-50/40 dark:hover:bg-slate-800/20 transition-colors">
                        {/* Time Column */}
                        <td className="py-3 px-4 font-mono font-bold text-slate-800 dark:text-slate-200 border-e border-slate-200/60 dark:border-slate-800 whitespace-nowrap bg-slate-50/30 dark:bg-slate-850/30">
                          {timeStr}
                        </td>

                        {/* 7 Day Slot Cells (O(1) indexed lookup) */}
                        {detailedWeekDates.map((d) => {
                          const slotStartMins = timeToMinutes(timeStr);
                          const slotEndMins = slotStartMins + activeDurationMinutes;
                          const dayLessons = lessonsByDate.get(d.dateStr);
                          let matchingLesson: any = undefined;
                          if (dayLessons) {
                            for (let k = 0; k < dayLessons.length; k++) {
                              const dl = dayLessons[k];
                              if (slotStartMins < dl.endMins && slotEndMins > dl.startMins) {
                                matchingLesson = dl.lesson;
                                break;
                              }
                            }
                          }

                          const checkConfigured = (t: string) =>
                            slotIndex.recurringSet.has(`${d.dayIndex}|${t}`) ||
                            slotIndex.dateSlotMap.has(`${d.dateStr}|${t}`);
                          const hasSlot =
                            checkConfigured(timeStr) &&
                            (activeDurationMinutes <= 30 || checkConfigured(addMinutesToTime(timeStr, 30)));

                          return (
                            <td
                              key={d.dateStr}
                              className={`py-2 px-2.5 border-e border-slate-200/60 dark:border-slate-800 last:border-e-0 text-center ${
                                d.isToday ? 'bg-brand-teal-50/20 dark:bg-brand-teal-950/10' : ''
                              }`}
                            >
                              {matchingLesson ? (
                                /* Booked Slot with Student Name Pill (Image 2) */
                                <button
                                  type="button"
                                  onClick={() => setSelectedLessonModal(matchingLesson)}
                                  className="w-full py-1.5 px-2 rounded-xl text-xs font-bold text-slate-900 dark:text-white bg-indigo-50/90 dark:bg-indigo-950/70 border border-indigo-200 dark:border-indigo-800 hover:border-indigo-400 dark:hover:border-indigo-600 transition-all shadow-2xs truncate flex items-center justify-center gap-1.5 cursor-pointer"
                                  title={`${matchingLesson.student?.user?.firstName} ${matchingLesson.student?.user?.lastName} (${matchingLesson.lessonType})`}
                                >
                                  <span className={`w-2 h-2 rounded-full shrink-0 ${matchingLesson.lessonType === 'REGULAR' ? 'bg-indigo-600' : 'bg-amber-500'}`} />
                                  <span className="truncate">
                                    {matchingLesson.student?.user
                                      ? `${matchingLesson.student.user.firstName} ${matchingLesson.student.user.lastName}`
                                      : 'Booked Student'}
                                  </span>
                                </button>
                              ) : hasSlot ? (
                                /* Open Slot Pill (Image 2) */
                                <div className="w-full py-1.5 px-2 rounded-xl text-[11px] font-bold text-emerald-700 dark:text-emerald-300 bg-white dark:bg-slate-900 border border-emerald-200 dark:border-emerald-800/80 shadow-2xs select-none">
                                  {isAr ? 'متاح' : isHe ? 'פתוח (Open)' : 'Open'}
                                </div>
                              ) : (
                                /* Closed Slot Pill (Image 2) */
                                <div className="w-full py-1.5 px-2 rounded-xl text-[11px] font-medium text-rose-500/80 dark:text-rose-400/80 bg-rose-50/40 dark:bg-rose-950/20 border border-rose-100 dark:border-rose-900/40 select-none">
                                  {isAr ? 'مغلق' : isHe ? 'סגור' : 'Closed'}
                                </div>
                              )}
                            </td>
                          );
                        })}
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>
        </div>
      )}

      {/* LESSON DETAILS INSPECTION MODAL */}
      {selectedLessonModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/60">
          <div className="bg-white dark:bg-slate-900 rounded-3xl max-w-md w-full p-6 shadow-2xl border border-slate-200 dark:border-slate-800 space-y-4 animate-in fade-in zoom-in-95 duration-150">
            <div className="flex items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800">
              <div className="flex items-center gap-2">
                <Video className="w-5 h-5 text-brand-teal-800 dark:text-brand-teal-400" />
                <h3 className="font-extrabold text-sm text-slate-900 dark:text-white">
                  {isAr ? 'تفاصيل الحصة المحجوزة' : isHe ? 'פרטי שיעור שהוזמן' : 'Booked Lesson Details'}
                </h3>
              </div>
              <button
                type="button"
                onClick={() => setSelectedLessonModal(null)}
                className="text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 p-1"
              >
                <X className="w-5 h-5" />
              </button>
            </div>

            <div className="space-y-3 text-xs">
              <div className="p-3.5 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800 space-y-1.5">
                <div className="flex justify-between items-center">
                  <span className="text-slate-500 dark:text-slate-400">{isAr ? 'اسم الطالب:' : isHe ? 'שם התלמיד:' : 'Student:'}</span>
                  <span className="font-black text-slate-900 dark:text-white">
                    {selectedLessonModal.student?.user
                      ? `${selectedLessonModal.student.user.firstName} ${selectedLessonModal.student.user.lastName}`
                      : (isAr ? 'طالب' : 'Student')}
                  </span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-slate-500 dark:text-slate-400">{isAr ? 'البريد الإلكتروني:' : isHe ? 'דוא״ל:' : 'Email:'}</span>
                  <span className="font-semibold text-slate-700 dark:text-slate-300">
                    {selectedLessonModal.student?.user?.email || '—'}
                  </span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-slate-500 dark:text-slate-400">{isAr ? 'نوع الحجز:' : isHe ? 'סוג הזמנה:' : 'Booking Type:'}</span>
                  <span className={`font-black px-2 py-0.5 rounded-full text-[10px] ${
                    selectedLessonModal.lessonType === 'REGULAR'
                      ? 'bg-indigo-100 text-indigo-800 dark:bg-indigo-950 dark:text-indigo-300'
                      : 'bg-amber-100 text-amber-800 dark:bg-amber-950 dark:text-amber-300'
                  }`}>
                    {selectedLessonModal.lessonType === 'REGULAR'
                      ? (isAr ? 'حجز أسبوعي منتظم (Regular)' : isHe ? 'חוג שבועי קבוע (Regular)' : 'Fixed Weekly Regular')
                      : (isAr ? 'حصة فردية (One-Time)' : isHe ? 'שיעור בודד (One-Time)' : 'One-Time Lesson')}
                  </span>
                </div>
              </div>

              <div className="p-3.5 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800 space-y-1.5">
                <div className="flex justify-between items-center">
                  <span className="text-slate-500 dark:text-slate-400">{isAr ? 'تاريخ الحصة:' : isHe ? 'תאריך שיעור:' : 'Scheduled Date:'}</span>
                  <span className="font-bold text-slate-900 dark:text-white">
                    {new Date(selectedLessonModal.scheduledAt).toLocaleDateString(isAr ? 'ar-EG' : isHe ? 'he-IL' : 'en-US', {
                      weekday: 'long',
                      year: 'numeric',
                      month: 'short',
                      day: 'numeric',
                    })}
                  </span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-slate-500 dark:text-slate-400">{isAr ? 'مدة الحصة:' : isHe ? 'משך השיעור:' : 'Duration:'}</span>
                  <span className="font-bold text-slate-900 dark:text-white">
                    {selectedLessonModal.durationMinutes || 25} {isAr ? 'دقيقة' : isHe ? 'דקות' : 'Minutes'}
                  </span>
                </div>
                <div className="flex justify-between items-center">
                  <span className="text-slate-500 dark:text-slate-400">{isAr ? 'الحالة:' : isHe ? 'סטטוס:' : 'Status:'}</span>
                  <span className="font-black text-emerald-600 dark:text-emerald-400">
                    {selectedLessonModal.status}
                  </span>
                </div>
              </div>

              {selectedLessonModal.zoomLink && (
                <div className="pt-1">
                  <a
                    href={selectedLessonModal.zoomLink}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="w-full py-2.5 rounded-xl bg-brand-olive-500 hover:bg-brand-olive-600 text-slate-950 font-extrabold text-xs flex items-center justify-center gap-2 shadow-xs transition-colors"
                  >
                    <Video className="w-4 h-4" />
                    <span>{isAr ? 'الدخول إلى قاعة Zoom' : isHe ? 'הצטרף לשיעור ב-Zoom' : 'Launch Zoom Classroom'}</span>
                  </a>
                </div>
              )}
            </div>

            <div className="pt-2 border-t border-slate-100 dark:border-slate-800 flex justify-end">
              <button
                type="button"
                onClick={() => setSelectedLessonModal(null)}
                className="px-4 py-2 rounded-xl bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 dark:hover:bg-slate-700 text-xs font-bold text-slate-700 dark:text-slate-200 transition-colors"
              >
                {isAr ? 'إغلاق' : isHe ? 'סגור' : 'Close'}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* LARGE & CLEAR 4-WEEK SLOT DETAILS MODAL */}
      {activePopover && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center p-4 sm:p-6 bg-slate-950/60"
          onClick={() => setActivePopover(null)}
        >
          <div
            className="bg-white dark:bg-slate-900 rounded-3xl max-w-4xl lg:max-w-5xl w-full p-6 sm:p-8 shadow-2xl border border-slate-200 dark:border-slate-800 space-y-6 max-h-[92vh] overflow-y-auto animate-in zoom-in-95 duration-150"
            onClick={(e) => e.stopPropagation()}
          >
            {/* Modal Header */}
            <div className="flex items-start justify-between pb-4 border-b border-slate-100 dark:border-slate-800 gap-3">
              <div className="flex items-center gap-3.5">
                <div className="w-14 h-14 rounded-2xl bg-gradient-to-br from-brand-teal-700 to-indigo-700 text-white flex items-center justify-center shrink-0 shadow-md ring-4 ring-brand-teal-500/20">
                  <CalendarRange className="w-7 h-7 text-brand-olive-300" />
                </div>
                <div>
                  <div className="flex flex-wrap items-center gap-2.5">
                    <h3 className="text-xl sm:text-2xl font-black text-slate-900 dark:text-white">
                      {activePopover.dayLabel} • {activePopover.time}
                    </h3>
                    <span className="font-mono text-xs px-3 py-1 rounded-full bg-brand-teal-50 dark:bg-brand-teal-950/70 text-brand-teal-800 dark:text-brand-teal-300 font-extrabold border border-brand-teal-200 dark:border-brand-teal-800">
                      {activePopover.time} – {calculateSlotEndTime(activePopover.time, bookingDuration)} ({bookingDuration}m)
                    </span>
                  </div>
                  <p className="text-xs sm:text-sm text-slate-500 dark:text-slate-400 mt-1.5 flex flex-wrap items-center gap-2">
                    <span className="font-bold text-slate-850 dark:text-slate-100 flex items-center gap-1.5">
                      <User className="w-3.5 h-3.5 text-brand-teal-600" />
                      {activeTeacher ? `${activeTeacher.user?.firstName} ${activeTeacher.user?.lastName}` : 'Teacher'}
                    </span>
                    <span>•</span>
                    <span>{isHe ? 'מחזור חודשי מפורט של 4 שבועות' : isAr ? 'تفاصيل الدورة الشهرية (4 أسابيع متتالية)' : 'Detailed 4-Week Monthly Cycle Breakdown'}</span>
                    <span>•</span>
                    <span className="text-[11px] text-slate-400">{ISRAEL_TZ_LABEL}</span>
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setActivePopover(null)}
                className="text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 p-2 rounded-2xl hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors"
                title={isHe ? 'סגור' : isAr ? 'إغلاق' : 'Close'}
              >
                <X className="w-6 h-6" />
              </button>
            </div>

            {/* Overall 4-Week Status Summary Banner */}
            <div className="p-4 sm:p-5 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
              <div>
                <div className="flex items-center gap-2.5">
                  <span className={`w-3.5 h-3.5 rounded-full ${
                    activePopover.targetDates.filter(w => !w.isBooked).length === 4
                      ? 'bg-emerald-500 ring-4 ring-emerald-400/20'
                      : activePopover.targetDates.filter(w => !w.isBooked).length > 0
                      ? 'bg-amber-500 ring-4 ring-amber-400/20'
                      : 'bg-rose-500 ring-4 ring-rose-400/20'
                  }`} />
                  <p className="text-base font-black text-slate-900 dark:text-white">
                    {activePopover.targetDates.filter(w => !w.isBooked).length}/4 {isHe ? 'שבועות פנויים לחלוטין' : isAr ? 'أسابيع متاحة للحجز' : 'Weeks Available for Booking'}
                  </p>
                </div>
                <p className="text-xs text-slate-600 dark:text-slate-300 mt-1 leading-relaxed">
                  {activePopover.targetDates.some(w => w.isBooked)
                    ? (isHe ? 'חלק מהתאריכים כבר הוזמנו על ידי תלמידים (שיעורים קבועים או בودדים). תאריכים פנויים זמינים לשיעורים בודדים.' : isAr ? 'بعض المواعيد محجوزة مسبقاً من قِبل الطلاب (حصص أسبوعية منتظمة أو فردية). الأسابيع الشاغرة متاحة للحجز الفردي.' : 'Some upcoming dates are already reserved by students. Remaining open weeks are available for one-time lesson bookings.')
                    : (isHe ? 'המשבצת פנויה לחלוטין בכל 4 השבועות הבאים – אידיאלית לחוג שבועי קבוע (Regular) או שיעורים בודדים!' : isAr ? 'الفترة شاغرة بالكامل في الأسابيع الـ4 القادمة – مثالية للحجز الأسبوعي المنتظم (Regular) أو الدروس الفردية!' : 'The time slot is fully open across all 4 weeks – optimal for recurring weekly regular bookings or individual classes!')}
                </p>
              </div>

              {/* Visual 4-Step Availability Strip */}
              <div className="flex items-center gap-2 bg-white dark:bg-slate-900 p-2 rounded-2xl border border-slate-200 dark:border-slate-750 shrink-0">
                {activePopover.targetDates.map((w, idx) => (
                  <div
                    key={idx}
                    className="flex flex-col items-center gap-1"
                  >
                    <div
                      className={`w-9 h-7 rounded-lg flex items-center justify-center font-black text-[10px] text-white shadow-xs ${
                        w.isBooked ? 'bg-rose-500' : 'bg-emerald-500'
                      }`}
                    >
                      {isAr ? `أ${idx + 1}` : isHe ? `ש${idx + 1}` : `W${idx + 1}`}
                    </div>
                    <span className="text-[9px] font-bold text-slate-500 dark:text-slate-400">
                      {w.isBooked ? (isAr ? 'محجوز' : isHe ? 'תפוס' : 'Booked') : (isAr ? 'متاح' : isHe ? 'פנוי' : 'Open')}
                    </span>
                  </div>
                ))}
              </div>
            </div>

            {/* 4 Spacious Date Cards in 4-column layout */}
            <div className="space-y-3">
              <div className="flex items-center justify-between">
                <h4 className="text-xs font-black text-slate-600 dark:text-slate-300 uppercase tracking-wider flex items-center gap-2">
                  <CalendarDays className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400" />
                  <span>{isHe ? 'פירוט מדויק לפי שבועות ותאריכים' : isAr ? 'تفاصيل المواعيد لكل أسبوع بدقة' : 'Detailed Week-by-Week Breakdown'}</span>
                </h4>
                <span className="text-[11px] text-slate-400 font-semibold">
                  {isAr ? 'اضغط على أي حصة محجوزة لعرض بياناتها' : isHe ? 'לחץ על שיעור לצפייה בפרטים מלאים' : 'Click booked lesson to inspect full info'}
                </span>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                {activePopover.targetDates.map((w, idx) => (
                  <div
                    key={idx}
                    className={`p-4 rounded-3xl border transition-all flex flex-col justify-between ${
                      w.isBooked
                        ? 'bg-rose-50/70 dark:bg-rose-950/30 border-rose-200/90 dark:border-rose-900/60 shadow-xs'
                        : 'bg-emerald-50/70 dark:bg-emerald-950/30 border-emerald-200/90 dark:border-emerald-900/60 shadow-xs'
                    }`}
                  >
                    <div>
                      {/* Week Index & Status Chip */}
                      <div className="flex items-center justify-between pb-2.5 border-b border-slate-200/60 dark:border-slate-800/60">
                        <span className="text-xs font-black uppercase tracking-wider text-slate-700 dark:text-slate-300">
                          {isHe ? `שבוע ${idx + 1}` : isAr ? `الأسبوع ${idx + 1}` : `Week ${idx + 1}`}
                        </span>
                        <span
                          className={`text-[10px] font-black px-2.5 py-0.5 rounded-full ${
                            w.isBooked
                              ? 'bg-rose-600 text-white shadow-2xs'
                              : 'bg-emerald-600 text-white shadow-2xs'
                          }`}
                        >
                          {w.isBooked ? (isHe ? 'תפוס / מוזמן' : isAr ? 'محجوز' : 'Booked') : (isHe ? 'פנוי' : isAr ? 'متاح' : 'Available')}
                        </span>
                      </div>

                      {/* Date and Time */}
                      <div className="mt-3 space-y-1">
                        <div className="flex items-center gap-1.5 text-xs font-black text-slate-900 dark:text-white">
                          <CalendarDays className="w-3.5 h-3.5 text-brand-teal-700 dark:text-brand-teal-400 shrink-0" />
                          <span>{w.formattedDate}</span>
                        </div>
                        <p className="text-[11px] font-mono font-bold text-slate-600 dark:text-slate-400 ps-5">
                          {activePopover.time} – {calculateSlotEndTime(activePopover.time, w.lesson?.durationMinutes || bookingDuration)}
                        </p>
                      </div>

                      {/* Booked Student Details or Availability Explanation */}
                      {w.lesson ? (
                        <div className="mt-3 pt-2.5 border-t border-rose-200/60 dark:border-rose-800/50 space-y-2">
                          <div className="flex items-center justify-between text-xs">
                            <div className="flex items-center gap-1.5 font-black text-slate-900 dark:text-white truncate">
                              <User className="w-3.5 h-3.5 text-rose-600 shrink-0" />
                              <span className="truncate">
                                {w.lesson.student?.user
                                  ? `${w.lesson.student.user.firstName} ${w.lesson.student.user.lastName}`
                                  : 'Student'}
                              </span>
                            </div>
                            <span className={`text-[10px] font-extrabold px-2 py-0.5 rounded-md ${
                              w.lesson.lessonType === 'REGULAR'
                                ? 'bg-indigo-100 text-indigo-800 dark:bg-indigo-950 dark:text-indigo-300'
                                : 'bg-amber-100 text-amber-800 dark:bg-amber-950 dark:text-amber-300'
                            }`}>
                              {w.lesson.lessonType === 'REGULAR'
                                ? (isHe ? 'חוג קבוע' : isAr ? 'حجز منتظم' : 'Regular')
                                : (isHe ? 'שיעור בודד' : isAr ? 'درس فردي' : 'One-time')}
                            </span>
                          </div>
                          {w.lesson.student?.user?.email && (
                            <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                              {w.lesson.student.user.email}
                            </p>
                          )}
                          <button
                            type="button"
                            onClick={() => setSelectedLessonModal(w.lesson)}
                            className="w-full mt-1.5 py-1.5 px-2.5 rounded-xl bg-white dark:bg-slate-800 hover:bg-slate-50 dark:hover:bg-slate-750 text-slate-900 dark:text-white border border-slate-200 dark:border-slate-700 text-[11px] font-extrabold flex items-center justify-center gap-1.5 transition-colors shadow-2xs cursor-pointer"
                          >
                            <Video className="w-3.5 h-3.5 text-brand-teal-700" />
                            <span>{isHe ? 'צפה בפרטי שיעור ו-Zoom' : isAr ? 'تفاصيل الدرس ورابط Zoom' : 'View Lesson & Zoom'}</span>
                          </button>
                        </div>
                      ) : w.isBooked ? (
                        <div className="mt-3 pt-2 text-[11px] text-rose-700 dark:text-rose-300 italic font-medium">
                          {isHe ? 'מועד סגור או תפוס' : isAr ? 'الموعد محجوز أو مغلق' : 'Closed or reserved slot'}
                        </div>
                      ) : (
                        <div className="mt-3 pt-2.5 border-t border-emerald-200/60 dark:border-emerald-800/50 text-[11px] text-emerald-700 dark:text-emerald-300 font-semibold flex items-center gap-1.5">
                          <CheckCircle2 className="w-4 h-4 text-emerald-600 shrink-0" />
                          <span>{isHe ? 'פנוי לחוג קבוע או שיעור בודד' : isAr ? 'متاح للحجز المنتظم أو الفردي' : 'Open for recurring or single booking'}</span>
                        </div>
                      )}
                    </div>
                  </div>
                ))}
              </div>
            </div>

            {/* Admin Quick Confirm Booking Panel (when at least 1 week is open) */}
            {!isTeacherSelfView && activePopover.targetDates.some((w) => !w.isBooked) && (
              <div className="p-4 sm:p-5 rounded-3xl bg-gradient-to-br from-brand-teal-50/70 via-white to-slate-50 dark:from-brand-teal-950/30 dark:via-slate-900 dark:to-slate-900 border-2 border-brand-teal-200/80 dark:border-brand-teal-800/70 shadow-sm space-y-4">
                <div className="flex flex-wrap items-center justify-between gap-3">
                  <div>
                    <h4 className="text-sm sm:text-base font-black text-slate-900 dark:text-white flex items-center gap-2">
                      <CheckCircle2 className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400" />
                      <span>
                        {isHe ? 'אישור הזמנה ישירות ממשבצת זו' : isAr ? 'تأكيد الحجز مباشرة من هذا الموعد' : 'Confirm Booking'}
                      </span>
                    </h4>
                    <p className="text-[11px] text-slate-500 dark:text-slate-400 mt-0.5">
                      {isHe
                        ? 'בחר תלמיד וסוג שיעור (קבוע ל-4 שבועות או בודד) ואשר.'
                        : isAr
                        ? 'اختر اسم الطالب ونوع الحجز (منتظم 4 أسابيع أو درس فردي) ثم اضغط تأكيد الحجز.'
                        : 'Select a student, choose Regular (4 weeks) or Single Lesson, and confirm.'}
                    </p>
                  </div>

                  {/* Booking Type Switcher */}
                  <div className="inline-flex rounded-xl p-1 bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700">
                    <button
                      type="button"
                      onClick={() => setBookingType('REGULAR')}
                      disabled={activePopover.targetDates.filter((w) => !w.isBooked).length < 4}
                      className={`px-3 py-1.5 rounded-lg text-[11px] font-extrabold transition-all cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed ${
                        bookingType === 'REGULAR'
                          ? 'bg-[#062934] text-white shadow-xs'
                          : 'text-slate-600 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white'
                      }`}
                    >
                      {isHe ? 'קבוע (4 שבועות)' : isAr ? 'منتظم (4 أسابيع)' : 'Regular (4 Wks)'}
                    </button>
                    <button
                      type="button"
                      onClick={() => setBookingType('ONE_TIME')}
                      className={`px-3 py-1.5 rounded-lg text-[11px] font-extrabold transition-all cursor-pointer ${
                        bookingType === 'ONE_TIME'
                          ? 'bg-[#062934] text-white shadow-xs'
                          : 'text-slate-600 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white'
                      }`}
                    >
                      {isHe ? 'שיעור בודד' : isAr ? 'درس فردي' : 'Single Lesson'}
                    </button>
                  </div>
                </div>

                {/* Form Grid: Student Selector + Duration + (Optional Date for Single) */}
                <div className={`grid grid-cols-1 ${bookingType === 'ONE_TIME' ? 'sm:grid-cols-3' : 'sm:grid-cols-2'} gap-3`}>
                  {/* Unified Searchable Student Combobox */}
                  <div className="space-y-1.5 sm:col-span-1 relative" ref={studentComboRef}>
                    <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300">
                      {isHe ? 'בחר תלמיד' : isAr ? 'اختر اسم الطالب' : 'Select Student'} *
                    </label>

                    {selectedBookingStudent ? (
                      <div className="flex items-center justify-between gap-2.5 px-3 py-2 rounded-xl border-2 border-brand-teal-600 dark:border-brand-teal-500 bg-white dark:bg-slate-850 shadow-2xs">
                        <div className="flex items-center gap-2.5 min-w-0">
                          <div className="w-7 h-7 rounded-lg bg-[#062934] text-brand-olive-300 text-[11px] font-black flex items-center justify-center shrink-0 uppercase">
                            {`${selectedBookingStudent.user?.firstName?.[0] || ''}${selectedBookingStudent.user?.lastName?.[0] || ''}` || 'S'}
                          </div>
                          <div className="min-w-0">
                            <p className="text-xs font-extrabold text-slate-900 dark:text-white truncate">
                              {`${selectedBookingStudent.user?.firstName || ''} ${selectedBookingStudent.user?.lastName || ''}`.trim() || 'Student'}
                            </p>
                            {selectedBookingStudent.user?.email && (
                              <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                                {selectedBookingStudent.user.email}
                              </p>
                            )}
                          </div>
                        </div>
                        <button
                          type="button"
                          onClick={() => {
                            setBookingStudentId('');
                            setBookingStudentSearch('');
                            setIsStudentDropdownOpen(true);
                          }}
                          title={isHe ? 'החלף תלמיד' : isAr ? 'تغيير الطالب' : 'Change student'}
                          className="p-1 rounded-lg text-slate-400 hover:text-rose-600 hover:bg-rose-50 dark:hover:bg-rose-950/40 transition-colors shrink-0 cursor-pointer"
                        >
                          <X className="w-3.5 h-3.5" />
                        </button>
                      </div>
                    ) : (
                      <div className="relative">
                        <Search className="w-3.5 h-3.5 text-slate-400 absolute top-1/2 -translate-y-1/2 start-3 pointer-events-none" />
                        <input
                          type="text"
                          value={bookingStudentSearch}
                          onFocus={() => setIsStudentDropdownOpen(true)}
                          onChange={(e) => {
                            setBookingStudentSearch(e.target.value);
                            setIsStudentDropdownOpen(true);
                            setHighlightedStudentIdx(0);
                          }}
                          onKeyDown={(e) => {
                            if (!isStudentDropdownOpen && (e.key === 'ArrowDown' || e.key === 'Enter')) {
                              setIsStudentDropdownOpen(true);
                              return;
                            }
                            if (e.key === 'ArrowDown') {
                              e.preventDefault();
                              setHighlightedStudentIdx((prev) =>
                                Math.min(prev + 1, Math.max(0, filteredStudentsForBooking.length - 1))
                              );
                            } else if (e.key === 'ArrowUp') {
                              e.preventDefault();
                              setHighlightedStudentIdx((prev) => Math.max(prev - 1, 0));
                            } else if (e.key === 'Enter' && filteredStudentsForBooking[highlightedStudentIdx]) {
                              e.preventDefault();
                              const picked = filteredStudentsForBooking[highlightedStudentIdx];
                              const pkg = extractStudentPackageInfo(picked);
                              setBookingStudentId(picked.id);
                              setBookingDuration(pkg.durationMinutes);
                              setBookingStudentSearch('');
                              setIsStudentDropdownOpen(false);
                            } else if (e.key === 'Escape') {
                              setIsStudentDropdownOpen(false);
                            }
                          }}
                          placeholder={isHe ? 'חפש ובחר תלמיד לפי שם או אימייל...' : isAr ? 'ابحث واختر الطالب بالاسم أو البريد...' : 'Search & select student by name or email...'}
                          className="w-full ps-9 pe-8 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-850 text-xs font-medium text-slate-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30 focus:border-brand-teal-500 transition-all"
                        />
                        <ChevronDown
                          className={`w-3.5 h-3.5 text-slate-400 absolute top-1/2 -translate-y-1/2 end-3 pointer-events-none transition-transform ${
                            isStudentDropdownOpen ? 'rotate-180' : ''
                          }`}
                        />

                        {isStudentDropdownOpen && (
                          <div className="absolute z-40 mt-1.5 w-full max-h-56 overflow-y-auto rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700 shadow-xl py-1.5 divide-y divide-slate-100/80 dark:divide-slate-800/80">
                            {isLoadingStudentsForBooking ? (
                              <div className="px-3 py-4 text-center text-xs text-slate-400">
                                {isHe ? 'טוען תלמידים...' : isAr ? 'جارٍ تحميل الطلاب...' : 'Loading students...'}
                              </div>
                            ) : filteredStudentsForBooking.length === 0 ? (
                              <div className="px-3 py-4 text-center text-xs text-slate-400">
                                {isHe ? 'לא נמצאו תלמידים תואמים' : isAr ? 'لا يوجد طلاب مطابقون للبحث' : 'No matching students found'}
                              </div>
                            ) : (
                              filteredStudentsForBooking.map((s: any, idx: number) => {
                                const fullName = `${s.user?.firstName || ''} ${s.user?.lastName || ''}`.trim() || 'Student';
                                const initials = `${s.user?.firstName?.[0] || ''}${s.user?.lastName?.[0] || ''}` || 'S';
                                const pkgInfo = extractStudentPackageInfo(s);
                                const isHighlighted = idx === highlightedStudentIdx;
                                return (
                                  <button
                                    key={s.id}
                                    type="button"
                                    onMouseEnter={() => setHighlightedStudentIdx(idx)}
                                    onClick={() => {
                                      setBookingStudentId(s.id);
                                      setBookingDuration(pkgInfo.durationMinutes);
                                      setBookingStudentSearch('');
                                      setIsStudentDropdownOpen(false);
                                    }}
                                    className={`w-full px-3 py-2 text-start flex items-center justify-between gap-2.5 transition-colors cursor-pointer ${
                                      isHighlighted
                                        ? 'bg-brand-teal-50 dark:bg-brand-teal-950/60'
                                        : 'hover:bg-slate-50 dark:hover:bg-slate-800/60'
                                    }`}
                                  >
                                    <div className="flex items-center gap-2.5 min-w-0">
                                      <div className="w-7 h-7 rounded-lg bg-slate-100 dark:bg-slate-800 text-brand-teal-800 dark:text-brand-teal-300 text-[11px] font-black flex items-center justify-center shrink-0 uppercase">
                                        {initials}
                                      </div>
                                      <div className="min-w-0">
                                        <p className="text-xs font-bold text-slate-900 dark:text-white truncate">
                                          {fullName}
                                        </p>
                                        {s.user?.email && (
                                          <p className="text-[10px] text-slate-500 dark:text-slate-400 truncate">
                                            {s.user.email}
                                          </p>
                                        )}
                                      </div>
                                    </div>
                                    <div className="flex items-center gap-1 shrink-0">
                                      <span className="px-1.5 py-0.5 rounded-full bg-brand-teal-50 dark:bg-brand-teal-950/60 border border-brand-teal-200 dark:border-brand-teal-800 text-brand-teal-800 dark:text-brand-teal-300 text-[10px] font-black">
                                        {pkgInfo.durationMinutes}m
                                      </span>
                                      {pkgInfo.remainingLessons > 0 && (
                                        <span className="px-2 py-0.5 rounded-full bg-emerald-50 dark:bg-emerald-950/60 border border-emerald-200 dark:border-emerald-800 text-emerald-700 dark:text-emerald-300 text-[10px] font-extrabold">
                                          {pkgInfo.remainingLessons} {isHe ? 'שיעורים' : isAr ? 'حصة' : 'left'}
                                        </span>
                                      )}
                                    </div>
                                  </button>
                                );
                              })
                            )}
                          </div>
                        )}
                      </div>
                    )}
                  </div>

                  {/* Duration */}
                  <div className="space-y-1.5">
                    <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300">
                      {isHe ? 'אורך השיעור' : isAr ? 'مدة الحصة' : 'Duration'}
                    </label>
                    <div className="grid grid-cols-3 gap-1.5 pt-0.5">
                      {([25, 40, 55] as const).map((dur) => (
                        <button
                          key={dur}
                          type="button"
                          onClick={() => setBookingDuration(dur)}
                          className={`py-2.5 rounded-xl border text-xs font-black transition-all cursor-pointer ${
                            bookingDuration === dur
                              ? 'bg-brand-teal-800 text-white border-brand-teal-800 shadow-xs'
                              : 'bg-white dark:bg-slate-850 text-slate-700 dark:text-slate-300 border-slate-200 dark:border-slate-700 hover:border-brand-teal-400'
                          }`}
                        >
                          {dur}m
                        </button>
                      ))}
                    </div>
                  </div>

                  {/* Single Lesson Date Picker (from open weeks) */}
                  {bookingType === 'ONE_TIME' && (
                    <div className="space-y-1.5">
                      <label className="block text-[11px] font-bold text-slate-600 dark:text-slate-300">
                        {isHe ? 'תאריך השיעור' : isAr ? 'اختر التاريخ المتاح' : 'Available Date'}
                      </label>
                      <select
                        value={bookingSingleDateStr}
                        onChange={(e) => setBookingSingleDateStr(e.target.value)}
                        className="w-full px-3 py-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-850 text-xs font-bold text-slate-900 dark:text-white focus:outline-none focus:ring-2 focus:ring-brand-teal-500/30"
                      >
                        {activePopover.targetDates
                          .filter((w) => !w.isBooked)
                          .map((w, i) => (
                            <option key={w.dateStr} value={w.dateStr}>
                              {w.formattedDate} ({w.dateStr})
                            </option>
                          ))}
                      </select>
                    </div>
                  )}
                </div>

                {/* Big Confirm Booking Button */}
                <button
                  type="button"
                  disabled={!bookingStudentId || confirmCalendarBookingMutation.isPending}
                  onClick={() => confirmCalendarBookingMutation.mutate()}
                  className="w-full py-3 rounded-2xl bg-brand-olive-500 hover:bg-brand-olive-400 disabled:bg-slate-200 dark:disabled:bg-slate-800 disabled:text-slate-400 text-slate-950 font-black text-sm shadow-md flex items-center justify-center gap-2 transition-all cursor-pointer disabled:cursor-not-allowed"
                >
                  <Check className="w-4 h-4" />
                  <span>
                    {confirmCalendarBookingMutation.isPending
                      ? isHe
                        ? 'שומר הזמנה...'
                        : isAr
                        ? 'جارٍ تأكيد الحجز...'
                        : 'Booking...'
                      : bookingType === 'REGULAR'
                      ? isHe
                        ? `אשר הזמנה קבועה (4 שבועות • ${activePopover.dayLabel} ${activePopover.time})`
                        : isAr
                        ? `تأكيد الحجز المنتظم (4 أسابيع • ${activePopover.dayLabel} ${activePopover.time})`
                        : `Confirm Booking — Regular (4 Weeks • ${activePopover.dayLabel} ${activePopover.time})`
                      : isHe
                      ? `אשר שיעור בודד (${bookingSingleDateStr} • ${activePopover.time})`
                      : isAr
                      ? `تأكيد حجز درس فردي (${bookingSingleDateStr} • ${activePopover.time})`
                      : `Confirm Booking — Single Lesson (${bookingSingleDateStr} • ${activePopover.time})`}
                  </span>
                </button>
              </div>
            )}

            {/* Modal Bottom Actions */}
            <div className="pt-4 border-t border-slate-100 dark:border-slate-800 flex flex-col sm:flex-row items-center justify-between gap-3">
              <button
                type="button"
                onClick={() => {
                  setActivePopover(null);
                  setViewMode('detailed');
                }}
                className="w-full sm:w-auto py-2.5 px-5 rounded-2xl bg-brand-teal-800 hover:bg-brand-teal-900 text-white font-black text-xs flex items-center justify-center gap-2 shadow-xs transition-all"
              >
                <CalendarDays className="w-4 h-4 text-brand-olive-300" />
                <span>{isHe ? 'צפה בלוח השבועי המפורט' : isAr ? 'عرض في التقويم الأسبوعي المفصل' : 'View in Detailed Calendar'}</span>
              </button>

              <button
                type="button"
                onClick={() => setActivePopover(null)}
                className="w-full sm:w-auto py-2.5 px-6 rounded-2xl bg-slate-100 hover:bg-slate-200 dark:bg-slate-800 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 font-extrabold text-xs transition-colors"
              >
                {isHe ? 'סגור' : isAr ? 'إغلاق' : 'Close'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};
