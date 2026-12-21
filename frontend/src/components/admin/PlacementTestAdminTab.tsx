import React, { useState, useEffect } from 'react';
import { api } from '../../lib/api';
import { useAuthStore } from '../../store/authStore';
import { confirmDialog } from '../../store/confirmDialogStore';
import { toast } from '../../store/toastStore';
import {
  FileText,
  Search,
  RotateCcw,
  UserPlus,
  Eye,
  CheckCircle2,
  Plus,
  Edit2,
  Trash2,
  Award,
  RefreshCw,
  ExternalLink,
  Copy,
  Check,
  Globe,
  Clock,
  ShieldAlert,
  Layers,
} from 'lucide-react';

interface PlacementAssessment {
  id: string;
  slug: string;
  title: string;
  titleHe?: string | null;
  titleAr?: string | null;
  description?: string | null;
  descriptionHe?: string | null;
  descriptionAr?: string | null;
  targetLanguage: string; // 'en' | 'he' | 'ar'
  durationMinutes: number;
  maxMistakes: number;
  isActive: boolean;
  isDefault: boolean;
  sortOrder: number;
  questionCount: number;
  submissionCount: number;
}

interface Submission {
  id: string;
  assessmentId?: string | null;
  targetLanguage?: string;
  assessment?: {
    id: string;
    slug: string;
    title: string;
    titleHe?: string | null;
    titleAr?: string | null;
    targetLanguage: string;
  } | null;
  firstName: string;
  lastName: string;
  email: string;
  phone: string;
  nativeLanguage: string;
  score: number;
  totalQuestions: number;
  wrongCount: number;
  stoppedEarly: boolean;
  evaluatedLevel: string;
  timeSpentSeconds: number | null;
  answers: any[];
  status: string;
  convertedToStudent: boolean;
  convertedStudentId: string | null;
  createdAt: string;
}

interface Question {
  id: string;
  assessmentId?: string | null;
  orderNumber: number;
  questionText: string;
  questionTextHe?: string | null;
  questionTextAr?: string | null;
  optionA: string;
  optionAHe?: string | null;
  optionAAr?: string | null;
  optionB: string;
  optionBHe?: string | null;
  optionBAr?: string | null;
  optionC: string;
  optionCHe?: string | null;
  optionCAr?: string | null;
  optionD: string;
  optionDHe?: string | null;
  optionDAr?: string | null;
  correctOption: string;
  level: string;
  explanation: string | null;
  explanationHe?: string | null;
  explanationAr?: string | null;
  isActive: boolean;
}

const getLangMeta = (code?: string) => {
  switch ((code || 'en').toLowerCase()) {
    case 'he':
      return { flag: '🇮🇱', label: 'Hebrew', badge: 'bg-indigo-100 text-indigo-800 dark:bg-indigo-950/60 dark:text-indigo-300 border-indigo-200 dark:border-indigo-800', isRTL: true };
    case 'ar':
      return { flag: '🇸🇦', label: 'Arabic', badge: 'bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300 border-emerald-200 dark:border-emerald-800', isRTL: true };
    default:
      return { flag: '🇺🇸', label: 'English', badge: 'bg-blue-100 text-blue-800 dark:bg-blue-950/60 dark:text-blue-300 border-blue-200 dark:border-blue-800', isRTL: false };
  }
};

export const PlacementTestAdminTab: React.FC = () => {
  const language = useAuthStore((s) => s.language);

  const [activeSubTab, setActiveSubTab] = useState<'submissions' | 'questions'>('submissions');

  // Assessments State
  const [assessments, setAssessments] = useState<PlacementAssessment[]>([]);
  const [loadingAssessments, setLoadingAssessments] = useState(false);
  const [selectedAssessmentId, setSelectedAssessmentId] = useState<string>('');
  const [copiedId, setCopiedId] = useState<string | null>(null);

  // Create / Edit Assessment Modal
  const [assessmentModalOpen, setAssessmentModalOpen] = useState(false);
  const [editingAssessment, setEditingAssessment] = useState<PlacementAssessment | null>(null);
  const [savingAssessment, setSavingAssessment] = useState(false);
  const [assessmentForm, setAssessmentForm] = useState({
    title: '',
    titleHe: '',
    titleAr: '',
    description: '',
    targetLanguage: 'he' as 'en' | 'he' | 'ar',
    durationMinutes: 20,
    maxMistakes: 4,
    isActive: true,
    isDefault: false,
  });

  // Submissions State
  const [submissions, setSubmissions] = useState<Submission[]>([]);
  const [loadingSubmissions, setLoadingSubmissions] = useState(false);
  const [search, setSearch] = useState('');
  const [levelFilter, setLevelFilter] = useState('ALL');
  const [submissionAssessmentFilter, setSubmissionAssessmentFilter] = useState('ALL');
  const [selectedSubmission, setSelectedSubmission] = useState<Submission | null>(null);
  const [actionLoadingId, setActionLoadingId] = useState<string | null>(null);

  // Questions State
  const [questions, setQuestions] = useState<Question[]>([]);
  const [loadingQuestions, setLoadingQuestions] = useState(false);
  const [questionModalOpen, setQuestionModalOpen] = useState(false);
  const [editingQuestion, setEditingQuestion] = useState<Question | null>(null);
  const [modalLang, setModalLang] = useState<'en' | 'he' | 'ar'>('en');
  const [questionForm, setQuestionForm] = useState({
    orderNumber: 1,
    questionText: '',
    questionTextHe: '',
    questionTextAr: '',
    optionA: '',
    optionAHe: '',
    optionAAr: '',
    optionB: '',
    optionBHe: '',
    optionBAr: '',
    optionC: '',
    optionCHe: '',
    optionCAr: '',
    optionD: '',
    optionDHe: '',
    optionDAr: '',
    correctOption: 'A',
    level: 'A1',
    explanation: '',
    explanationHe: '',
    explanationAr: '',
    isActive: true,
  });

  const selectedAssessment =
    assessments.find((a) => a.id === selectedAssessmentId) || assessments[0] || null;
  const selectedLangMeta = getLangMeta(selectedAssessment?.targetLanguage);

  // Fetch Assessments
  const fetchAssessments = async () => {
    setLoadingAssessments(true);
    try {
      const res = await api.get('/placement-test/admin/assessments');
      const list: PlacementAssessment[] = res.data?.assessments || [];
      setAssessments(list);
      if (list.length > 0 && (!selectedAssessmentId || !list.some((a) => a.id === selectedAssessmentId))) {
        setSelectedAssessmentId(list[0].id);
      }
    } catch (err) {
      console.error('Failed to load assessments:', err);
    } finally {
      setLoadingAssessments(false);
    }
  };

  // Fetch Submissions
  const fetchSubmissions = async () => {
    setLoadingSubmissions(true);
    try {
      const res = await api.get('/placement-test/submissions', {
        params: {
          search: search || undefined,
          level: levelFilter !== 'ALL' ? levelFilter : undefined,
          assessmentId: submissionAssessmentFilter !== 'ALL' ? submissionAssessmentFilter : undefined,
        },
      });
      setSubmissions(res.data?.submissions || []);
    } catch (err) {
      console.error('Failed to load submissions:', err);
    } finally {
      setLoadingSubmissions(false);
    }
  };

  // Fetch Questions for selected assessment
  const fetchQuestions = async (assessmentId?: string) => {
    const targetId = assessmentId ?? selectedAssessmentId;
    setLoadingQuestions(true);
    try {
      const res = await api.get('/placement-test/questions', {
        params: targetId ? { assessmentId: targetId } : undefined,
      });
      setQuestions(res.data?.questions || []);
    } catch (err) {
      console.error('Failed to load questions:', err);
    } finally {
      setLoadingQuestions(false);
    }
  };

  useEffect(() => {
    fetchAssessments();
  }, []);

  useEffect(() => {
    if (activeSubTab === 'submissions') {
      fetchSubmissions();
    } else if (selectedAssessmentId) {
      fetchQuestions(selectedAssessmentId);
    }
  }, [activeSubTab, levelFilter, submissionAssessmentFilter, selectedAssessmentId]);

  // Copy direct assessment link
  const handleCopyDirectLink = (a: PlacementAssessment) => {
    const url = `${window.location.origin}/placement-test?assessment=${a.slug}`;
    navigator.clipboard?.writeText(url);
    setCopiedId(a.id);
    setTimeout(() => setCopiedId(null), 2000);
  };

  // Open Create Assessment Modal
  const openNewAssessmentModal = () => {
    setEditingAssessment(null);
    setAssessmentForm({
      title: '',
      titleHe: '',
      titleAr: '',
      description: '',
      targetLanguage: 'he',
      durationMinutes: 20,
      maxMistakes: 4,
      isActive: true,
      isDefault: false,
    });
    setAssessmentModalOpen(true);
  };

  // Open Edit Assessment Modal
  const openEditAssessmentModal = (a: PlacementAssessment) => {
    setEditingAssessment(a);
    setAssessmentForm({
      title: a.title,
      titleHe: a.titleHe || '',
      titleAr: a.titleAr || '',
      description: a.description || '',
      targetLanguage: (['en', 'he', 'ar'].includes(a.targetLanguage)
        ? a.targetLanguage
        : 'en') as 'en' | 'he' | 'ar',
      durationMinutes: a.durationMinutes || 20,
      maxMistakes: a.maxMistakes || 4,
      isActive: a.isActive,
      isDefault: a.isDefault,
    });
    setAssessmentModalOpen(true);
  };

  // Save Assessment
  const handleSaveAssessment = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!assessmentForm.title.trim()) return;
    setSavingAssessment(true);
    try {
      if (editingAssessment) {
        await api.put(`/placement-test/admin/assessments/${editingAssessment.id}`, assessmentForm);
      } else {
        const res = await api.post('/placement-test/admin/assessments', assessmentForm);
        if (res.data?.assessment?.id) {
          setSelectedAssessmentId(res.data.assessment.id);
          setActiveSubTab('questions');
        }
      }
      setAssessmentModalOpen(false);
      setEditingAssessment(null);
      await fetchAssessments();
      toast.success(editingAssessment ? 'Assessment updated successfully!' : 'Assessment created successfully!');
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to save assessment.');
    } finally {
      setSavingAssessment(false);
    }
  };

  // Delete Assessment
  const handleDeleteAssessment = async (a: PlacementAssessment) => {
    const confirmed = await confirmDialog({
      title: 'Delete Assessment',
      titleHe: 'מחיקת מבחן רמה',
      message: `Delete "${a.title}" and all ${a.questionCount} of its questions? Candidate submission history will be preserved.`,
      messageHe: `למחוק את "${a.title}" ואת כל ${a.questionCount} השאלות שלו? היסטוריית הנבחנים תישמר.`,
      confirmText: 'Delete',
      confirmTextHe: 'מחק',
      variant: 'danger',
    });
    if (!confirmed) return;
    try {
      await api.delete(`/placement-test/admin/assessments/${a.id}`);
      toast.success(`"${a.title}" deleted successfully.`);
      await fetchAssessments();
      if (activeSubTab === 'submissions') fetchSubmissions();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to delete assessment.');
    }
  };

  // Action: Allow Retake
  const handleAllowRetake = async (sub: Submission) => {
    const confirmed = await confirmDialog({
      title: 'Allow Retake',
      titleHe: 'פתיחת ניסיון חוזר',
      message: `Allow a new placement test attempt for ${sub.firstName} ${sub.lastName} (${sub.email})?`,
      messageHe: `לאפשר ניסיון נוסף במבחן הרמה עבור ${sub.firstName} ${sub.lastName} (${sub.email})?`,
      confirmText: 'Unlock Retake',
      confirmTextHe: 'פתח ניסיון חוזר',
      variant: 'warning',
    });
    if (!confirmed) return;

    setActionLoadingId(sub.id);
    try {
      await api.post(`/placement-test/submissions/${sub.id}/allow-retake`);
      toast.success(`Retake unlocked successfully! ${sub.firstName} can now take the test again.`);
      fetchSubmissions();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to unlock retake.');
    } finally {
      setActionLoadingId(null);
    }
  };

  // Action: Convert to Student User
  const handleConvertToStudent = async (sub: Submission) => {
    const confirmed = await confirmDialog({
      title: 'Create Student Account',
      titleHe: 'יצירת חשבון תלמיד',
      message: `Create a Student Account for ${sub.firstName} ${sub.lastName} with CEFR Level ${sub.evaluatedLevel}?`,
      messageHe: `ליצור חשבון תלמיד עבור ${sub.firstName} ${sub.lastName} ברמת ${sub.evaluatedLevel}?`,
      confirmText: 'Create Student',
      confirmTextHe: 'צור תלמיד',
      variant: 'info',
    });
    if (!confirmed) return;

    setActionLoadingId(sub.id);
    try {
      await api.post(`/placement-test/submissions/${sub.id}/convert-to-student`);
      toast.success(
        `Student account created for ${sub.email}. Temporary password: Student@2026!`
      );
      fetchSubmissions();
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to convert to student.');
    } finally {
      setActionLoadingId(null);
    }
  };

  // Action: Save Question
  const handleSaveQuestion = async (e: React.FormEvent) => {
    e.preventDefault();
    try {
      const payload = {
        ...questionForm,
        assessmentId: editingQuestion?.assessmentId || selectedAssessmentId || undefined,
      };
      if (editingQuestion) {
        await api.put(`/placement-test/questions/${editingQuestion.id}`, {
          ...payload,
          id: editingQuestion.id,
        });
      } else {
        await api.post('/placement-test/questions', payload);
      }
      setQuestionModalOpen(false);
      setEditingQuestion(null);
      toast.success(editingQuestion ? 'Question updated successfully!' : 'Question added successfully!');
      await Promise.all([fetchQuestions(selectedAssessmentId), fetchAssessments()]);
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to save question.');
    }
  };

  // Action: Delete Question
  const handleDeleteQuestion = async (id: string) => {
    const confirmed = await confirmDialog({
      title: 'Delete Question',
      titleHe: 'מחיקת שאלה',
      message: 'Are you sure you want to delete this placement test question?',
      messageHe: 'האם אתה בטוח שברצונך למחוק שאלה זו ממבחן הרמה?',
      confirmText: 'Delete',
      confirmTextHe: 'מחק',
      variant: 'danger',
    });
    if (!confirmed) return;
    try {
      await api.delete(`/placement-test/questions/${id}`);
      toast.success('Question deleted.');
      await Promise.all([fetchQuestions(selectedAssessmentId), fetchAssessments()]);
    } catch (err: any) {
      toast.error(err.response?.data?.message || 'Failed to delete question.');
    }
  };

  const getLevelBadge = (lvl: string) => {
    switch (lvl) {
      case 'A1':
        return 'bg-blue-100 text-blue-800 dark:bg-blue-950/60 dark:text-blue-300 border-blue-200';
      case 'A2':
        return 'bg-teal-100 text-teal-800 dark:bg-teal-950/60 dark:text-teal-300 border-teal-200';
      case 'B1':
        return 'bg-emerald-100 text-emerald-800 dark:bg-emerald-950/60 dark:text-emerald-300 border-emerald-200';
      case 'B2':
        return 'bg-amber-100 text-amber-800 dark:bg-amber-950/60 dark:text-amber-300 border-amber-200';
      case 'C1':
        return 'bg-purple-100 text-purple-800 dark:bg-purple-950/60 dark:text-purple-300 border-purple-200';
      case 'C2':
        return 'bg-rose-100 text-rose-800 dark:bg-rose-950/60 dark:text-rose-300 border-rose-200';
      default:
        return 'bg-slate-100 text-slate-800 dark:bg-slate-800 dark:text-slate-300 border-slate-200';
    }
  };

  return (
    <div className="space-y-6 animate-in fade-in duration-200">
      {/* Top Banner & Quick Actions */}
      <div className="p-6 rounded-3xl bg-gradient-to-r from-teal-600 via-emerald-600 to-teal-700 text-white shadow-sm flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div className="space-y-1">
          <div className="flex items-center gap-2">
            <Award className="w-6 h-6 text-yellow-300" />
            <h2 className="text-xl font-extrabold tracking-tight">
              {language === 'ar'
                ? 'إدارة اختبارات تحديد المستوى (إنجليزي & عبري)'
                : language === 'he'
                ? 'ניהול מבחני רמה (אנגלית ועברית)'
                : 'Placement Test & Assessments Hub'}
            </h2>
          </div>
          <p className="text-xs text-teal-100 max-w-xl">
            {language === 'ar'
              ? 'أنشئ اختبارات تحديد مستوى جديدة لأي لغة، شارك روابط مباشرة للمتقدمين، وأدر بنك الأسئلة والنتائج بسهولة.'
              : language === 'he'
              ? 'צור מבחני רמה חדשים לכל שפה, שתף קישורים ישירים לנבחנים ונהל את מאגר השאלות והתוצאות.'
              : 'Create and manage multi-language placement assessments (English, Hebrew & custom), share direct links, and convert prospects to students.'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2 shrink-0">
          <button
            type="button"
            onClick={openNewAssessmentModal}
            className="px-4 py-2 rounded-xl bg-white text-teal-700 hover:bg-teal-50 text-xs font-extrabold transition-all flex items-center gap-1.5 shadow-sm cursor-pointer"
          >
            <Plus className="w-4 h-4" />
            <span>
              {language === 'ar'
                ? 'إضافة اختبار جديد'
                : language === 'he'
                ? 'צור מבחן חדש'
                : 'New Assessment'}
            </span>
          </button>

          <a
            href="/placement-test"
            target="_blank"
            rel="noopener noreferrer"
            className="px-4 py-2 rounded-xl bg-white/20 hover:bg-white/30 backdrop-blur-sm text-white text-xs font-bold transition-all flex items-center gap-1.5 shadow-xs"
          >
            <span>Open Test Portal</span>
            <ExternalLink className="w-3.5 h-3.5" />
          </a>
        </div>
      </div>

      {/* ========================================================================= */}
      {/* ASSESSMENTS CARDS STRIP (ENGLISH, HEBREW, + CUSTOM CREATED)               */}
      {/* ========================================================================= */}
      <div className="space-y-3">
        <div className="flex items-center justify-between">
          <div className="flex items-center gap-2">
            <Layers className="w-4 h-4 text-teal-600 dark:text-teal-400" />
            <h3 className="text-xs font-extrabold uppercase tracking-wider text-slate-500 dark:text-slate-400">
              {language === 'ar'
                ? `الاختبارات المتاحة (${assessments.length})`
                : language === 'he'
                ? `מבחנים זמינים (${assessments.length})`
                : `Configured Assessments (${assessments.length})`}
            </h3>
          </div>
          {loadingAssessments && (
            <span className="text-[11px] text-slate-400">Refreshing...</span>
          )}
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {assessments.map((a) => {
            const langMeta = getLangMeta(a.targetLanguage);
            const isSelected = selectedAssessment?.id === a.id;

            return (
              <div
                key={a.id}
                onClick={() => {
                  setSelectedAssessmentId(a.id);
                }}
                className={`p-4 rounded-2xl border transition-all cursor-pointer flex flex-col justify-between gap-3 ${
                  isSelected
                    ? 'bg-teal-50/60 dark:bg-teal-950/30 border-teal-500 ring-2 ring-teal-500/20 shadow-sm'
                    : 'bg-white dark:bg-slate-900 border-slate-200 dark:border-slate-800 hover:border-teal-300 dark:hover:border-teal-700 shadow-2xs'
                }`}
              >
                <div className="space-y-2">
                  <div className="flex items-start justify-between gap-2">
                    <div className="flex items-center gap-1.5 flex-wrap">
                      <span
                        className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-md text-[10px] font-extrabold border ${langMeta.badge}`}
                      >
                        <span>{langMeta.flag}</span>
                        <span>{langMeta.label}</span>
                      </span>
                      {a.isActive ? (
                        <span className="px-2 py-0.5 rounded-md bg-emerald-100 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-300 text-[10px] font-bold">
                          Active
                        </span>
                      ) : (
                        <span className="px-2 py-0.5 rounded-md bg-slate-100 dark:bg-slate-800 text-slate-500 text-[10px] font-bold">
                          Hidden
                        </span>
                      )}
                    </div>

                    <div
                      className="flex items-center gap-1 shrink-0"
                      onClick={(e) => e.stopPropagation()}
                    >
                      <button
                        type="button"
                        onClick={() => openEditAssessmentModal(a)}
                        className="p-1.5 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-500"
                        title="Edit Assessment"
                      >
                        <Edit2 className="w-3.5 h-3.5" />
                      </button>
                      <button
                        type="button"
                        onClick={() => handleDeleteAssessment(a)}
                        className="p-1.5 rounded-lg hover:bg-red-50 dark:hover:bg-red-950/40 text-red-500"
                        title="Delete Assessment"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  </div>

                  <div>
                    <h4 className="text-sm font-extrabold text-slate-900 dark:text-white leading-snug">
                      {a.title}
                    </h4>
                    <p className="text-[11px] text-slate-500 dark:text-slate-400 font-mono mt-0.5 truncate">
                      /placement-test?assessment={a.slug}
                    </p>
                  </div>

                  <div className="flex flex-wrap items-center gap-3 text-[11px] text-slate-600 dark:text-slate-400 pt-1">
                    <span className="font-bold text-slate-800 dark:text-slate-200">
                      {a.questionCount} Qs
                    </span>
                    <span>•</span>
                    <span>{a.submissionCount} Submissions</span>
                    <span>•</span>
                    <span className="inline-flex items-center gap-1">
                      <Clock className="w-3 h-3" />
                      {a.durationMinutes}m
                    </span>
                    <span>•</span>
                    <span className="inline-flex items-center gap-1">
                      <ShieldAlert className="w-3 h-3" />
                      {a.maxMistakes} max
                    </span>
                  </div>
                </div>

                {/* Card Footer Actions */}
                <div
                  className="flex items-center gap-2 pt-2 border-t border-slate-100 dark:border-slate-800"
                  onClick={(e) => e.stopPropagation()}
                >
                  <button
                    type="button"
                    onClick={() => handleCopyDirectLink(a)}
                    className="flex-1 py-1.5 px-2.5 rounded-xl bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-[11px] font-bold flex items-center justify-center gap-1.5 transition cursor-pointer"
                  >
                    {copiedId === a.id ? (
                      <>
                        <Check className="w-3.5 h-3.5 text-emerald-600" />
                        <span className="text-emerald-600">Copied!</span>
                      </>
                    ) : (
                      <>
                        <Copy className="w-3.5 h-3.5" />
                        <span>Copy Direct Link</span>
                      </>
                    )}
                  </button>

                  <a
                    href={`/placement-test?assessment=${a.slug}`}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="p-1.5 rounded-xl bg-teal-50 dark:bg-teal-950/50 hover:bg-teal-100 dark:hover:bg-teal-900/60 text-teal-700 dark:text-teal-300 transition"
                    title="Open Direct Assessment Link"
                  >
                    <ExternalLink className="w-3.5 h-3.5" />
                  </a>

                  <button
                    type="button"
                    onClick={() => {
                      setSelectedAssessmentId(a.id);
                      setActiveSubTab('questions');
                    }}
                    className="py-1.5 px-2.5 rounded-xl bg-teal-600 hover:bg-teal-700 text-white text-[11px] font-bold transition cursor-pointer"
                  >
                    Questions
                  </button>
                </div>
              </div>
            );
          })}

          {/* Quick Add New Assessment Card (+) */}
          <button
            type="button"
            onClick={openNewAssessmentModal}
            className="p-4 rounded-2xl border-2 border-dashed border-slate-300 dark:border-slate-700 hover:border-teal-500 dark:hover:border-teal-500 bg-slate-50/50 dark:bg-slate-900/40 hover:bg-teal-50/40 dark:hover:bg-teal-950/20 transition-all flex flex-col items-center justify-center gap-2 min-h-[140px] text-slate-500 hover:text-teal-600 dark:hover:text-teal-400 cursor-pointer"
          >
            <div className="w-10 h-10 rounded-xl bg-white dark:bg-slate-800 border border-slate-200 dark:border-slate-700 flex items-center justify-center shadow-2xs">
              <Plus className="w-5 h-5" />
            </div>
            <span className="text-xs font-extrabold">
              {language === 'ar'
                ? '+ إنشاء اختبار تحديد مستوى جديد'
                : language === 'he'
                ? '+ צור מבחן רמה חדש'
                : '+ Create New Assessment'}
            </span>
          </button>
        </div>
      </div>

      {/* Sub-Tab Navigation */}
      <div className="flex items-center gap-2 border-b border-slate-200 dark:border-slate-800 pb-2">
        <button
          onClick={() => setActiveSubTab('submissions')}
          className={`px-4 py-2 rounded-xl text-xs font-bold transition-all flex items-center gap-2 cursor-pointer ${
            activeSubTab === 'submissions'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800'
          }`}
        >
          <FileText className="w-4 h-4" />
          <span>
            {language === 'ar'
              ? 'نتائج المتقدمين'
              : language === 'he'
              ? 'תוצאות נבחנים'
              : 'Candidate Submissions'}
          </span>
          <span className="px-2 py-0.5 rounded-full bg-white/20 text-[10px]">
            {submissions.length}
          </span>
        </button>

        <button
          onClick={() => setActiveSubTab('questions')}
          className={`px-4 py-2 rounded-xl text-xs font-bold transition-all flex items-center gap-2 cursor-pointer ${
            activeSubTab === 'questions'
              ? 'bg-teal-600 text-white shadow-xs'
              : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800'
          }`}
        >
          <Award className="w-4 h-4" />
          <span>
            {language === 'ar'
              ? 'بنك الأسئلة'
              : language === 'he'
              ? 'מאגר שאלות'
              : 'Question Bank'}
            {selectedAssessment ? ` (${selectedAssessment.title})` : ''}
          </span>
          <span className="px-2 py-0.5 rounded-full bg-white/20 text-[10px]">
            {selectedAssessment?.questionCount ?? questions.length}
          </span>
        </button>
      </div>

      {/* ========================================================================= */}
      {/* SUBTAB 1: SUBMISSIONS & LEADS TABLE                                       */}
      {/* ========================================================================= */}
      {activeSubTab === 'submissions' && (
        <div className="space-y-4">
          {/* Filters Bar */}
          <div className="flex flex-col md:flex-row items-center justify-between gap-3 bg-white dark:bg-slate-900 p-4 rounded-2xl border border-slate-200 dark:border-slate-800 shadow-xs">
            {/* Search */}
            <div className="relative w-full md:w-72">
              <Search className="w-4 h-4 text-slate-400 absolute top-3 left-3 rtl:left-auto rtl:right-3" />
              <input
                type="text"
                placeholder={
                  language === 'ar'
                    ? 'بحث بالاسم، الإيميل، الهاتف...'
                    : 'Search by candidate, email, phone...'
                }
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                onKeyDown={(e) => e.key === 'Enter' && fetchSubmissions()}
                className="w-full pl-9 pr-3 rtl:pr-9 rtl:pl-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs focus:ring-2 focus:ring-teal-500 focus:outline-hidden"
              />
            </div>

            {/* Assessment + CEFR Filters */}
            <div className="flex flex-wrap items-center gap-2 w-full md:w-auto">
              <select
                value={submissionAssessmentFilter}
                onChange={(e) => setSubmissionAssessmentFilter(e.target.value)}
                className="px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold focus:ring-2 focus:ring-teal-500"
              >
                <option value="ALL">All Assessments</option>
                {assessments.map((a) => (
                  <option key={a.id} value={a.id}>
                    {getLangMeta(a.targetLanguage).flag} {a.title}
                  </option>
                ))}
              </select>

              <select
                value={levelFilter}
                onChange={(e) => setLevelFilter(e.target.value)}
                className="px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 text-xs font-bold focus:ring-2 focus:ring-teal-500"
              >
                <option value="ALL">All CEFR Levels</option>
                <option value="A1">Level A1 (Elementary)</option>
                <option value="A2">Level A2 (Pre-Intermediate)</option>
                <option value="B1">Level B1 (Intermediate)</option>
                <option value="B2">Level B2 (Upper Intermediate)</option>
                <option value="C1">Level C1 (Advanced)</option>
                <option value="C2">Level C2 (Fluent / Mastery)</option>
              </select>

              <button
                onClick={fetchSubmissions}
                className="p-2 rounded-xl border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-600 dark:text-slate-300 cursor-pointer"
                title="Refresh"
              >
                <RefreshCw className={`w-4 h-4 ${loadingSubmissions ? 'animate-spin' : ''}`} />
              </button>
            </div>
          </div>

          {/* Submissions Table */}
          <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl overflow-hidden shadow-xs">
            <div className="overflow-x-auto">
              <table className="w-full text-left rtl:text-right text-xs">
                <thead className="bg-slate-50 dark:bg-slate-800/60 text-slate-500 dark:text-slate-400 font-bold border-b border-slate-200 dark:border-slate-800">
                  <tr>
                    <th className="px-4 py-3">Candidate</th>
                    <th className="px-4 py-3">Assessment</th>
                    <th className="px-4 py-3">Contact</th>
                    <th className="px-4 py-3">Score</th>
                    <th className="px-4 py-3">CEFR Level</th>
                    <th className="px-4 py-3">Status</th>
                    <th className="px-4 py-3">Date</th>
                    <th className="px-4 py-3 text-center">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100 dark:divide-slate-800 text-slate-700 dark:text-slate-300">
                  {loadingSubmissions ? (
                    <tr>
                      <td colSpan={8} className="py-8 text-center text-slate-400">
                        Loading test submissions...
                      </td>
                    </tr>
                  ) : submissions.length === 0 ? (
                    <tr>
                      <td colSpan={8} className="py-12 text-center text-slate-400 space-y-2">
                        <FileText className="w-8 h-8 mx-auto text-slate-300 dark:text-slate-600" />
                        <p>No placement test submissions found.</p>
                      </td>
                    </tr>
                  ) : (
                    submissions.map((sub) => {
                      const subLang = getLangMeta(
                        sub.assessment?.targetLanguage || sub.targetLanguage || 'en'
                      );
                      return (
                        <tr
                          key={sub.id}
                          className="hover:bg-slate-50/60 dark:hover:bg-slate-800/40 transition-colors"
                        >
                          <td className="px-4 py-3">
                            <span className="font-bold text-slate-900 dark:text-white block">
                              {sub.firstName} {sub.lastName}
                            </span>
                            {sub.stoppedEarly && (
                              <span className="text-[10px] text-rose-500 font-semibold block">
                                Stopped at {sub.wrongCount} mistakes
                              </span>
                            )}
                          </td>
                          <td className="px-4 py-3">
                            <span
                              className={`inline-flex items-center gap-1 px-2 py-0.5 rounded-md text-[10px] font-bold border ${subLang.badge}`}
                            >
                              <span>{subLang.flag}</span>
                              <span className="truncate max-w-[140px]">
                                {sub.assessment?.title || `${subLang.label} Test`}
                              </span>
                            </span>
                          </td>
                          <td className="px-4 py-3">
                            <div className="space-y-0.5">
                              <span className="block text-slate-600 dark:text-slate-400 font-mono text-[11px]">
                                {sub.email}
                              </span>
                              <span className="block text-slate-500 font-mono text-[11px]">
                                {sub.phone}
                              </span>
                            </div>
                          </td>
                          <td className="px-4 py-3">
                            <span className="font-extrabold text-sm text-slate-900 dark:text-white">
                              {sub.score} / {sub.totalQuestions}
                            </span>
                            <span className="text-[10px] text-slate-400 block">
                              {sub.totalQuestions > 0
                                ? Math.round((sub.score / sub.totalQuestions) * 100)
                                : 0}
                              %
                            </span>
                          </td>
                          <td className="px-4 py-3">
                            <span
                              className={`inline-block px-2.5 py-1 rounded-lg text-xs font-extrabold border ${getLevelBadge(
                                sub.evaluatedLevel
                              )}`}
                            >
                              {sub.evaluatedLevel}
                            </span>
                          </td>
                          <td className="px-4 py-3">
                            {sub.convertedToStudent ? (
                              <span className="inline-flex items-center gap-1 text-[11px] font-bold text-emerald-600 dark:text-emerald-400">
                                <CheckCircle2 className="w-3.5 h-3.5" />
                                <span>Student Active</span>
                              </span>
                            ) : sub.status === 'RETAKE_ALLOWED' ? (
                              <span className="inline-block px-2 py-0.5 rounded-full bg-amber-100 text-amber-800 dark:bg-amber-950/60 dark:text-amber-300 font-bold text-[10px]">
                                Retake Unlocked
                              </span>
                            ) : (
                              <span className="inline-block px-2 py-0.5 rounded-full bg-slate-100 text-slate-700 dark:bg-slate-800 dark:text-slate-300 font-medium text-[10px]">
                                Completed
                              </span>
                            )}
                          </td>
                          <td className="px-4 py-3 text-slate-400 text-[11px]">
                            {new Date(sub.createdAt).toLocaleDateString()}
                          </td>
                          <td className="px-4 py-3">
                            <div className="flex items-center justify-center gap-1.5">
                              <button
                                onClick={() => setSelectedSubmission(sub)}
                                className="p-1.5 rounded-lg border border-slate-200 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-600 dark:text-slate-300 cursor-pointer"
                                title="View Question-by-Question Answers"
                              >
                                <Eye className="w-3.5 h-3.5" />
                              </button>

                              <button
                                onClick={() => handleAllowRetake(sub)}
                                disabled={actionLoadingId === sub.id}
                                className="p-1.5 rounded-lg border border-amber-200 dark:border-amber-800 hover:bg-amber-50 dark:hover:bg-amber-950/40 text-amber-600 dark:text-amber-400 cursor-pointer"
                                title="Allow Retake (Unlock Exam)"
                              >
                                <RotateCcw className="w-3.5 h-3.5" />
                              </button>

                              {!sub.convertedToStudent && (
                                <button
                                  onClick={() => handleConvertToStudent(sub)}
                                  disabled={actionLoadingId === sub.id}
                                  className="px-2.5 py-1 rounded-lg bg-teal-600 hover:bg-teal-700 text-white font-bold text-[11px] flex items-center gap-1 shadow-2xs cursor-pointer"
                                  title="Create Student User Account"
                                >
                                  <UserPlus className="w-3.5 h-3.5" />
                                  <span>Create Student</span>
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
        </div>
      )}

      {/* ========================================================================= */}
      {/* SUBTAB 2: QUESTION BANK MANAGEMENT (SCOPED TO SELECTED ASSESSMENT)        */}
      {/* ========================================================================= */}
      {activeSubTab === 'questions' && (
        <div className="space-y-4">
          <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 bg-white dark:bg-slate-900 p-4 rounded-2xl border border-slate-200 dark:border-slate-800">
            <div>
              <div className="flex items-center gap-2">
                <span className={`px-2 py-0.5 rounded-md text-[10px] font-extrabold border ${selectedLangMeta.badge}`}>
                  {selectedLangMeta.flag} {selectedLangMeta.label}
                </span>
                <h3 className="text-sm font-extrabold text-slate-900 dark:text-white">
                  {selectedAssessment?.title || 'Placement Questions'} ({questions.length} Questions)
                </h3>
              </div>
              <p className="text-xs text-slate-500 mt-1">
                Questions render strictly in {selectedLangMeta.label} during the exam so UI language switching never leaks translations.
              </p>
            </div>

            <button
              onClick={() => {
                setEditingQuestion(null);
                setModalLang('en');
                setQuestionForm({
                  orderNumber: questions.length + 1,
                  questionText: '',
                  questionTextHe: '',
                  questionTextAr: '',
                  optionA: '',
                  optionAHe: '',
                  optionAAr: '',
                  optionB: '',
                  optionBHe: '',
                  optionBAr: '',
                  optionC: '',
                  optionCHe: '',
                  optionCAr: '',
                  optionD: '',
                  optionDHe: '',
                  optionDAr: '',
                  correctOption: 'A',
                  level: 'A1',
                  explanation: '',
                  explanationHe: '',
                  explanationAr: '',
                  isActive: true,
                });
                setQuestionModalOpen(true);
              }}
              className="px-4 py-2 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-bold text-xs flex items-center gap-1.5 shadow-xs shrink-0 cursor-pointer"
            >
              <Plus className="w-4 h-4" />
              <span>Add Question</span>
            </button>
          </div>

          {loadingQuestions ? (
            <div className="p-10 text-center text-xs text-slate-400">Loading questions...</div>
          ) : questions.length === 0 ? (
            <div className="p-12 text-center bg-white dark:bg-slate-900 rounded-3xl border border-dashed border-slate-300 dark:border-slate-700 space-y-3">
              <Award className="w-10 h-10 mx-auto text-slate-300 dark:text-slate-600" />
              <p className="text-sm font-bold text-slate-700 dark:text-slate-300">
                No questions in &ldquo;{selectedAssessment?.title}&rdquo; yet.
              </p>
              <p className="text-xs text-slate-500">
                Click &ldquo;Add Question&rdquo; above to start building this placement test.
              </p>
            </div>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              {questions.map((q) => (
                <div
                  key={q.id}
                  className="p-5 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs space-y-3"
                >
                  <div className="flex items-center justify-between">
                    <div className="flex items-center gap-2">
                      <span className="w-6 h-6 rounded-lg bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 font-extrabold text-xs flex items-center justify-center">
                        #{q.orderNumber}
                      </span>
                      <span
                        className={`px-2 py-0.5 rounded-md text-[10px] font-bold border ${getLevelBadge(
                          q.level
                        )}`}
                      >
                        {q.level}
                      </span>
                    </div>

                    <div className="flex items-center gap-1">
                      <button
                        onClick={() => {
                          setEditingQuestion(q);
                          setModalLang('en');
                          setQuestionForm({
                            orderNumber: q.orderNumber,
                            questionText: q.questionText,
                            questionTextHe: q.questionTextHe || '',
                            questionTextAr: q.questionTextAr || '',
                            optionA: q.optionA,
                            optionAHe: q.optionAHe || '',
                            optionAAr: q.optionAAr || '',
                            optionB: q.optionB,
                            optionBHe: q.optionBHe || '',
                            optionBAr: q.optionBAr || '',
                            optionC: q.optionC,
                            optionCHe: q.optionCHe || '',
                            optionCAr: q.optionCAr || '',
                            optionD: q.optionD,
                            optionDHe: q.optionDHe || '',
                            optionDAr: q.optionDAr || '',
                            correctOption: q.correctOption,
                            level: q.level,
                            explanation: q.explanation || '',
                            explanationHe: q.explanationHe || '',
                            explanationAr: q.explanationAr || '',
                            isActive: q.isActive,
                          });
                          setQuestionModalOpen(true);
                        }}
                        className="p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-500 cursor-pointer"
                        title="Edit Question"
                      >
                        <Edit2 className="w-3.5 h-3.5" />
                      </button>
                      <button
                        onClick={() => handleDeleteQuestion(q.id)}
                        className="p-1 rounded-lg hover:bg-red-50 text-red-500 cursor-pointer"
                        title="Delete Question"
                      >
                        <Trash2 className="w-3.5 h-3.5" />
                      </button>
                    </div>
                  </div>

                  <p
                    dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                    className="text-sm font-bold text-slate-900 dark:text-white"
                  >
                    {q.questionText}
                  </p>

                  {/* Options List */}
                  <div
                    dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                    className="grid grid-cols-2 gap-2 text-xs"
                  >
                    {[
                      { key: 'A', text: q.optionA },
                      { key: 'B', text: q.optionB },
                      { key: 'C', text: q.optionC },
                      { key: 'D', text: q.optionD },
                    ].map(({ key, text }) => (
                      <div
                        key={key}
                        className={`p-2 rounded-xl border flex items-center gap-2 ${
                          q.correctOption === key
                            ? 'bg-emerald-50 dark:bg-emerald-950/40 border-emerald-300 dark:border-emerald-700 text-emerald-900 dark:text-emerald-200 font-bold'
                            : 'bg-slate-50 dark:bg-slate-800/40 border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-300'
                        }`}
                      >
                        <span className="font-extrabold">{key}.</span>
                        <span className="truncate">{text}</span>
                      </div>
                    ))}
                  </div>

                  {q.explanation && (
                    <p className="text-[11px] text-slate-400 italic">Note: {q.explanation}</p>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* ========================================================================= */}
      {/* MODAL 1: CANDIDATE DETAILED ANSWERS MODAL                                 */}
      {/* ========================================================================= */}
      {selectedSubmission && (
        <div className="fixed inset-0 z-50 bg-slate-900/60 backdrop-blur-xs flex items-center justify-center p-3 sm:p-4 overflow-y-auto">
          <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl max-w-3xl w-full h-[90vh] max-h-[90vh] flex flex-col shadow-2xl animate-in zoom-in-95 my-auto overflow-hidden">
            <div className="p-5 sm:p-6 border-b border-slate-200 dark:border-slate-800 flex items-center justify-between shrink-0 bg-white dark:bg-slate-900">
              <div>
                <h3 className="text-base sm:text-lg font-black text-slate-900 dark:text-white flex flex-wrap items-center gap-2">
                  <span>
                    {selectedSubmission.firstName} {selectedSubmission.lastName}&apos;s Exam Breakdown
                  </span>
                  {selectedSubmission.assessment && (
                    <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-teal-100 dark:bg-teal-950/60 text-teal-700 dark:text-teal-300">
                      {selectedSubmission.assessment.title}
                    </span>
                  )}
                  {selectedSubmission.stoppedEarly && (
                    <span className="text-[10px] font-bold px-2 py-0.5 rounded-full bg-rose-100 dark:bg-rose-950/60 text-rose-700 dark:text-rose-300">
                      Stopped Early ({selectedSubmission.wrongCount} Mistakes)
                    </span>
                  )}
                </h3>
                <div className="flex flex-wrap items-center gap-2 sm:gap-3 text-xs text-slate-500 mt-1">
                  <span>
                    Evaluated CEFR:{' '}
                    <strong className="text-teal-600 font-extrabold">
                      {selectedSubmission.evaluatedLevel}
                    </strong>
                  </span>
                  <span>•</span>
                  <span>
                    Score:{' '}
                    <strong>
                      {selectedSubmission.score} / {selectedSubmission.totalQuestions}
                    </strong>
                  </span>
                  <span>•</span>
                  <span>
                    Attempted:{' '}
                    <strong>
                      {selectedSubmission.answers?.length || 0} / {selectedSubmission.totalQuestions}
                    </strong>
                  </span>
                  {selectedSubmission.timeSpentSeconds !== null && (
                    <>
                      <span>•</span>
                      <span>
                        Time:{' '}
                        <strong>
                          {Math.floor((selectedSubmission.timeSpentSeconds || 0) / 60)}m{' '}
                          {(selectedSubmission.timeSpentSeconds || 0) % 60}s
                        </strong>
                      </span>
                    </>
                  )}
                </div>
              </div>
              <button
                type="button"
                onClick={() => setSelectedSubmission(null)}
                className="w-8 h-8 rounded-xl hover:bg-slate-100 dark:hover:bg-slate-800 text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 flex items-center justify-center transition-colors cursor-pointer text-lg font-bold"
              >
                ✕
              </button>
            </div>

            <div className="flex-1 min-h-0 overflow-y-auto p-4 sm:p-6 space-y-4 overscroll-contain">
              {Array.isArray(selectedSubmission.answers) &&
                selectedSubmission.answers.map((ans: any, idx: number) => (
                  <div
                    key={idx}
                    className={`p-4 sm:p-5 rounded-2xl border text-xs space-y-3 transition-all ${
                      ans.isCorrect
                        ? 'bg-emerald-50/50 dark:bg-emerald-950/20 border-emerald-200 dark:border-emerald-800/80 text-emerald-950 dark:text-emerald-100'
                        : ans.isDontKnow
                        ? 'bg-purple-50/50 dark:bg-purple-950/20 border-purple-200 dark:border-purple-800/80 text-purple-950 dark:text-purple-100'
                        : 'bg-rose-50/50 dark:bg-rose-950/20 border-rose-200 dark:border-rose-800/80 text-rose-950 dark:text-rose-100'
                    }`}
                  >
                    <div className="flex items-start justify-between gap-3">
                      <span className="font-extrabold text-sm block leading-snug">
                        #{ans.orderNumber}. {ans.questionText}
                      </span>
                      <div className="flex items-center gap-1.5 shrink-0">
                        <span className="text-[10px] font-black uppercase px-2.5 py-1 rounded-full bg-white dark:bg-slate-800 border border-slate-200 dark:border-slate-700 shadow-2xs">
                          {ans.level}
                        </span>
                        <span
                          className={`text-[10px] font-black uppercase px-2.5 py-1 rounded-full shadow-2xs ${
                            ans.isCorrect
                              ? 'bg-emerald-600 text-white'
                              : ans.isDontKnow
                              ? 'bg-purple-600 text-white'
                              : 'bg-rose-600 text-white'
                          }`}
                        >
                          {ans.isCorrect
                            ? '✓ Correct'
                            : ans.isDontKnow
                            ? "🤷 I don't know"
                            : '✗ Mistake'}
                        </span>
                      </div>
                    </div>

                    <div className="flex flex-wrap items-center gap-4 text-[11px] pt-1">
                      <div className="flex items-center gap-1.5">
                        <span className="text-slate-500 font-medium">Candidate Answer:</span>
                        <span
                          className={`font-bold px-2 py-0.5 rounded-md ${
                            ans.isCorrect
                              ? 'bg-emerald-200 dark:bg-emerald-900 text-emerald-900 dark:text-emerald-100'
                              : ans.isDontKnow
                              ? 'bg-purple-200 dark:bg-purple-900 text-purple-900 dark:text-purple-100'
                              : 'bg-rose-200 dark:bg-rose-900 text-rose-900 dark:text-rose-100'
                          }`}
                        >
                          {ans.isDontKnow ? "I don't know" : ans.selectedOption}
                        </span>
                      </div>
                      <div className="flex items-center gap-1.5">
                        <span className="text-slate-500 font-medium">Correct Answer:</span>
                        <span className="font-bold text-emerald-700 dark:text-emerald-300 bg-emerald-100 dark:bg-emerald-950/60 px-2 py-0.5 rounded-md">
                          {ans.correctOption}
                        </span>
                      </div>
                    </div>

                    {ans.explanation && (
                      <div className="p-2.5 rounded-xl bg-white/70 dark:bg-slate-800/60 border border-slate-200/60 dark:border-slate-700/60 text-[11px] text-slate-600 dark:text-slate-300">
                        <strong className="text-slate-800 dark:text-slate-100">Why:</strong>{' '}
                        {ans.explanation}
                      </div>
                    )}
                  </div>
                ))}

              {selectedSubmission.stoppedEarly && (
                <div className="p-4 rounded-2xl bg-amber-50 dark:bg-amber-950/30 border border-amber-200 dark:border-amber-800 text-amber-900 dark:text-amber-200 text-xs space-y-1">
                  <div className="font-bold flex items-center gap-1.5">
                    <span>⚠️</span>
                    <span>
                      Remaining Questions (#{(selectedSubmission.answers?.length || 0) + 1} to #
                      {selectedSubmission.totalQuestions}) Not Attempted
                    </span>
                  </div>
                  <p className="text-[11px] text-amber-700 dark:text-amber-300 leading-relaxed">
                    The candidate reached the maximum mistake limit at question #
                    {selectedSubmission.answers?.length || 0}.
                  </p>
                </div>
              )}
            </div>

            <div className="p-4 sm:p-5 border-t border-slate-200 dark:border-slate-800 flex items-center justify-between shrink-0 bg-slate-50/80 dark:bg-slate-900/80">
              <span className="text-xs text-slate-500 font-medium">
                Showing {selectedSubmission.answers?.length || 0} evaluated questions
              </span>
              <button
                type="button"
                onClick={() => setSelectedSubmission(null)}
                className="px-6 py-2.5 rounded-xl bg-slate-800 hover:bg-slate-900 text-white dark:bg-slate-700 dark:hover:bg-slate-600 text-xs font-bold transition-all shadow-xs cursor-pointer"
              >
                Close
              </button>
            </div>
          </div>
        </div>
      )}

      {/* ========================================================================= */}
      {/* MODAL 2: CREATE / EDIT ASSESSMENT MODAL                                   */}
      {/* ========================================================================= */}
      {assessmentModalOpen && (
        <div className="fixed inset-0 z-50 bg-slate-900/60 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto">
          <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl max-w-lg w-full p-6 shadow-2xl animate-in zoom-in-95 space-y-4 my-auto">
            <div className="flex items-center justify-between">
              <h3 className="text-base font-extrabold text-slate-900 dark:text-white flex items-center gap-2">
                <Globe className="w-4 h-4 text-teal-600" />
                <span>
                  {editingAssessment ? 'Edit Placement Assessment' : 'Create New Placement Assessment'}
                </span>
              </h3>
              <button
                type="button"
                onClick={() => setAssessmentModalOpen(false)}
                className="text-slate-400 hover:text-slate-600 font-bold cursor-pointer"
              >
                ✕
              </button>
            </div>

            <form onSubmit={handleSaveAssessment} className="space-y-3.5 text-xs">
              <div>
                <label className="block font-bold mb-1">Target Language (Exam Language) *</label>
                <div className="grid grid-cols-3 gap-2">
                  {[
                    { code: 'en', label: '🇺🇸 English' },
                    { code: 'he', label: '🇮🇱 Hebrew' },
                    { code: 'ar', label: '🇸🇦 Arabic' },
                  ].map((opt) => (
                    <button
                      key={opt.code}
                      type="button"
                      onClick={() =>
                        setAssessmentForm({
                          ...assessmentForm,
                          targetLanguage: opt.code as 'en' | 'he' | 'ar',
                        })
                      }
                      className={`py-2.5 rounded-xl font-bold border transition-all cursor-pointer ${
                        assessmentForm.targetLanguage === opt.code
                          ? 'bg-teal-50 dark:bg-teal-950/50 border-teal-500 text-teal-700 dark:text-teal-300 ring-2 ring-teal-500/20'
                          : 'bg-slate-50 dark:bg-slate-800 border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-300'
                      }`}
                    >
                      {opt.label}
                    </button>
                  ))}
                </div>
              </div>

              <div>
                <label className="block font-bold mb-1">Assessment Title (English) *</label>
                <input
                  type="text"
                  required
                  placeholder="e.g. Hebrew Placement Test / Business English Test"
                  value={assessmentForm.title}
                  onChange={(e) => setAssessmentForm({ ...assessmentForm, title: e.target.value })}
                  className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold mb-1">Title (Hebrew)</label>
                  <input
                    type="text"
                    dir="rtl"
                    placeholder="מבחן רמה בעברית"
                    value={assessmentForm.titleHe}
                    onChange={(e) =>
                      setAssessmentForm({ ...assessmentForm, titleHe: e.target.value })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Title (Arabic)</label>
                  <input
                    type="text"
                    dir="rtl"
                    placeholder="اختبار تحديد مستوى اللغة العبرية"
                    value={assessmentForm.titleAr}
                    onChange={(e) =>
                      setAssessmentForm({ ...assessmentForm, titleAr: e.target.value })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold mb-1">Time Limit (Minutes)</label>
                  <input
                    type="number"
                    min={5}
                    max={180}
                    value={assessmentForm.durationMinutes}
                    onChange={(e) =>
                      setAssessmentForm({
                        ...assessmentForm,
                        durationMinutes: Number(e.target.value),
                      })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Max Mistakes (Early Stop)</label>
                  <input
                    type="number"
                    min={1}
                    max={50}
                    value={assessmentForm.maxMistakes}
                    onChange={(e) =>
                      setAssessmentForm({
                        ...assessmentForm,
                        maxMistakes: Number(e.target.value),
                      })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
              </div>

              <div>
                <label className="block font-bold mb-1">Description (Optional)</label>
                <textarea
                  rows={2}
                  value={assessmentForm.description}
                  onChange={(e) =>
                    setAssessmentForm({ ...assessmentForm, description: e.target.value })
                  }
                  placeholder="Short description shown to candidates on the test selector..."
                  className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                />
              </div>

              <div className="flex items-center gap-6 pt-1">
                <label className="flex items-center gap-2 cursor-pointer font-bold">
                  <input
                    type="checkbox"
                    checked={assessmentForm.isActive}
                    onChange={(e) =>
                      setAssessmentForm({ ...assessmentForm, isActive: e.target.checked })
                    }
                    className="rounded border-slate-300 text-teal-600 focus:ring-teal-500"
                  />
                  <span>Active (Visible to Candidates)</span>
                </label>

                <label className="flex items-center gap-2 cursor-pointer font-bold">
                  <input
                    type="checkbox"
                    checked={assessmentForm.isDefault}
                    onChange={(e) =>
                      setAssessmentForm({ ...assessmentForm, isDefault: e.target.checked })
                    }
                    className="rounded border-slate-300 text-teal-600 focus:ring-teal-500"
                  />
                  <span>Default Test</span>
                </label>
              </div>

              <div className="flex items-center justify-end gap-2 pt-3 border-t border-slate-100 dark:border-slate-800">
                <button
                  type="button"
                  onClick={() => setAssessmentModalOpen(false)}
                  className="px-4 py-2 rounded-xl bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 font-bold cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={savingAssessment}
                  className="px-5 py-2 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-bold shadow-xs cursor-pointer disabled:opacity-60"
                >
                  {savingAssessment
                    ? 'Saving...'
                    : editingAssessment
                    ? 'Save Changes'
                    : 'Create Assessment'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ========================================================================= */}
      {/* MODAL 3: ADD / EDIT QUESTION MODAL                                        */}
      {/* ========================================================================= */}
      {questionModalOpen && (
        <div className="fixed inset-0 z-50 bg-slate-900/60 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto">
          <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl max-w-lg w-full p-6 shadow-2xl animate-in zoom-in-95 space-y-4 my-auto">
            <h3 className="text-base font-extrabold text-slate-900 dark:text-white">
              {editingQuestion ? 'Edit Placement Question' : 'Add Placement Question'}
              {selectedAssessment && (
                <span className="block text-[11px] font-semibold text-teal-600 dark:text-teal-400 mt-0.5">
                  {selectedLangMeta.flag} {selectedAssessment.title}
                </span>
              )}
            </h3>

            <form onSubmit={handleSaveQuestion} className="space-y-3 text-xs">
              <div className="grid grid-cols-3 gap-3">
                <div>
                  <label className="block font-bold mb-1">Order #</label>
                  <input
                    type="number"
                    required
                    value={questionForm.orderNumber}
                    onChange={(e) =>
                      setQuestionForm({ ...questionForm, orderNumber: Number(e.target.value) })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">CEFR Level</label>
                  <select
                    value={questionForm.level}
                    onChange={(e) => setQuestionForm({ ...questionForm, level: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="A1">A1</option>
                    <option value="A2">A2</option>
                    <option value="B1">B1</option>
                    <option value="B2">B2</option>
                    <option value="C1">C1</option>
                    <option value="C2">C2</option>
                  </select>
                </div>
                <div>
                  <label className="block font-bold mb-1">Correct Answer</label>
                  <select
                    value={questionForm.correctOption}
                    onChange={(e) =>
                      setQuestionForm({ ...questionForm, correctOption: e.target.value })
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    <option value="A">Option A</option>
                    <option value="B">Option B</option>
                    <option value="C">Option C</option>
                    <option value="D">Option D</option>
                  </select>
                </div>
              </div>

              {/* Primary Exam Content in Target Language */}
              <div className="space-y-3 p-3.5 rounded-2xl bg-slate-50/70 dark:bg-slate-800/40 border border-slate-200 dark:border-slate-800">
                <div>
                  <label className="block font-bold mb-1">
                    Question Text ({selectedLangMeta.label} — Shown in Exam) *
                  </label>
                  <input
                    type="text"
                    required
                    dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                    value={questionForm.questionText}
                    onChange={(e) =>
                      setQuestionForm({ ...questionForm, questionText: e.target.value })
                    }
                    placeholder={
                      selectedAssessment?.targetLanguage === 'he'
                        ? 'לדוגמה: אני ______ תלמיד חדש.'
                        : 'e.g. I ______ bus on Mondays.'
                    }
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                  />
                </div>

                <div className="grid grid-cols-2 gap-3">
                  <div>
                    <label className="block font-bold mb-1">Option A *</label>
                    <input
                      type="text"
                      required
                      dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                      value={questionForm.optionA}
                      onChange={(e) =>
                        setQuestionForm({ ...questionForm, optionA: e.target.value })
                      }
                      className="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                    />
                  </div>
                  <div>
                    <label className="block font-bold mb-1">Option B *</label>
                    <input
                      type="text"
                      required
                      dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                      value={questionForm.optionB}
                      onChange={(e) =>
                        setQuestionForm({ ...questionForm, optionB: e.target.value })
                      }
                      className="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                    />
                  </div>
                  <div>
                    <label className="block font-bold mb-1">Option C *</label>
                    <input
                      type="text"
                      required
                      dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                      value={questionForm.optionC}
                      onChange={(e) =>
                        setQuestionForm({ ...questionForm, optionC: e.target.value })
                      }
                      className="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                    />
                  </div>
                  <div>
                    <label className="block font-bold mb-1">Option D *</label>
                    <input
                      type="text"
                      required
                      dir={selectedLangMeta.isRTL ? 'rtl' : 'ltr'}
                      value={questionForm.optionD}
                      onChange={(e) =>
                        setQuestionForm({ ...questionForm, optionD: e.target.value })
                      }
                      className="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800"
                    />
                  </div>
                </div>

                <div>
                  <label className="block font-bold mb-1">Grammar Explanation (Admin Review)</label>
                  <textarea
                    rows={2}
                    value={questionForm.explanation}
                    onChange={(e) =>
                      setQuestionForm({ ...questionForm, explanation: e.target.value })
                    }
                    className="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 text-xs"
                  />
                </div>
              </div>

              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setQuestionModalOpen(false)}
                  className="px-4 py-2 rounded-xl bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 font-bold cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  className="px-5 py-2 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-bold shadow-xs cursor-pointer"
                >
                  Save Question
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default PlacementTestAdminTab;
