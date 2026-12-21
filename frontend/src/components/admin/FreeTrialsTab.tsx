import React, { useState, useEffect, useMemo } from 'react';
import { api } from '../../lib/api';
import { useAuthStore } from '../../store/authStore';
import { usePermissions } from '../../hooks/usePermissions';
import { confirmDialog } from '../../store/confirmDialogStore';
import { toast } from '../../store/toastStore';
import { formatIsraelDateTime } from '../../lib/timeUtils';
import {
  Gift,
  Plus,
  Search,
  RefreshCw,
  Calendar,
  Clock,
  User,
  Phone,
  Mail,
  Video,
  CheckCircle2,
  XCircle,
  UserPlus,
  Edit2,
  Trash2,
  Sparkles,
  TrendingUp,
  ExternalLink,
  MessageCircle,
  Users,
  X,
} from 'lucide-react';

interface FreeTrial {
  id: string;
  studentName: string;
  studentEmail?: string | null;
  studentPhone: string;
  nativeLanguage?: string | null;
  targetLanguage: string;
  levelEstimate?: string | null;
  studentId?: string | null;
  teacherId?: string | null;
  scheduledAt: string;
  durationMinutes: number;
  meetingLink?: string | null;
  status: 'SCHEDULED' | 'COMPLETED' | 'CONVERTED' | 'NO_SHOW' | 'CANCELLED';
  source?: string | null;
  notes?: string | null;
  teacherFeedback?: string | null;
  convertedUserId?: string | null;
  convertedAt?: string | null;
  createdAt: string;
  teacher?: {
    id: string;
    defaultZoomLink?: string | null;
    user: {
      id: string;
      firstName: string;
      lastName: string;
      email: string;
    };
  } | null;
  student?: {
    id: string;
    user: {
      id: string;
      firstName: string;
      lastName: string;
      email: string;
      phone?: string | null;
    };
  } | null;
  createdBy?: {
    id: string;
    firstName: string;
    lastName: string;
    role: string;
  } | null;
}

interface TrialStats {
  total: number;
  scheduled: number;
  completed: number;
  converted: number;
  noShow: number;
  cancelled: number;
  conversionRate: number;
}

interface TeacherOption {
  id: string;
  defaultZoomLink?: string | null;
  user: {
    id: string;
    firstName: string;
    lastName: string;
  };
}

interface StudentOption {
  id: string;
  firstName: string;
  lastName: string;
  email: string;
  phone?: string | null;
  studentProfile?: { id: string } | null;
}

const STATUS_META: Record<
  FreeTrial['status'],
  { labelEn: string; labelHe: string; labelAr: string; badge: string }
> = {
  SCHEDULED: {
    labelEn: 'Scheduled',
    labelHe: 'מתוכנן',
    labelAr: 'مجدول',
    badge: 'bg-blue-100 text-blue-800 dark:bg-blue-950/60 dark:text-blue-300 border-blue-200 dark:border-blue-800',
  },
  COMPLETED: {
    labelEn: 'Completed',
    labelHe: 'הושלם',
    labelAr: 'مكتمل',
    badge: 'bg-teal-100 text-teal-800 dark:bg-teal-950/60 dark:text-teal-300 border-teal-200 dark:border-teal-800',
  },
  CONVERTED: {
    labelEn: 'Converted',
    labelHe: 'הומר לתלמיד',
    labelAr: 'تحول لطالب',
    badge: 'bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300 border-emerald-200 dark:border-emerald-800',
  },
  NO_SHOW: {
    labelEn: 'No-Show',
    labelHe: 'לא הגיע',
    labelAr: 'لم يحضر',
    badge: 'bg-amber-100 text-amber-800 dark:bg-amber-950/60 dark:text-amber-300 border-amber-200 dark:border-amber-800',
  },
  CANCELLED: {
    labelEn: 'Cancelled',
    labelHe: 'בוטל',
    labelAr: 'ملغي',
    badge: 'bg-rose-100 text-rose-800 dark:bg-rose-950/60 dark:text-rose-300 border-rose-200 dark:border-rose-800',
  },
};

function toDatetimeLocalValue(dateInput?: string | Date): string {
  const d = dateInput ? new Date(dateInput) : new Date(Date.now() + 2 * 60 * 60 * 1000);
  const pad = (n: number) => String(n).padStart(2, '0');
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
}

export const FreeTrialsTab: React.FC = () => {
  const language = useAuthStore((s) => s.language);
  const user = useAuthStore((s) => s.user);
  const { can } = usePermissions();
  const isRTL = language === 'ar' || language === 'he';
  const canCreateTrial = can('free_trials:create');
  const canManageTrial = can('free_trials:manage');
  const canConvertTrial = can('free_trials:convert');

  const [trials, setTrials] = useState<FreeTrial[]>([]);
  const [stats, setStats] = useState<TrialStats>({
    total: 0,
    scheduled: 0,
    completed: 0,
    converted: 0,
    noShow: 0,
    cancelled: 0,
    conversionRate: 0,
  });
  const [loading, setLoading] = useState(true);

  // Filters
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState('ALL');
  const [langFilter, setLangFilter] = useState('ALL');
  const [teacherFilter, setTeacherFilter] = useState('ALL');

  // Reference options
  const [teachers, setTeachers] = useState<TeacherOption[]>([]);
  const [students, setStudents] = useState<StudentOption[]>([]);
  const [studentSearch, setStudentSearch] = useState('');

  // Modal State
  const [modalOpen, setModalOpen] = useState(false);
  const [editingTrial, setEditingTrial] = useState<FreeTrial | null>(null);
  const [personMode, setPersonMode] = useState<'new' | 'existing'>('new');
  const [saving, setSaving] = useState(false);
  const [actionLoadingId, setActionLoadingId] = useState<string | null>(null);

  const [form, setForm] = useState({
    studentId: '',
    studentName: '',
    studentEmail: '',
    studentPhone: '',
    nativeLanguage: 'ar' as 'ar' | 'he' | 'en',
    targetLanguage: 'en' as 'en' | 'he' | 'ar',
    levelEstimate: 'A1',
    teacherId: '',
    scheduledAt: toDatetimeLocalValue(),
    durationMinutes: 25,
    meetingLink: '',
    source: 'SALES',
    notes: '',
    teacherFeedback: '',
    status: 'SCHEDULED' as FreeTrial['status'],
  });

  const fetchTrials = async () => {
    setLoading(true);
    try {
      const res = await api.get('/free-trials', {
        params: {
          search: search || undefined,
          status: statusFilter !== 'ALL' ? statusFilter : undefined,
          targetLanguage: langFilter !== 'ALL' ? langFilter : undefined,
          teacherId: teacherFilter !== 'ALL' ? teacherFilter : undefined,
        },
      });
      setTrials(res.data?.trials || []);
      if (res.data?.stats) setStats(res.data.stats);
    } catch (err) {
      console.error('Failed to load free trials:', err);
    } finally {
      setLoading(false);
    }
  };

  const fetchOptions = async () => {
    try {
      const [teachersRes, usersRes] = await Promise.all([
        api.get('/teachers'),
        api.get('/users', { params: { role: 'STUDENT', limit: 200 } }),
      ]);
      const tRaw = teachersRes.data;
      setTeachers(Array.isArray(tRaw) ? tRaw : tRaw?.teachers || tRaw?.data || []);
      const uRaw = usersRes.data;
      setStudents(Array.isArray(uRaw) ? uRaw : uRaw?.users || uRaw?.data || []);
    } catch (err) {
      console.error('Failed to fetch teachers/students for free trial modal:', err);
    }
  };

  useEffect(() => {
    fetchOptions();
  }, []);

  useEffect(() => {
    fetchTrials();
  }, [statusFilter, langFilter, teacherFilter]);

  const filteredStudents = useMemo(() => {
    if (!studentSearch.trim()) return students.slice(0, 40);
    const q = studentSearch.toLowerCase();
    return students
      .filter(
        (s) =>
          `${s.firstName} ${s.lastName}`.toLowerCase().includes(q) ||
          s.email.toLowerCase().includes(q) ||
          (s.phone || '').toLowerCase().includes(q)
      )
      .slice(0, 40);
  }, [students, studentSearch]);

  const openCreateModal = () => {
    setEditingTrial(null);
    setPersonMode('new');
    setStudentSearch('');
    const defaultSource =
      user?.role === 'SALES' ? 'SALES' : user?.role === 'CS' ? 'CS' : 'ADMIN';
    setForm({
      studentId: '',
      studentName: '',
      studentEmail: '',
      studentPhone: '',
      nativeLanguage: 'ar',
      targetLanguage: 'en',
      levelEstimate: 'A1',
      teacherId: '',
      scheduledAt: toDatetimeLocalValue(),
      durationMinutes: 25,
      meetingLink: '',
      source: defaultSource,
      notes: '',
      teacherFeedback: '',
      status: 'SCHEDULED',
    });
    setModalOpen(true);
  };

  const openEditModal = (trial: FreeTrial) => {
    setEditingTrial(trial);
    setPersonMode(trial.studentId ? 'existing' : 'new');
    setForm({
      studentId: trial.studentId || '',
      studentName: trial.studentName,
      studentEmail: trial.studentEmail || '',
      studentPhone: trial.studentPhone,
      nativeLanguage: (['ar', 'he', 'en'].includes(trial.nativeLanguage || '')
        ? trial.nativeLanguage
        : 'ar') as 'ar' | 'he' | 'en',
      targetLanguage: (['en', 'he', 'ar'].includes(trial.targetLanguage)
        ? trial.targetLanguage
        : 'en') as 'en' | 'he' | 'ar',
      levelEstimate: trial.levelEstimate || 'A1',
      teacherId: trial.teacherId || '',
      scheduledAt: toDatetimeLocalValue(trial.scheduledAt),
      durationMinutes: trial.durationMinutes || 25,
      meetingLink: trial.meetingLink || '',
      source: trial.source || 'SALES',
      notes: trial.notes || '',
      teacherFeedback: trial.teacherFeedback || '',
      status: trial.status,
    });
    setModalOpen(true);
  };

  const handleSelectExistingStudent = (studentUserId: string) => {
    const found = students.find((s) => s.id === studentUserId || s.studentProfile?.id === studentUserId);
    if (!found) {
      setForm({ ...form, studentId: '' });
      return;
    }
    setForm({
      ...form,
      studentId: found.studentProfile?.id || found.id,
      studentName: `${found.firstName} ${found.lastName}`.trim(),
      studentEmail: found.email || '',
      studentPhone: found.phone || '',
    });
  };

  const handleTeacherSelect = (teacherId: string) => {
    const t = teachers.find((x) => x.id === teacherId);
    setForm((prev) => ({
      ...prev,
      teacherId,
      meetingLink: !prev.meetingLink && t?.defaultZoomLink ? t.defaultZoomLink : prev.meetingLink,
    }));
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!form.studentName.trim() || !form.studentPhone.trim() || !form.scheduledAt) {
      toast.error(
        language === 'ar'
          ? 'يرجى إدخال الاسم ورقم الهاتف وموعد الحصة التجريبية'
          : language === 'he'
          ? 'נא למלא שם, מספר טלפון ומועד השיעור'
          : 'Please enter name, phone number, and scheduled date/time'
      );
      return;
    }

    setSaving(true);
    try {
      const payload = {
        studentId: personMode === 'existing' && form.studentId ? form.studentId : null,
        studentName: form.studentName.trim(),
        studentEmail: form.studentEmail.trim() || null,
        studentPhone: form.studentPhone.trim(),
        nativeLanguage: form.nativeLanguage,
        targetLanguage: form.targetLanguage,
        levelEstimate: form.levelEstimate || null,
        teacherId: form.teacherId || null,
        scheduledAt: new Date(form.scheduledAt).toISOString(),
        durationMinutes: Number(form.durationMinutes) || 25,
        meetingLink: form.meetingLink.trim() || null,
        source: form.source || 'SALES',
        notes: form.notes.trim() || null,
        ...(editingTrial
          ? { status: form.status, teacherFeedback: form.teacherFeedback.trim() || null }
          : {}),
      };

      if (editingTrial) {
        await api.put(`/free-trials/${editingTrial.id}`, payload);
        toast.success(
          language === 'ar'
            ? 'تم تحديث الحصة التجريبية بنجاح'
            : language === 'he'
            ? 'שיעור הניסיון עודכן בהצלחה'
            : 'Free trial updated successfully!'
        );
      } else {
        await api.post('/free-trials', payload);
        toast.success(
          language === 'ar'
            ? 'تم حجز الحصة التجريبية المجانية بنجاح!'
            : language === 'he'
            ? 'שיעור הניסיון החינמי נקבע בהצלחה!'
            : 'Free trial booked successfully!'
        );
      }

      setModalOpen(false);
      setEditingTrial(null);
      await fetchTrials();
    } catch (err: any) {
      toast.error(err.response?.data?.message || err.response?.data?.error || 'Failed to save free trial');
    } finally {
      setSaving(false);
    }
  };

  const handleQuickStatusChange = async (trial: FreeTrial, nextStatus: FreeTrial['status']) => {
    setActionLoadingId(trial.id);
    try {
      await api.patch(`/free-trials/${trial.id}/status`, { status: nextStatus });
      toast.success(
        language === 'ar'
          ? 'تم تحديث الحالة'
          : language === 'he'
          ? 'הסטטוס עודכן'
          : 'Status updated'
      );
      await fetchTrials();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to update status');
    } finally {
      setActionLoadingId(null);
    }
  };

  const handleConvertToStudent = async (trial: FreeTrial) => {
    const confirmed = await confirmDialog({
      title: 'Convert to Student',
      titleHe: 'המרה לתלמיד',
      message: `Convert "${trial.studentName}" into a registered Student account? (Temporary password: Student@2026!)`,
      messageHe: `להמיר את "${trial.studentName}" לחשבון תלמיד פעיל? (סיסמה זמנית: Student@2026!)`,
      confirmText: 'Convert',
      confirmTextHe: 'המר לתלמיד',
      variant: 'info',
    });
    if (!confirmed) return;
    setActionLoadingId(trial.id);
    try {
      const res = await api.post(`/free-trials/${trial.id}/convert`);
      toast.success(
        res.data?.alreadyExisted
          ? `${trial.studentName} linked to existing student account & marked Converted!`
          : `Student account created for ${trial.studentName} (Temp password: Student@2026!)`
      );
      await fetchTrials();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to convert to student');
    } finally {
      setActionLoadingId(null);
    }
  };

  const handleDelete = async (trial: FreeTrial) => {
    const confirmed = await confirmDialog({
      title: 'Delete Free Trial',
      titleHe: 'מחיקת שיעור ניסיון',
      message: `Delete the free trial booking for "${trial.studentName}"?`,
      messageHe: `למחוק את שיעור הניסיון של "${trial.studentName}"?`,
      confirmText: 'Delete',
      confirmTextHe: 'מחק',
      variant: 'danger',
    });
    if (!confirmed) return;
    setActionLoadingId(trial.id);
    try {
      await api.delete(`/free-trials/${trial.id}`);
      toast.success('Free trial deleted');
      await fetchTrials();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to delete free trial');
    } finally {
      setActionLoadingId(null);
    }
  };

  const getStatusLabel = (status: FreeTrial['status']) => {
    const meta = STATUS_META[status];
    if (language === 'ar') return meta.labelAr;
    if (language === 'he') return meta.labelHe;
    return meta.labelEn;
  };

  const formatWhatsAppUrl = (phone: string) => {
    const digits = phone.replace(/[^0-9]/g, '');
    return `https://wa.me/${digits}`;
  };

  return (
    <div className="space-y-6 animate-in fade-in duration-200" dir={isRTL ? 'rtl' : 'ltr'}>
      {/* Hero Banner */}
      <div className="p-6 rounded-3xl bg-gradient-to-r from-emerald-600 via-teal-600 to-cyan-700 text-white shadow-sm flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div className="space-y-1">
          <div className="flex items-center gap-2">
            <Gift className="w-6 h-6 text-yellow-300" />
            <h2 className="text-xl font-extrabold tracking-tight">
              {language === 'ar'
                ? 'الحصص التجريبية المجانية (Free Trials)'
                : language === 'he'
                ? 'שיעורי ניסיון חינם (Free Trials)'
                : 'Free Trial Lessons & Pipeline'}
            </h2>
          </div>
          <p className="text-xs text-teal-100 max-w-xl">
            {language === 'ar'
              ? 'احجز حصصاً تجريبية مجانية للعملاء الجدد أو الطلاب، تابع جميع بيانات الحصص التجريبية، وحوّل العملاء إلى طلاب مسجلين بضغطة زر.'
              : language === 'he'
              ? 'תאם שיעורי ניסיון חינם למועמדים ותלמידים, עקוב אחר כל הנתונים והמר מועמדים לתלמידים פעילים.'
              : 'Book free trial lessons for specific prospects or students, track all trial bookings in one place, and convert prospects to active students.'}
          </p>
        </div>

        {canCreateTrial && (
          <button
            type="button"
            onClick={openCreateModal}
            className="px-5 py-2.5 rounded-xl bg-white text-teal-700 hover:bg-teal-50 text-xs font-extrabold transition-all flex items-center gap-2 shadow-md shrink-0 cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            <span>
              {language === 'ar'
                ? 'حجز حصة تجريبية مجانية'
                : language === 'he'
                ? 'צור שיעור ניסיון חינם'
                : 'Create Free Trial'}
            </span>
          </button>
        )}
      </div>

      {/* KPI Summary Cards */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-5 gap-3.5">
        <div className="p-4 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs">
          <span className="text-[11px] font-bold text-slate-500 uppercase tracking-wider">
            {language === 'ar' ? 'إجمالي التجريبية' : language === 'he' ? 'סה״כ ניסיונות' : 'Total Trials'}
          </span>
          <div className="text-2xl font-black text-slate-900 dark:text-white mt-1">
            {stats.total}
          </div>
        </div>

        <div className="p-4 rounded-2xl bg-white dark:bg-slate-900 border border-blue-200/70 dark:border-blue-900/50 shadow-2xs">
          <span className="text-[11px] font-bold text-blue-600 dark:text-blue-400 uppercase tracking-wider">
            {language === 'ar' ? 'مجدولة' : language === 'he' ? 'מתוכננים' : 'Scheduled'}
          </span>
          <div className="text-2xl font-black text-blue-700 dark:text-blue-300 mt-1">
            {stats.scheduled}
          </div>
        </div>

        <div className="p-4 rounded-2xl bg-white dark:bg-slate-900 border border-teal-200/70 dark:border-teal-900/50 shadow-2xs">
          <span className="text-[11px] font-bold text-teal-600 dark:text-teal-400 uppercase tracking-wider">
            {language === 'ar' ? 'مكتملة' : language === 'he' ? 'הושלמו' : 'Completed'}
          </span>
          <div className="text-2xl font-black text-teal-700 dark:text-teal-300 mt-1">
            {stats.completed}
          </div>
        </div>

        <div className="p-4 rounded-2xl bg-white dark:bg-slate-900 border border-emerald-200/70 dark:border-emerald-900/50 shadow-2xs">
          <span className="text-[11px] font-bold text-emerald-600 dark:text-emerald-400 uppercase tracking-wider">
            {language === 'ar' ? 'تحولوا لطلاب' : language === 'he' ? 'הומרו לתלמידים' : 'Converted'}
          </span>
          <div className="text-2xl font-black text-emerald-700 dark:text-emerald-300 mt-1 flex items-baseline gap-2">
            <span>{stats.converted}</span>
            <span className="text-xs font-bold text-emerald-500 flex items-center gap-0.5">
              <TrendingUp className="w-3 h-3" />
              {stats.conversionRate}%
            </span>
          </div>
        </div>

        <div className="p-4 rounded-2xl bg-white dark:bg-slate-900 border border-amber-200/70 dark:border-amber-900/50 shadow-2xs">
          <span className="text-[11px] font-bold text-amber-600 dark:text-amber-400 uppercase tracking-wider">
            {language === 'ar' ? 'لم يحضر / ملغي' : language === 'he' ? 'לא הגיע / בוטל' : 'No-Show / Cancelled'}
          </span>
          <div className="text-2xl font-black text-amber-700 dark:text-amber-300 mt-1">
            {stats.noShow + stats.cancelled}
          </div>
        </div>
      </div>

      {/* Filters & Search Bar */}
      <div className="flex flex-col lg:flex-row items-center justify-between gap-3 bg-white dark:bg-slate-900 p-4 rounded-2xl border border-slate-200 dark:border-slate-800 shadow-xs">
        <div className="relative w-full lg:w-72">
          <Search className="w-4 h-4 text-slate-400 absolute top-3 left-3 rtl:left-auto rtl:right-3" />
          <input
            type="text"
            placeholder={
              language === 'ar'
                ? 'بحث بالاسم، الهاتف، الإيميل...'
                : language === 'he'
                ? 'חיפוש לפי שם, טלפון, אימייל...'
                : 'Search by name, phone, email...'
            }
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            onKeyDown={(e) => e.key === 'Enter' && fetchTrials()}
            className="w-full pl-9 pr-3 rtl:pr-9 rtl:pl-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs focus:ring-2 focus:ring-teal-500 focus:outline-hidden"
          />
        </div>

        <div className="flex flex-wrap items-center gap-2 w-full lg:w-auto">
          <select
            value={statusFilter}
            onChange={(e) => setStatusFilter(e.target.value)}
            className="px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold"
          >
            <option value="ALL">All Statuses</option>
            <option value="SCHEDULED">Scheduled</option>
            <option value="COMPLETED">Completed</option>
            <option value="CONVERTED">Converted</option>
            <option value="NO_SHOW">No-Show</option>
            <option value="CANCELLED">Cancelled</option>
          </select>

          <select
            value={langFilter}
            onChange={(e) => setLangFilter(e.target.value)}
            className="px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold"
          >
            <option value="ALL">All Languages</option>
            <option value="en">🇺🇸 English</option>
            <option value="he">🇮🇱 Hebrew</option>
          </select>

          <select
            value={teacherFilter}
            onChange={(e) => setTeacherFilter(e.target.value)}
            className="px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold"
          >
            <option value="ALL">All Teachers</option>
            {teachers.map((t) => (
              <option key={t.id} value={t.id}>
                {t.user.firstName} {t.user.lastName}
              </option>
            ))}
          </select>

          <button
            type="button"
            onClick={fetchTrials}
            className="p-2 rounded-xl border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-600 dark:text-slate-300 cursor-pointer"
            title="Refresh"
          >
            <RefreshCw className={`w-4 h-4 ${loading ? 'animate-spin' : ''}`} />
          </button>
        </div>
      </div>

      {/* Free Trials Table */}
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl overflow-hidden shadow-xs">
        <div className="overflow-x-auto">
          <table className="w-full text-left rtl:text-right text-xs">
            <thead className="bg-slate-50 dark:bg-slate-800/60 text-slate-500 dark:text-slate-400 font-bold border-b border-slate-200 dark:border-slate-800">
              <tr>
                <th className="px-4 py-3">Prospect / Student</th>
                <th className="px-4 py-3">Contact</th>
                <th className="px-4 py-3">Language & Level</th>
                <th className="px-4 py-3">Teacher & Schedule</th>
                <th className="px-4 py-3">Booked By</th>
                <th className="px-4 py-3">Status</th>
                <th className="px-4 py-3 text-center">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100 dark:divide-slate-800 text-slate-700 dark:text-slate-300">
              {loading ? (
                <tr>
                  <td colSpan={7} className="py-10 text-center text-slate-400">
                    Loading free trials...
                  </td>
                </tr>
              ) : trials.length === 0 ? (
                <tr>
                  <td colSpan={7} className="py-14 text-center text-slate-400 space-y-2">
                    <Gift className="w-9 h-9 mx-auto text-slate-300 dark:text-slate-600" />
                    <p className="font-bold text-slate-500">No free trial bookings yet.</p>
                    <button
                      type="button"
                      onClick={openCreateModal}
                      className="mt-2 px-4 py-2 rounded-xl bg-teal-600 hover:bg-teal-700 text-white text-xs font-bold inline-flex items-center gap-1.5 cursor-pointer"
                    >
                      <Plus className="w-3.5 h-3.5" />
                      <span>Book First Free Trial</span>
                    </button>
                  </td>
                </tr>
              ) : (
                trials.map((trial) => {
                  const statusMeta = STATUS_META[trial.status] || STATUS_META.SCHEDULED;
                  return (
                    <tr
                      key={trial.id}
                      className="hover:bg-slate-50/60 dark:hover:bg-slate-800/40 transition-colors"
                    >
                      <td className="px-4 py-3">
                        <div className="font-bold text-slate-900 dark:text-white flex items-center gap-1.5">
                          <span>{trial.studentName}</span>
                          {trial.studentId && (
                            <span className="px-1.5 py-0.5 rounded bg-emerald-100 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-300 text-[9px] font-extrabold">
                              STUDENT
                            </span>
                          )}
                        </div>
                        {trial.source && (
                          <span className="text-[10px] text-slate-400 uppercase font-semibold">
                            Source: {trial.source}
                          </span>
                        )}
                        {trial.notes && (
                          <p className="text-[11px] text-slate-500 truncate max-w-[200px] mt-0.5">
                            {trial.notes}
                          </p>
                        )}
                      </td>

                      <td className="px-4 py-3">
                        <div className="space-y-1">
                          <a
                            href={formatWhatsAppUrl(trial.studentPhone)}
                            target="_blank"
                            rel="noopener noreferrer"
                            className="inline-flex items-center gap-1 font-mono text-[11px] font-bold text-emerald-600 dark:text-emerald-400 hover:underline"
                          >
                            <MessageCircle className="w-3 h-3" />
                            <span>{trial.studentPhone}</span>
                          </a>
                          {trial.studentEmail && (
                            <span className="block text-slate-500 font-mono text-[11px]">
                              {trial.studentEmail}
                            </span>
                          )}
                        </div>
                      </td>

                      <td className="px-4 py-3">
                        <div className="flex items-center gap-1.5 flex-wrap">
                          <span className="px-2 py-0.5 rounded-md bg-slate-100 dark:bg-slate-800 font-bold text-[10px]">
                            {trial.targetLanguage === 'he' ? '🇮🇱 Hebrew' : '🇺🇸 English'}
                          </span>
                          {trial.levelEstimate && (
                            <span className="px-2 py-0.5 rounded-md bg-indigo-50 dark:bg-indigo-950/50 text-indigo-700 dark:text-indigo-300 font-bold text-[10px]">
                              {trial.levelEstimate}
                            </span>
                          )}
                        </div>
                      </td>

                      <td className="px-4 py-3">
                        <div className="space-y-0.5">
                          <span className="font-bold text-slate-800 dark:text-slate-200 block">
                            {trial.teacher
                              ? `${trial.teacher.user.firstName} ${trial.teacher.user.lastName}`
                              : 'Unassigned Teacher'}
                          </span>
                          <span className="text-[11px] text-slate-500 flex items-center gap-1">
                            <Calendar className="w-3 h-3" />
                            {formatIsraelDateTime(trial.scheduledAt)} ({trial.durationMinutes}m)
                          </span>
                        </div>
                      </td>

                      <td className="px-4 py-3">
                        {trial.createdBy ? (
                          <div>
                            <span className="font-semibold text-slate-700 dark:text-slate-300 block">
                              {trial.createdBy.firstName} {trial.createdBy.lastName}
                            </span>
                            <span className="text-[10px] text-slate-400 uppercase">
                              {trial.createdBy.role}
                            </span>
                          </div>
                        ) : (
                          <span className="text-slate-400">—</span>
                        )}
                      </td>

                      <td className="px-4 py-3">
                        <select
                          value={trial.status}
                          disabled={actionLoadingId === trial.id || !canManageTrial}
                          onChange={(e) =>
                            handleQuickStatusChange(
                              trial,
                              e.target.value as FreeTrial['status']
                            )
                          }
                          className={`px-2.5 py-1 rounded-lg text-[11px] font-extrabold border cursor-pointer disabled:opacity-70 ${statusMeta.badge}`}
                        >
                          <option value="SCHEDULED">Scheduled</option>
                          <option value="COMPLETED">Completed</option>
                          <option value="CONVERTED">Converted</option>
                          <option value="NO_SHOW">No-Show</option>
                          <option value="CANCELLED">Cancelled</option>
                        </select>
                      </td>

                      <td className="px-4 py-3">
                        <div className="flex items-center justify-center gap-1.5">
                          {trial.meetingLink && (
                            <a
                              href={trial.meetingLink}
                              target="_blank"
                              rel="noopener noreferrer"
                              className="p-1.5 rounded-lg bg-blue-50 dark:bg-blue-950/50 text-blue-600 dark:text-blue-400 hover:bg-blue-100"
                              title="Open Zoom / Meeting Link"
                            >
                              <Video className="w-3.5 h-3.5" />
                            </a>
                          )}

                          {canManageTrial && (
                            <button
                              type="button"
                              onClick={() => openEditModal(trial)}
                              className="p-1.5 rounded-lg border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-600 dark:text-slate-300 cursor-pointer"
                              title="Edit / Reschedule"
                            >
                              <Edit2 className="w-3.5 h-3.5" />
                            </button>
                          )}

                          {trial.status !== 'CONVERTED' && canConvertTrial && (
                            <button
                              type="button"
                              onClick={() => handleConvertToStudent(trial)}
                              disabled={actionLoadingId === trial.id}
                              className="px-2.5 py-1 rounded-lg bg-emerald-600 hover:bg-emerald-700 text-white font-bold text-[11px] flex items-center gap-1 shadow-2xs cursor-pointer"
                              title="Convert Prospect to Student Account"
                            >
                              <UserPlus className="w-3.5 h-3.5" />
                              <span>Convert</span>
                            </button>
                          )}

                          {canManageTrial && (
                            <button
                              type="button"
                              onClick={() => handleDelete(trial)}
                              disabled={actionLoadingId === trial.id}
                              className="p-1.5 rounded-lg hover:bg-red-50 dark:hover:bg-red-950/40 text-red-500 cursor-pointer"
                              title="Delete"
                            >
                              <Trash2 className="w-3.5 h-3.5" />
                            </button>
                          )}
                        </div>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* ========================================================================= */}
      {/* CREATE / EDIT FREE TRIAL MODAL                                            */}
      {/* ========================================================================= */}
      {modalOpen && (
        <div className="fixed inset-0 z-50 bg-slate-900/60 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto">
          <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl max-w-xl w-full p-6 shadow-2xl animate-in zoom-in-95 space-y-4 my-auto">
            <div className="flex items-center justify-between">
              <div className="flex items-center gap-2">
                <div className="w-9 h-9 rounded-xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 flex items-center justify-center">
                  <Gift className="w-5 h-5" />
                </div>
                <div>
                  <h3 className="text-base font-extrabold text-slate-900 dark:text-white">
                    {editingTrial
                      ? 'Edit Free Trial Booking'
                      : language === 'ar'
                      ? 'حجز حصة تجريبية مجانية لشخص محدد'
                      : language === 'he'
                      ? 'קביעת שיעור ניסיון חינם'
                      : 'Create Free Trial Booking'}
                  </h3>
                  <p className="text-[11px] text-slate-500">
                    Schedule a complimentary trial class and track conversion.
                  </p>
                </div>
              </div>
              <button
                type="button"
                onClick={() => setModalOpen(false)}
                className="p-1.5 rounded-xl hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-400 cursor-pointer"
              >
                <X className="w-4 h-4" />
              </button>
            </div>

            {/* Mode Toggle: New Prospect vs Existing Student */}
            {!editingTrial && (
              <div className="flex items-center gap-1.5 p-1 bg-slate-100 dark:bg-slate-800 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-bold">
                <button
                  type="button"
                  onClick={() => {
                    setPersonMode('new');
                    setForm((prev) => ({ ...prev, studentId: '' }));
                  }}
                  className={`flex-1 py-2 rounded-lg transition-all cursor-pointer ${
                    personMode === 'new'
                      ? 'bg-white dark:bg-slate-900 text-teal-600 dark:text-teal-400 shadow-xs'
                      : 'text-slate-500'
                  }`}
                >
                  New Prospect / Lead
                </button>
                <button
                  type="button"
                  onClick={() => setPersonMode('existing')}
                  className={`flex-1 py-2 rounded-lg transition-all cursor-pointer ${
                    personMode === 'existing'
                      ? 'bg-white dark:bg-slate-900 text-teal-600 dark:text-teal-400 shadow-xs'
                      : 'text-slate-500'
                  }`}
                >
                  Existing Student
                </button>
              </div>
            )}

            <form onSubmit={handleSave} className="space-y-3.5 text-xs">
              {personMode === 'existing' && !editingTrial && (
                <div className="space-y-2 p-3 rounded-2xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200 dark:border-slate-700">
                  <label className="block font-bold">Select Existing Student</label>
                  <input
                    type="text"
                    placeholder="Filter students by name or email..."
                    value={studentSearch}
                    onChange={(e) => setStudentSearch(e.target.value)}
                    className="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900"
                  />
                  <select
                    value={form.studentId}
                    onChange={(e) => handleSelectExistingStudent(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 font-bold"
                  >
                    <option value="">-- Choose a student --</option>
                    {filteredStudents.map((s) => (
                      <option key={s.id} value={s.studentProfile?.id || s.id}>
                        {s.firstName} {s.lastName} ({s.email})
                      </option>
                    ))}
                  </select>
                </div>
              )}

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold mb-1">Full Name *</label>
                  <input
                    type="text"
                    required
                    placeholder="e.g. Ahmed Hassan / David Cohen"
                    value={form.studentName}
                    onChange={(e) => setForm({ ...form, studentName: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Phone / WhatsApp *</label>
                  <input
                    type="tel"
                    required
                    placeholder="+972 50 123 4567"
                    value={form.studentPhone}
                    onChange={(e) => setForm({ ...form, studentPhone: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold mb-1">Email (Optional)</label>
                  <input
                    type="email"
                    placeholder="prospect@example.com"
                    value={form.studentEmail}
                    onChange={(e) => setForm({ ...form, studentEmail: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Lead Source</label>
                  <select
                    value={form.source}
                    onChange={(e) => setForm({ ...form, source: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="SALES">Sales Team</option>
                    <option value="ADMIN">Admin</option>
                    <option value="CS">Customer Support</option>
                    <option value="WHATSAPP">WhatsApp Inquiry</option>
                    <option value="PLACEMENT_TEST">Placement Test</option>
                    <option value="WEBSITE">Website</option>
                    <option value="REFERRAL">Referral</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-3">
                <div>
                  <label className="block font-bold mb-1">Target Language *</label>
                  <select
                    value={form.targetLanguage}
                    onChange={(e) =>
                      setForm({ ...form, targetLanguage: e.target.value as 'en' | 'he' | 'ar' })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="en">🇺🇸 English</option>
                    <option value="he">🇮🇱 Hebrew</option>
                  </select>
                </div>
                <div>
                  <label className="block font-bold mb-1">Native Language</label>
                  <select
                    value={form.nativeLanguage}
                    onChange={(e) =>
                      setForm({ ...form, nativeLanguage: e.target.value as 'ar' | 'he' | 'en' })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="ar">🇸🇦 Arabic</option>
                    <option value="he">🇮🇱 Hebrew</option>
                    <option value="en">🇺🇸 English</option>
                  </select>
                </div>
                <div>
                  <label className="block font-bold mb-1">Level Estimate</label>
                  <select
                    value={form.levelEstimate}
                    onChange={(e) => setForm({ ...form, levelEstimate: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="UNKNOWN">Unknown</option>
                    <option value="A1">A1</option>
                    <option value="A2">A2</option>
                    <option value="B1">B1</option>
                    <option value="B2">B2</option>
                    <option value="C1">C1</option>
                    <option value="C2">C2</option>
                  </select>
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div>
                  <label className="block font-bold mb-1">Assign Teacher</label>
                  <select
                    value={form.teacherId}
                    onChange={(e) => handleTeacherSelect(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="">-- Any / Assign Later --</option>
                    {teachers.map((t) => (
                      <option key={t.id} value={t.id}>
                        {t.user.firstName} {t.user.lastName}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block font-bold mb-1">Date & Time *</label>
                  <input
                    type="datetime-local"
                    required
                    value={form.scheduledAt}
                    onChange={(e) => setForm({ ...form, scheduledAt: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>

                <div>
                  <label className="block font-bold mb-1">Duration (Min)</label>
                  <select
                    value={form.durationMinutes}
                    onChange={(e) =>
                      setForm({ ...form, durationMinutes: Number(e.target.value) })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value={15}>15 min</option>
                    <option value={25}>25 min</option>
                    <option value={30}>30 min</option>
                    <option value={40}>40 min</option>
                    <option value={55}>55 min</option>
                  </select>
                </div>
              </div>

              <div>
                <label className="block font-bold mb-1">Zoom / Meeting Link (Auto-filled from Teacher)</label>
                <input
                  type="url"
                  placeholder="https://zoom.us/j/..."
                  value={form.meetingLink}
                  onChange={(e) => setForm({ ...form, meetingLink: e.target.value })}
                  className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                />
              </div>

              <div>
                <label className="block font-bold mb-1">Sales / Admin Notes</label>
                <textarea
                  rows={2}
                  placeholder="Goals, preferred schedule, placement test score, or special requests..."
                  value={form.notes}
                  onChange={(e) => setForm({ ...form, notes: e.target.value })}
                  className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                />
              </div>

              {editingTrial && (
                <div>
                  <label className="block font-bold mb-1">Teacher Feedback (Post-Trial)</label>
                  <textarea
                    rows={2}
                    placeholder="Teacher assessment after the trial session..."
                    value={form.teacherFeedback}
                    onChange={(e) => setForm({ ...form, teacherFeedback: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
              )}

              <div className="flex items-center justify-end gap-2 pt-3 border-t border-slate-100 dark:border-slate-800">
                <button
                  type="button"
                  onClick={() => setModalOpen(false)}
                  className="px-4 py-2 rounded-xl bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 font-bold cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={saving}
                  className="px-5 py-2 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-bold shadow-xs cursor-pointer disabled:opacity-60"
                >
                  {saving
                    ? 'Saving...'
                    : editingTrial
                    ? 'Save Changes'
                    : 'Book Free Trial'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default FreeTrialsTab;
