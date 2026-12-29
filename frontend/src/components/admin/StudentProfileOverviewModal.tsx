import React, { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  X,
  Calendar,
  Clock,
  CheckCircle2,
  XCircle,
  Package,
  Video,
  Mail,
  Phone,
  User,
  Edit2,
  Sparkles,
  BookOpen,
  AlertCircle,
  Layers,
} from 'lucide-react';
import { api } from '../../lib/api';

interface StudentProfileOverviewModalProps {
  isOpen: boolean;
  onClose: () => void;
  user: any | null;
  language: 'ar' | 'he' | 'en';
  onEditProfile?: (user: any) => void;
}

const formatIsraelDateTime = (iso?: string, locale = 'en-US') => {
  if (!iso) return { date: '—', time: '' };
  const d = new Date(iso);
  if (Number.isNaN(d.getTime())) return { date: '—', time: '' };
  return {
    date: d.toLocaleDateString(locale, {
      timeZone: 'Asia/Jerusalem',
      weekday: 'short',
      month: 'short',
      day: 'numeric',
      year: 'numeric',
    }),
    time: d.toLocaleTimeString(locale, {
      timeZone: 'Asia/Jerusalem',
      hour: '2-digit',
      minute: '2-digit',
      hour12: true,
    }),
  };
};

export const StudentProfileOverviewModal: React.FC<StudentProfileOverviewModalProps> = ({
  isOpen,
  onClose,
  user,
  language,
  onEditProfile,
}) => {
  const [activeTab, setActiveTab] = useState<'upcoming' | 'past' | 'quotas'>('upcoming');
  const isRtl = language === 'ar' || language === 'he';
  const locale = language === 'ar' ? 'ar-EG' : language === 'he' ? 'he-IL' : 'en-US';

  const studentLookupId: string | undefined = user?.studentProfile?.id || user?.id;

  const { data, isLoading, isError } = useQuery({
    queryKey: ['adminStudentProfileOverview', studentLookupId],
    queryFn: async () => {
      const [dashRes, lessonsRes, pkgsRes] = await Promise.all([
        api.get(`/students/${studentLookupId}/dashboard`),
        api.get(`/students/${studentLookupId}/lessons`),
        api.get(`/students/${studentLookupId}/packages`).catch(() => ({ data: { packages: [] } })),
      ]);
      const rawLessons = Array.isArray(lessonsRes.data)
        ? lessonsRes.data
        : lessonsRes.data?.lessons || [];
      const rawPackages = Array.isArray(pkgsRes.data)
        ? pkgsRes.data
        : pkgsRes.data?.packages || [];
      return {
        dashboard: dashRes.data || {},
        lessons: rawLessons as any[],
        packages: rawPackages as any[],
      };
    },
    enabled: isOpen && !!studentLookupId,
    staleTime: 30 * 1000,
  });

  const { upcomingLessons, pastLessons, completedCount, cancelledCount, remainingTotal, sessionBalances } =
    useMemo(() => {
      const now = Date.now();
      const allLessons = data?.lessons || [];
      const upcoming: any[] = [];
      const past: any[] = [];
      let completed = 0;
      let cancelled = 0;

      for (const l of allLessons) {
        const status = String(l.status || '').toUpperCase();
        const ts = l.scheduledAt ? new Date(l.scheduledAt).getTime() : 0;
        if (status === 'COMPLETED') completed += 1;
        if (status === 'CANCELLED' || status === 'NO_SHOW') cancelled += 1;

        if (status === 'SCHEDULED' && ts >= now - 15 * 60 * 1000) {
          upcoming.push(l);
        } else {
          past.push(l);
        }
      }

      upcoming.sort(
        (a, b) => new Date(a.scheduledAt || 0).getTime() - new Date(b.scheduledAt || 0).getTime()
      );
      past.sort(
        (a, b) => new Date(b.scheduledAt || 0).getTime() - new Date(a.scheduledAt || 0).getTime()
      );

      const balances: any[] = data?.dashboard?.sessionBalances || [];
      const balanceSum = balances.reduce((acc, b) => acc + Math.max(0, Number(b.balance || 0)), 0);
      const activePkg = data?.dashboard?.activePackage;
      const pkgRemaining = activePkg
        ? Math.max(0, Number(activePkg.lessonsTotal || 0) - Number(activePkg.lessonsUsed || 0))
        : 0;

      return {
        upcomingLessons: upcoming,
        pastLessons: past,
        completedCount: completed,
        cancelledCount: cancelled,
        remainingTotal: balances.length > 0 ? balanceSum : pkgRemaining,
        sessionBalances: balances,
      };
    }, [data]);

  if (!isOpen || !user) return null;

  const t = (en: string, he: string, ar: string) =>
    language === 'ar' ? ar : language === 'he' ? he : en;

  const statusBadge = (status: string) => {
    const s = (status || '').toUpperCase();
    if (s === 'COMPLETED') {
      return 'bg-emerald-50 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-300 border-emerald-200 dark:border-emerald-800';
    }
    if (s === 'CANCELLED' || s === 'NO_SHOW') {
      return 'bg-rose-50 dark:bg-rose-950/60 text-rose-700 dark:text-rose-300 border-rose-200 dark:border-rose-800';
    }
    return 'bg-sky-50 dark:bg-sky-950/60 text-sky-700 dark:text-sky-300 border-sky-200 dark:border-sky-800';
  };

  const renderLessonRow = (lesson: any, isUpcoming: boolean) => {
    const dt = formatIsraelDateTime(lesson.scheduledAt, locale);
    const teacherName = lesson.teacher?.user
      ? `${lesson.teacher.user.firstName || ''} ${lesson.teacher.user.lastName || ''}`.trim()
      : t('Assigned Teacher', 'מורה מוקצה', 'المعلم المعيّن');

    return (
      <div
        key={lesson.id}
        className="p-3.5 rounded-2xl bg-slate-50/90 dark:bg-slate-800/70 border border-slate-200/80 dark:border-slate-700/80 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
      >
        <div className="flex items-start gap-3 min-w-0">
          <div
            className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${
              isUpcoming
                ? 'bg-brand-teal-100 dark:bg-brand-teal-950 text-brand-teal-800 dark:text-brand-teal-300'
                : 'bg-slate-200/70 dark:bg-slate-700/70 text-slate-600 dark:text-slate-300'
            }`}
          >
            <Calendar className="w-5 h-5" />
          </div>
          <div className="min-w-0 space-y-1">
            <div className="flex items-center gap-2 flex-wrap">
              <span className="font-bold text-sm text-slate-900 dark:text-white">{dt.date}</span>
              <span className="inline-flex items-center gap-1 text-xs font-mono font-semibold text-brand-teal-700 dark:text-brand-teal-300">
                <Clock className="w-3 h-3" />
                {dt.time} (IL)
              </span>
            </div>
            <div className="flex items-center gap-2 flex-wrap text-xs text-slate-600 dark:text-slate-400">
              <span className="inline-flex items-center gap-1 font-semibold">
                <User className="w-3.5 h-3.5 opacity-70" />
                {teacherName}
              </span>
              <span>•</span>
              <span>
                {lesson.durationMinutes || 25} {t('min', 'דק׳', 'دقيقة')}
              </span>
              {lesson.topic && (
                <>
                  <span>•</span>
                  <span className="truncate max-w-[200px]">{lesson.topic}</span>
                </>
              )}
            </div>
          </div>
        </div>

        <div className="flex items-center gap-2 shrink-0 self-end sm:self-center">
          <span
            className={`px-2.5 py-1 rounded-full text-[10px] font-extrabold uppercase border ${statusBadge(
              lesson.status
            )}`}
          >
            {lesson.status || 'SCHEDULED'}
          </span>
          {isUpcoming && lesson.zoomLink && (
            <a
              href={lesson.zoomLink}
              target="_blank"
              rel="noopener noreferrer"
              className="px-3 py-1.5 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-700 text-white text-xs font-bold inline-flex items-center gap-1.5 transition-colors"
            >
              <Video className="w-3.5 h-3.5" />
              <span>Zoom</span>
            </a>
          )}
        </div>
      </div>
    );
  };

  const levelCode =
    data?.dashboard?.student?.levelModel?.code ||
    user?.studentProfile?.levelModel?.code ||
    user?.studentProfile?.level ||
    'A1';

  return (
    <div
      className="fixed inset-0 z-50 bg-slate-950/60 backdrop-blur-sm flex items-center justify-center p-3 sm:p-6"
      dir={isRtl ? 'rtl' : 'ltr'}
      onClick={onClose}
    >
      <div
        className="w-full max-w-3xl max-h-[90vh] bg-white dark:bg-slate-900 rounded-3xl border border-slate-200 dark:border-slate-800 shadow-2xl flex flex-col overflow-hidden"
        onClick={(e) => e.stopPropagation()}
      >
        {/* Header */}
        <div className="p-5 sm:p-6 border-b border-slate-200 dark:border-slate-800 bg-gradient-to-r from-brand-teal-50/80 via-white to-brand-olive-50/60 dark:from-slate-900 dark:via-slate-900 dark:to-slate-850 flex items-start justify-between gap-4">
          <div className="flex items-center gap-3.5 min-w-0">
            <div className="w-13 h-13 rounded-2xl bg-gradient-to-br from-brand-teal-700 to-brand-teal-900 text-white font-black text-lg flex items-center justify-center shrink-0 shadow-md px-4 py-3">
              {(user.firstName?.[0] || 'S').toUpperCase()}
              {(user.lastName?.[0] || '').toUpperCase()}
            </div>
            <div className="min-w-0">
              <div className="flex items-center gap-2 flex-wrap">
                <h2 className="text-lg sm:text-xl font-black text-slate-900 dark:text-white truncate">
                  {user.firstName} {user.lastName}
                </h2>
                <span className="px-2 py-0.5 rounded-full text-[10px] font-black bg-brand-teal-100 dark:bg-brand-teal-950 text-brand-teal-800 dark:text-brand-teal-300 border border-brand-teal-200 dark:border-brand-teal-800">
                  {levelCode}
                </span>
                <span
                  className={`px-2 py-0.5 rounded-full text-[10px] font-bold uppercase ${
                    user.isActive !== false
                      ? 'bg-emerald-100 dark:bg-emerald-950 text-emerald-700 dark:text-emerald-300'
                      : 'bg-rose-100 dark:bg-rose-950 text-rose-700 dark:text-rose-300'
                  }`}
                >
                  {user.isActive !== false
                    ? t('Active', 'פעיל', 'نشط')
                    : t('Suspended', 'מושעה', 'موقوف')}
                </span>
              </div>
              <div className="flex items-center gap-3 flex-wrap mt-1 text-xs text-slate-500 dark:text-slate-400">
                <span className="inline-flex items-center gap-1">
                  <Mail className="w-3.5 h-3.5" />
                  {user.email}
                </span>
                {user.phone && (
                  <span className="inline-flex items-center gap-1 font-mono">
                    <Phone className="w-3.5 h-3.5" />
                    {user.phone}
                  </span>
                )}
              </div>
            </div>
          </div>

          <div className="flex items-center gap-2 shrink-0">
            {onEditProfile && (
              <button
                type="button"
                onClick={() => {
                  onClose();
                  onEditProfile(user);
                }}
                className="px-3 py-2 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-700 text-white text-xs font-bold inline-flex items-center gap-1.5 transition-colors"
              >
                <Edit2 className="w-3.5 h-3.5" />
                <span className="hidden sm:inline">{t('Edit / Package', 'עריכה / חבילה', 'تعديل / باقة')}</span>
              </button>
            )}
            <button
              type="button"
              onClick={onClose}
              className="p-2 rounded-xl bg-slate-100 dark:bg-slate-800 text-slate-500 hover:text-slate-900 dark:hover:text-white transition-colors"
              aria-label="Close"
            >
              <X className="w-5 h-5" />
            </button>
          </div>
        </div>

        {/* Body */}
        <div className="p-5 sm:p-6 overflow-y-auto space-y-5 flex-1">
          {isLoading ? (
            <div className="py-16 flex flex-col items-center justify-center gap-3 text-slate-500">
              <div className="w-8 h-8 rounded-full border-3 border-brand-teal-700 border-t-transparent animate-spin" />
              <p className="text-xs font-semibold">
                {t('Loading student profile & lessons...', 'טוען פרופיל ושיעורים...', 'جاري تحميل ملف الطالب والدروس...')}
              </p>
            </div>
          ) : isError ? (
            <div className="p-6 rounded-2xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-800 text-center space-y-2">
              <AlertCircle className="w-7 h-7 text-rose-500 mx-auto" />
              <p className="text-sm font-bold text-rose-700 dark:text-rose-300">
                {t(
                  'Could not load student schedule & balances.',
                  'לא ניתן לטעון את נתוני התלמיד.',
                  'تعذر تحميل جدول ودروس الطالب.'
                )}
              </p>
            </div>
          ) : (
            <>
              {/* 4 KPI Summary Cards */}
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-3">
                <div className="p-4 rounded-2xl bg-emerald-50/80 dark:bg-emerald-950/40 border border-emerald-200/80 dark:border-emerald-800/70">
                  <div className="flex items-center justify-between text-emerald-700 dark:text-emerald-300">
                    <span className="text-[11px] font-bold">
                      {t('Remaining Lessons', 'שיעורים שנותרו', 'الدروس المتبقية')}
                    </span>
                    <Sparkles className="w-4 h-4" />
                  </div>
                  <p className="text-2xl font-black text-emerald-900 dark:text-emerald-200 mt-1.5">
                    {remainingTotal}
                  </p>
                </div>

                <div className="p-4 rounded-2xl bg-sky-50/80 dark:bg-sky-950/40 border border-sky-200/80 dark:border-sky-800/70">
                  <div className="flex items-center justify-between text-sky-700 dark:text-sky-300">
                    <span className="text-[11px] font-bold">
                      {t('Upcoming Booked', 'שיעורים קרובים', 'الدروس القادمة')}
                    </span>
                    <Calendar className="w-4 h-4" />
                  </div>
                  <p className="text-2xl font-black text-sky-900 dark:text-sky-200 mt-1.5">
                    {upcomingLessons.length}
                  </p>
                </div>

                <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/80 border border-slate-200/80 dark:border-slate-700">
                  <div className="flex items-center justify-between text-slate-600 dark:text-slate-300">
                    <span className="text-[11px] font-bold">
                      {t('Completed', 'הושלמו', 'المكتملة')}
                    </span>
                    <CheckCircle2 className="w-4 h-4 text-emerald-500" />
                  </div>
                  <p className="text-2xl font-black text-slate-900 dark:text-white mt-1.5">
                    {completedCount}
                  </p>
                </div>

                <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/80 border border-slate-200/80 dark:border-slate-700">
                  <div className="flex items-center justify-between text-slate-600 dark:text-slate-300">
                    <span className="text-[11px] font-bold">
                      {t('Cancelled', 'בוטלו', 'الملغاة')}
                    </span>
                    <XCircle className="w-4 h-4 text-rose-500" />
                  </div>
                  <p className="text-2xl font-black text-slate-900 dark:text-white mt-1.5">
                    {cancelledCount}
                  </p>
                </div>
              </div>

              {/* Tabs */}
              <div className="flex items-center gap-1.5 p-1 rounded-2xl bg-slate-100 dark:bg-slate-800/90 border border-slate-200/70 dark:border-slate-700">
                {[
                  {
                    id: 'upcoming' as const,
                    label: `${t('Upcoming Lessons', 'שיעורים קרובים', 'الدروس القادمة')} (${upcomingLessons.length})`,
                    icon: Calendar,
                  },
                  {
                    id: 'past' as const,
                    label: `${t('Past Lessons', 'שיעורים קודמים', 'الدروس السابقة')} (${pastLessons.length})`,
                    icon: BookOpen,
                  },
                  {
                    id: 'quotas' as const,
                    label: `${t('Remaining & Packages', 'יתרה וחבילות', 'الرصيد والباقات')}`,
                    icon: Package,
                  },
                ].map((tab) => {
                  const Icon = tab.icon;
                  const active = activeTab === tab.id;
                  return (
                    <button
                      key={tab.id}
                      type="button"
                      onClick={() => setActiveTab(tab.id)}
                      className={`flex-1 py-2 px-3 rounded-xl text-xs font-extrabold transition-all flex items-center justify-center gap-1.5 ${
                        active
                          ? 'bg-brand-teal-800 text-white shadow-xs'
                          : 'text-slate-600 dark:text-slate-300 hover:text-slate-900 dark:hover:text-white'
                      }`}
                    >
                      <Icon className="w-3.5 h-3.5 shrink-0" />
                      <span className="truncate">{tab.label}</span>
                    </button>
                  );
                })}
              </div>

              {/* Tab Content */}
              {activeTab === 'upcoming' && (
                <div className="space-y-2.5">
                  {upcomingLessons.length === 0 ? (
                    <div className="p-8 rounded-2xl border border-dashed border-slate-300 dark:border-slate-700 text-center text-slate-500 dark:text-slate-400">
                      <Calendar className="w-7 h-7 mx-auto mb-2 opacity-50" />
                      <p className="text-sm font-bold">
                        {t(
                          'No upcoming lessons booked.',
                          'אין שיעורים קרובים מוזמנים.',
                          'لا توجد دروس قادمة محجوزة حالياً.'
                        )}
                      </p>
                    </div>
                  ) : (
                    upcomingLessons.map((l) => renderLessonRow(l, true))
                  )}
                </div>
              )}

              {activeTab === 'past' && (
                <div className="space-y-2.5">
                  {pastLessons.length === 0 ? (
                    <div className="p-8 rounded-2xl border border-dashed border-slate-300 dark:border-slate-700 text-center text-slate-500 dark:text-slate-400">
                      <BookOpen className="w-7 h-7 mx-auto mb-2 opacity-50" />
                      <p className="text-sm font-bold">
                        {t(
                          'No previous lessons recorded yet.',
                          'אין עדיין היסטוריית שיעורים.',
                          'لا توجد دروس سابقة مسجلة بعد.'
                        )}
                      </p>
                    </div>
                  ) : (
                    pastLessons.map((l) => renderLessonRow(l, false))
                  )}
                </div>
              )}

              {activeTab === 'quotas' && (
                <div className="space-y-4">
                  {/* Session Balances by Type */}
                  <div>
                    <h3 className="text-xs font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400 mb-2 flex items-center gap-1.5">
                      <Layers className="w-3.5 h-3.5" />
                      {t('Remaining Session Credits', 'יתרת מפגשים לפי סוג', 'رصيد الحصص المتبقية')}
                    </h3>
                    {sessionBalances.length === 0 ? (
                      <p className="text-xs text-slate-500 dark:text-slate-400 p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/60">
                        {t(
                          'No session credit balances assigned yet.',
                          'אין יתרת מפגשים זמינה.',
                          'لا يوجد رصيد حصص مضاف حالياً.'
                        )}
                      </p>
                    ) : (
                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                        {sessionBalances.map((sb: any) => (
                          <div
                            key={sb.id || sb.sessionTypeId}
                            className="p-3.5 rounded-2xl bg-slate-50 dark:bg-slate-800/70 border border-slate-200/80 dark:border-slate-700 flex items-center justify-between"
                          >
                            <div>
                              <p className="font-bold text-sm text-slate-900 dark:text-white">
                                {sb.sessionType?.nameEn ||
                                  sb.sessionType?.name ||
                                  `${sb.sessionType?.durationMinutes || 25} min`}
                              </p>
                              {sb.sessionType?.durationMinutes && (
                                <p className="text-[11px] text-slate-500 dark:text-slate-400">
                                  {sb.sessionType.durationMinutes} {t('min', 'דק׳', 'دقيقة')}
                                </p>
                              )}
                            </div>
                            <span className="px-3 py-1 rounded-full text-sm font-black bg-emerald-100 dark:bg-emerald-950 text-emerald-700 dark:text-emerald-300">
                              {sb.balance ?? 0} {t('left', 'נותרו', 'متبقي')}
                            </span>
                          </div>
                        ))}
                      </div>
                    )}
                  </div>

                  {/* Assigned Packages */}
                  <div>
                    <h3 className="text-xs font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400 mb-2 flex items-center gap-1.5">
                      <Package className="w-3.5 h-3.5" />
                      {t('Packages History', 'היסטוריית חבילות', 'الباقات المشترك بها')}
                    </h3>
                    {(data?.packages || []).length === 0 ? (
                      <p className="text-xs text-slate-500 dark:text-slate-400 p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/60">
                        {t('No packages assigned.', 'אין חבילות פעילות.', 'لا توجد باقات مضافة.')}
                      </p>
                    ) : (
                      <div className="space-y-2.5">
                        {(data?.packages || []).map((pkg: any) => {
                          const total = Number(pkg.lessonsTotal || 0);
                          const used = Number(pkg.lessonsUsed || 0);
                          const rem = Math.max(0, total - used);
                          const pct = total > 0 ? Math.min(100, Math.round((used / total) * 100)) : 0;
                          return (
                            <div
                              key={pkg.id}
                              className="p-3.5 rounded-2xl bg-slate-50 dark:bg-slate-800/70 border border-slate-200/80 dark:border-slate-700 space-y-2"
                            >
                              <div className="flex items-center justify-between gap-2">
                                <span className="font-bold text-sm text-slate-900 dark:text-white">
                                  {pkg.package?.name || t('Package', 'חבילה', 'باقة')}
                                </span>
                                <span
                                  className={`px-2 py-0.5 rounded-full text-[10px] font-extrabold uppercase ${
                                    pkg.status === 'ACTIVE'
                                      ? 'bg-emerald-100 dark:bg-emerald-950 text-emerald-700 dark:text-emerald-300'
                                      : 'bg-slate-200 dark:bg-slate-700 text-slate-600 dark:text-slate-300'
                                  }`}
                                >
                                  {pkg.status || 'ACTIVE'}
                                </span>
                              </div>
                              <div className="flex items-center justify-between text-xs text-slate-600 dark:text-slate-400">
                                <span>
                                  {used}/{total} {t('used', 'נוצלו', 'مستخدم')} •{' '}
                                  <strong className="text-emerald-700 dark:text-emerald-300">
                                    {rem} {t('remaining', 'נותרו', 'متبقي')}
                                  </strong>
                                </span>
                                {pkg.endDate && (
                                  <span>
                                    {t('Expires', 'בתוקף עד', 'تنتهي')}:{' '}
                                    {new Date(pkg.endDate).toLocaleDateString(locale)}
                                  </span>
                                )}
                              </div>
                              <div className="h-2 rounded-full bg-slate-200 dark:bg-slate-700 overflow-hidden">
                                <div
                                  className="h-full rounded-full bg-brand-teal-700 dark:bg-brand-teal-400 transition-all"
                                  style={{ width: `${pct}%` }}
                                />
                              </div>
                            </div>
                          );
                        })}
                      </div>
                    )}
                  </div>
                </div>
              )}
            </>
          )}
        </div>
      </div>
    </div>
  );
};
