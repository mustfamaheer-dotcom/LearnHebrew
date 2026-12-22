import React, { useState, useEffect } from 'react';
import { useQuery, useMutation, useQueryClient } from '@tanstack/react-query';
import { levelExamsApi } from '../../lib/enterpriseApi';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { toast } from '../../store/toastStore';
import { Award, Layers, Clock, CheckCircle, AlertCircle, X, Upload, RefreshCw } from 'lucide-react';

interface Props {
  isOpen: boolean;
  onClose: () => void;
  initialTab?: 'packages' | 'exams';
}

export const StudentExamsAndWalletModal: React.FC<Props> = ({ isOpen, onClose, initialTab = 'packages' }) => {
  const queryClient = useQueryClient();
  const { language } = useTranslation();
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const [activeTab, setActiveTab] = useState<'packages' | 'exams'>(initialTab);
  const [activeAttempt, setActiveAttempt] = useState<any | null>(null);
  const [examAnswers, setExamAnswers] = useState<Record<string, string>>({});

  // Student Payment Proof Upload State
  const [selectedPkgId, setSelectedPkgId] = useState<string>('');
  const [paymentFile, setPaymentFile] = useState<File | null>(null);
  const [paymentNotes, setPaymentNotes] = useState<string>('');

  useEffect(() => {
    if (isOpen && initialTab) {
      setActiveTab(initialTab);
      setActiveAttempt(null);
    }
  }, [isOpen, initialTab]);

  const { data: availablePackages = [] } = useQuery({
    queryKey: ['publicPackagesForStudent'],
    queryFn: async () => {
      const res = await api.get('/packages');
      return res.data?.packages || (Array.isArray(res.data) ? res.data : []);
    },
    enabled: isOpen && activeTab === 'packages',
  });

  const submitPaymentProofMutation = useMutation({
    mutationFn: async () => {
      if (!selectedPkgId) throw new Error(isAr ? 'اختر باقة أولاً' : isHe ? 'בחר חבילה תחילה' : 'Select a package first');
      if (!paymentFile) throw new Error(isAr ? 'أرفق صورة إثبات الدفع' : isHe ? 'צרף צילום מסך של התשלום' : 'Attach a payment screenshot');
      const fd = new FormData();
      fd.append('packageId', selectedPkgId);
      fd.append('screenshot', paymentFile);
      if (paymentNotes.trim()) fd.append('notes', paymentNotes.trim());
      const res = await api.post('/payments/my-submission', fd, {
        headers: { 'Content-Type': 'multipart/form-data' },
      });
      return res.data;
    },
    onSuccess: () => {
      setPaymentFile(null);
      setPaymentNotes('');
      setSelectedPkgId('');
      queryClient.invalidateQueries({ queryKey: ['student-dashboard-wallet'] });
      toast.success(
        isAr
          ? 'تم إرسال إثبات الدفع للمراجعة بنجاح!'
          : isHe
          ? 'אישור התשלום נשלח לאישור מנהל!'
          : 'Payment proof submitted for admin review!'
      );
    },
    onError: (err: any) => {
      toast.error(err?.response?.data?.error || err?.message || 'Failed to upload payment proof');
    },
  });

  const { data: dashboardData } = useQuery({
    queryKey: ['student-dashboard-wallet'],
    queryFn: async () => {
      const res = await api.get('/students/me/dashboard');
      return res.data;
    },
    enabled: isOpen,
  });

  const { data: studentExams = [] } = useQuery({
    queryKey: ['student-exams'],
    queryFn: levelExamsApi.getMyExams,
    enabled: isOpen,
  });

  const submitExamMutation = useMutation({
    mutationFn: (attemptId: string) =>
      levelExamsApi.submitExam(attemptId, examAnswers),
    onSuccess: (data: any) => {
      queryClient.invalidateQueries({ queryKey: ['student-exams'] });
      queryClient.invalidateQueries({ queryKey: ['student-dashboard-wallet'] });
      if (data.passed) {
        toast.success(
          language === 'he'
            ? `🎉 כל הכבוד! קיבלת ציון של ${data.score}% ועלית לרמה הבאה!`
            : `🎉 Congratulations! You scored ${data.score}% and advanced to the next level!`
        );
      } else {
        toast.error(
          language === 'he'
            ? `המבחן הסתיים. ציון: ${data.score}%. (ציון מעבר נדרש: ${data.exam?.passingScore || 70}%)`
            : `Exam completed. Score: ${data.score}%. (Passing score required: ${data.exam?.passingScore || 70}%)`
        );
      }
      setActiveAttempt(null);
    },
    onError: (err: any) =>
      toast.error(
        err.response?.data?.message || (language === 'he' ? 'שגיאה בהגשת המבחן' : 'Submission failed')
      ),
  });

  if (!isOpen) return null;

  const sessionBalances = dashboardData?.sessionBalances || [];

  return (
    <div className="fixed inset-0 z-50 bg-black/60 backdrop-blur-sm flex items-center justify-center p-4">
      <div className="bg-white dark:bg-slate-900 rounded-3xl max-w-2xl w-full p-6 shadow-2xl border border-slate-200 dark:border-slate-800 space-y-6 max-h-[90vh] overflow-y-auto">
        <div className="flex justify-between items-center pb-4 border-b border-slate-100 dark:border-slate-800">
          <div className="flex items-center gap-2">
            <button
              onClick={() => { setActiveTab('packages'); setActiveAttempt(null); }}
              className={`px-4 py-2 rounded-xl text-xs sm:text-sm font-bold transition ${
                activeTab === 'packages'
                  ? 'bg-brand-teal-800 text-white shadow-sm'
                  : 'text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800'
              }`}
            >
              {language === 'he' ? 'חבילות שיעורים ומכסות' : 'Session Packages & Quotas'}
            </button>
            <button
              onClick={() => setActiveTab('exams')}
              className={`px-4 py-2 rounded-xl text-xs sm:text-sm font-bold transition ${
                activeTab === 'exams'
                  ? 'bg-brand-teal-800 text-white shadow-sm'
                  : 'text-slate-600 dark:text-slate-300 hover:bg-slate-100 dark:hover:bg-slate-800'
              }`}
            >
              {language === 'he'
                ? `מבחני מעבר רמה (${studentExams.length})`
                : `Level Progression Exams (${studentExams.length})`}
            </button>
          </div>
          <button onClick={onClose} className="p-1 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-slate-200">
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Tab 1: Session Packages */}
        {activeTab === 'packages' && (
          <div className="space-y-4">
            <div>
              <h3 className="font-bold text-lg text-slate-900 dark:text-white flex items-center gap-2">
                <Layers className="w-5 h-5 text-brand-teal-600 dark:text-brand-teal-400" />
                <span>{language === 'he' ? 'מכסות שיעורים פעילות' : 'Active Session Quotas'}</span>
              </h3>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-1">
                {language === 'he'
                  ? 'השיעורים שנקבעו מנוכים ממכסת החבילה הפעילה שלך. החבילות תקפות עד 30 יום מיום הרכישה.'
                  : 'Your lessons are deducted from your active package sessions. Packages remain valid for up to 30 days.'}
              </p>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              {sessionBalances.map((sb: any) => (
                <div
                  key={sb.id}
                  className="p-4 rounded-2xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-850/60 space-y-2 shadow-2xs"
                >
                  <div className="flex justify-between items-center">
                    <span className="font-bold text-slate-900 dark:text-white">
                      {language === 'he'
                        ? sb.sessionType?.labelHe || sb.sessionType?.labelEn || sb.sessionType?.name
                        : sb.sessionType?.labelEn || sb.sessionType?.name}
                    </span>
                    <span className="text-2xl font-black text-brand-teal-700 dark:text-brand-teal-300">
                      {sb.balance}
                    </span>
                  </div>
                  <div className="text-xs text-slate-500 dark:text-slate-400 flex items-center justify-between">
                    <span>
                      {language === 'he'
                        ? `משך שיעור: ${sb.sessionType?.durationMinutes} דק׳`
                        : `Duration: ${sb.sessionType?.durationMinutes} mins`}
                    </span>
                    {sb.expiresAt && (
                      <span className="text-amber-600 dark:text-amber-400 font-semibold">
                        {language === 'he'
                          ? `תוקף עד: ${new Date(sb.expiresAt).toLocaleDateString('he-IL')}`
                          : `Expires: ${new Date(sb.expiresAt).toLocaleDateString()}`}
                      </span>
                    )}
                  </div>
                </div>
              ))}
              {sessionBalances.length === 0 && (
                <div className="col-span-2 p-8 text-center text-slate-400 border border-dashed rounded-2xl">
                  {language === 'he'
                    ? 'אין כרגע חבילות שיעורים פעילות. העלה אישור תשלום למטה לרכישת חבילה.'
                    : isAr
                    ? 'لا توجد باقات نشطة حالياً. يمكنك رفع إثبات الدفع أدناه لتفعيل باقة.'
                    : 'No active session packages yet. Upload payment proof below to activate a package.'}
                </div>
              )}
            </div>

            {/* Student Self-Service Payment Proof Upload */}
            <div className="p-4 sm:p-5 rounded-2xl border border-brand-teal-200/70 dark:border-brand-teal-800/60 bg-brand-teal-50/40 dark:bg-slate-800/50 space-y-3.5">
              <div className="flex items-center gap-2">
                <Upload className="w-4 h-4 text-brand-teal-700 dark:text-brand-teal-400" />
                <h4 className="font-bold text-sm text-slate-900 dark:text-white">
                  {isAr ? 'رفع إثبات الدفع لتفعيل باقة' : isHe ? 'העלאת אישור תשלום להפעלת חבילה' : 'Upload Payment Proof'}
                </h4>
              </div>
              <p className="text-[11px] text-slate-500 dark:text-slate-400">
                {isAr
                  ? 'اختر الباقة وأرفق لقطة شاشة للتحويل البنكي أو Bit ليتم تفعيل الحصص بعد مراجعة الإدارة.'
                  : isHe
                  ? 'בחר חבילה וצרף צילום מסך של התשלום (העברה / Bit). המכסה תופעל מיד לאחר אישור המנהל.'
                  : 'Select your package and attach a transfer/Bit confirmation screenshot. Sessions activate once approved by Admin.'}
              </p>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <select
                  value={selectedPkgId}
                  onChange={(e) => setSelectedPkgId(e.target.value)}
                  className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-xs font-semibold text-slate-800 dark:text-slate-100"
                >
                  <option value="">{isAr ? 'اختر الباقة...' : isHe ? 'בחר חבילה...' : 'Select package...'}</option>
                  {availablePackages.map((pkg: any) => (
                    <option key={pkg.id} value={pkg.id}>
                      {pkg.name} ({pkg.totalLessons || pkg.lessonsCount || 0} {isAr ? 'حصص' : isHe ? 'שיעורים' : 'lessons'} — ₪{pkg.priceIls})
                    </option>
                  ))}
                </select>

                <label className="w-full px-3 py-2 rounded-xl border border-dashed border-brand-teal-400 dark:border-brand-teal-600 bg-white dark:bg-slate-900 text-xs font-bold text-brand-teal-700 dark:text-brand-teal-300 flex items-center justify-center gap-2 cursor-pointer hover:bg-brand-teal-50 dark:hover:bg-slate-800 transition truncate">
                  <Upload className="w-3.5 h-3.5 shrink-0" />
                  <span className="truncate">
                    {paymentFile ? paymentFile.name : isAr ? 'اختر صورة الإيصال' : isHe ? 'בחר צילום מסך' : 'Choose Screenshot'}
                  </span>
                  <input
                    type="file"
                    accept="image/*,.pdf"
                    className="hidden"
                    onChange={(e) => setPaymentFile(e.target.files?.[0] || null)}
                  />
                </label>
              </div>

              <input
                type="text"
                value={paymentNotes}
                onChange={(e) => setPaymentNotes(e.target.value)}
                placeholder={isAr ? 'ملاحظات اختيارية (رقم مرجعي، Bit، تحويل بنكي...)' : isHe ? 'הערות אופציונליות (מספר אסמכתא / Bit...)' : 'Optional notes (Bit, bank transfer reference...)'}
                className="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-900 text-xs text-slate-800 dark:text-slate-100"
              />

              <button
                type="button"
                disabled={!selectedPkgId || !paymentFile || submitPaymentProofMutation.isPending}
                onClick={() => submitPaymentProofMutation.mutate()}
                className="w-full sm:w-auto px-5 py-2.5 rounded-xl bg-brand-teal-800 hover:bg-brand-teal-900 text-white text-xs font-bold flex items-center justify-center gap-2 disabled:opacity-50 transition cursor-pointer"
              >
                {submitPaymentProofMutation.isPending ? (
                  <RefreshCw className="w-3.5 h-3.5 animate-spin" />
                ) : (
                  <Upload className="w-3.5 h-3.5" />
                )}
                <span>{isAr ? 'إرسال إثبات الدفع' : isHe ? 'שלח אישור תשלום' : 'Submit Payment Proof'}</span>
              </button>
            </div>
          </div>
        )}

        {/* Tab 2: Level Progression Exams */}
        {activeTab === 'exams' && !activeAttempt && (
          <div className="space-y-4">
            <div>
              <h3 className="font-bold text-lg text-slate-900 dark:text-white flex items-center gap-2">
                <Award className="w-5 h-5 text-amber-500" />
                <span>{language === 'he' ? 'מבחני מעבר רמה פתוחים' : 'Unlocked Level Advancement Exams'}</span>
              </h3>
              <p className="text-xs text-slate-500 dark:text-slate-400 mt-1">
                {language === 'he'
                  ? 'כאשר המורה שלך מסיים את נושאי הרמה, נפתח עבורך מבחן המעבר הרשמי. עומד לרשותך ניסיון 1 בלבד להשלימו!'
                  : 'When your teacher completes your level topics, they unlock the official progression exam. You have 1 attempt to complete it!'}
              </p>
            </div>

            <div className="space-y-3">
              {studentExams.map((att: any) => (
                <div
                  key={att.id}
                  className="p-4 rounded-2xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900 flex items-center justify-between shadow-sm"
                >
                  <div>
                    <span className="text-xs font-bold uppercase tracking-wider text-amber-600 dark:text-amber-400">
                      {language === 'he'
                        ? `רמת יעד: ${att.exam?.level?.labelHe || att.exam?.level?.labelEn}`
                        : `Target Level: ${att.exam?.level?.labelEn}`}
                    </span>
                    <h4 className="font-bold text-slate-900 dark:text-white">
                      {language === 'he' ? att.exam?.titleHe || att.exam?.title : att.exam?.title}
                    </h4>
                    <div className="text-xs text-slate-500 mt-1">
                      {language === 'he' ? 'סטטוס: ' : 'Status: '}
                      <span className="font-semibold text-slate-700 dark:text-slate-300">
                        {att.status === 'PENDING'
                          ? (language === 'he' ? 'ממתין לביצוע' : 'PENDING')
                          : (language === 'he' ? 'הושלם' : 'COMPLETED')}
                      </span>
                      {att.score !== null && (
                        <span>
                          {' • '}
                          {language === 'he' ? `ציון: ${att.score}%` : `Score: ${att.score}%`}
                          {' ('}
                          {att.passed
                            ? (language === 'he' ? 'עבר בהצלחה ✅' : 'PASSED ✅')
                            : (language === 'he' ? 'לא עבר ⚠️' : 'NOT PASSED ⚠️')}
                          {')'}
                        </span>
                      )}
                    </div>
                  </div>

                  {att.status === 'PENDING' ? (
                    <button
                      onClick={() => setActiveAttempt(att)}
                      className="px-5 py-2.5 bg-amber-600 hover:bg-amber-700 text-white rounded-xl text-xs font-bold shadow-sm transition active:scale-95"
                    >
                      {language === 'he' ? 'התחל מבחן (ניסיון 1)' : 'Start Exam (1 Attempt)'}
                    </button>
                  ) : (
                    <span className="px-3 py-1 bg-slate-100 dark:bg-slate-800 text-slate-500 text-xs font-bold rounded-full">
                      {language === 'he' ? 'הניסיון הושלם' : 'Attempt Completed'}
                    </span>
                  )}
                </div>
              ))}
              {studentExams.length === 0 && (
                <div className="p-8 text-center text-slate-400 border border-dashed rounded-2xl">
                  {language === 'he'
                    ? 'אין מבחנים פתוחים כרגע. המשך בלימודים הרגילים ובקש מהמורה שלך כשתרגיש מוכן!'
                    : "No exams unlocked currently. Continue your regular sessions and ask your teacher when you're ready!"}
                </div>
              )}
            </div>
          </div>
        )}

        {/* Live Exam Mode */}
        {activeAttempt && (
          <div className="space-y-6">
            <div className="p-4 bg-amber-50 dark:bg-amber-950/40 rounded-2xl border border-amber-200 dark:border-amber-800/40">
              <h4 className="font-bold text-amber-900 dark:text-amber-200 text-sm">
                {language === 'he'
                  ? `מבחן בעיצומו: ${activeAttempt.exam?.titleHe || activeAttempt.exam?.title}`
                  : `Exam In Progress: ${activeAttempt.exam?.title}`}
              </h4>
              <p className="text-xs text-amber-700 dark:text-amber-300 mt-0.5">
                {language === 'he'
                  ? `ענה על כל שאלה בקפידה. ציון המעבר הוא ${activeAttempt.exam?.passingScore}%.`
                  : `Answer each question carefully. Pass mark is ${activeAttempt.exam?.passingScore}%.`}
              </p>
            </div>

            <div className="space-y-6">
              {(activeAttempt.exam?.questions as any[] || []).map((q, idx) => (
                <div key={q.id} className="p-4 rounded-2xl border border-slate-200 dark:border-slate-800 space-y-3">
                  <div className="font-bold text-sm text-slate-900 dark:text-white">
                    {language === 'he'
                      ? `שאלה ${idx + 1}: ${q.questionHe || q.questionEn}`
                      : `Question ${idx + 1}: ${q.questionEn}`}
                  </div>

                  <div className="space-y-2 pt-1">
                    {(q.options || []).map((opt: string) => (
                      <label
                        key={opt}
                        className={`flex items-center gap-3 p-2.5 rounded-xl border text-xs font-medium cursor-pointer transition ${
                          examAnswers[q.id] === opt
                            ? 'border-amber-500 bg-amber-50 dark:bg-amber-950/40 text-amber-900 dark:text-amber-200'
                            : 'border-slate-200 dark:border-slate-800 hover:bg-slate-50 dark:hover:bg-slate-800/40'
                        }`}
                      >
                        <input
                          type="radio"
                          name={`q_${q.id}`}
                          value={opt}
                          checked={examAnswers[q.id] === opt}
                          onChange={() => setExamAnswers({ ...examAnswers, [q.id]: opt })}
                          className="text-amber-600 focus:ring-amber-500"
                        />
                        <span>{opt}</span>
                      </label>
                    ))}
                  </div>
                </div>
              ))}
            </div>

            <div className="flex justify-between items-center pt-4 border-t border-slate-100 dark:border-slate-800">
              <button
                onClick={() => setActiveAttempt(null)}
                className="px-4 py-2 border border-slate-200 dark:border-slate-800 rounded-xl text-xs font-semibold hover:bg-slate-50 dark:hover:bg-slate-800"
              >
                {language === 'he' ? 'יציאה ללא הגשה' : 'Exit Without Submitting'}
              </button>
              <button
                onClick={() => submitExamMutation.mutate(activeAttempt.id)}
                disabled={submitExamMutation.isPending}
                className="px-6 py-2.5 bg-brand-olive-500 hover:bg-brand-olive-400 text-slate-950 rounded-xl text-sm font-bold shadow-sm transition active:scale-95 disabled:opacity-50"
              >
                {submitExamMutation.isPending
                  ? (language === 'he' ? 'בודק מבחן...' : 'Grading Exam...')
                  : (language === 'he' ? 'הגש מבחן' : 'Submit Exam')}
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
};
