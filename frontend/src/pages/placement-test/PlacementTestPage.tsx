import React, { useState, useEffect, useRef } from 'react';
import { api } from '../../lib/api';
import { useAuthStore } from '../../store/authStore';
import confetti from 'canvas-confetti';
import {
  Clock,
  FileText,
  Zap,
  ArrowRight,
  ArrowLeft,
  CheckCircle2,
  AlertCircle,
  Globe,
  Award,
  Sparkles,
  Phone,
  Mail,
  User,
  ShieldAlert,
  RotateCcw,
  Printer,
  Download,
} from 'lucide-react';
import {
  printPlacementCertificate,
  downloadCertificateHtml,
} from '../../utils/placementCertificateGenerator';

interface PublicAssessment {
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
  isDefault: boolean;
  questionCount: number;
}

interface Question {
  id: string;
  orderNumber: number;
  questionText: string;
  questionTextHe?: string;
  questionTextAr?: string;
  optionA: string;
  optionAHe?: string;
  optionAAr?: string;
  optionB: string;
  optionBHe?: string;
  optionBAr?: string;
  optionC: string;
  optionCHe?: string;
  optionCAr?: string;
  optionD: string;
  optionDHe?: string;
  optionDAr?: string;
  level: string;
  explanation?: string;
  explanationHe?: string;
  explanationAr?: string;
}

type Lang = 'he' | 'en' | 'ar';

/**
 * Strips any Hebrew or Arabic translations in parentheses, brackets, or after dashes/slashes,
 * guaranteeing an English placement test renders in clean, pure English only.
 */
function cleanEnglishText(str?: string | null): string {
  if (!str) return '';
  let cleaned = str.replace(/\s*\([^)]*[\u0590-\u05FF\u0600-\u06FF][^)]*\)/g, '');
  cleaned = cleaned.replace(/\s*\[[^\]]*[\u0590-\u05FF\u0600-\u06FF][^\]]*\]/g, '');
  cleaned = cleaned.replace(/\s*[-—/]\s*[\u0590-\u05FF\u0600-\u06FF\s]+$/g, '');
  return cleaned.trim();
}

/**
 * Formats question/option text strictly in the assessment's target language.
 * NEVER translates into the user's UI language so answers/translations never leak.
 */
function formatExamContent(text: string | undefined | null, targetLanguage: string): string {
  if (!text) return '';
  if (targetLanguage === 'en') {
    return cleanEnglishText(text);
  }
  return text.trim();
}

function getAssessmentTitle(a: PublicAssessment | null, uiLang: Lang): string {
  if (!a) return uiLang === 'ar' ? 'اختبار تحديد المستوى' : uiLang === 'he' ? 'מבחן רמה' : 'Placement Test';
  if (uiLang === 'he' && a.titleHe) return a.titleHe;
  if (uiLang === 'ar' && a.titleAr) return a.titleAr;
  return a.title;
}

function getAssessmentDesc(a: PublicAssessment | null, uiLang: Lang): string {
  if (!a) return '';
  if (uiLang === 'he' && a.descriptionHe) return a.descriptionHe;
  if (uiLang === 'ar' && a.descriptionAr) return a.descriptionAr;
  return a.description || '';
}

function getTargetLangDisplay(targetLang: string, uiLang: Lang): { flag: string; name: string } {
  const code = (targetLang || 'en').toLowerCase();
  if (code === 'he') {
    return {
      flag: '🇮🇱',
      name: uiLang === 'ar' ? 'اللغة العبرية' : uiLang === 'he' ? 'עברית' : 'Hebrew',
    };
  }
  if (code === 'ar') {
    return {
      flag: '🇸🇦',
      name: uiLang === 'ar' ? 'اللغة العربية' : uiLang === 'he' ? 'ערבית' : 'Arabic',
    };
  }
  return {
    flag: '🇺🇸',
    name: uiLang === 'ar' ? 'اللغة الإنجليزية' : uiLang === 'he' ? 'אנגלית' : 'English',
  };
}

export const PlacementTestPage: React.FC = () => {
  const globalLang = useAuthStore((state) => state.language);
  const setGlobalLang = useAuthStore((state) => state.setLanguage);
  const [lang, setLang] = useState<Lang>(() =>
    ['he', 'en', 'ar'].includes(globalLang) ? (globalLang as Lang) : 'he'
  );

  // Sync state if global language is toggled in Navbar
  useEffect(() => {
    if (globalLang && ['he', 'en', 'ar'].includes(globalLang) && globalLang !== lang) {
      setLang(globalLang as Lang);
    }
  }, [globalLang]);

  const handleLangChange = (newLang: Lang) => {
    setLang(newLang);
    setGlobalLang(newLang);
  };

  const [step, setStep] = useState<'instructions' | 'welcome' | 'exam' | 'result'>('instructions');

  // Multi-Assessment State
  const [assessments, setAssessments] = useState<PublicAssessment[]>([]);
  const [selectedAssessmentId, setSelectedAssessmentId] = useState<string>('');
  const [loadingAssessments, setLoadingAssessments] = useState(true);

  // Candidate Registration Data
  const [firstName, setFirstName] = useState('');
  const [lastName, setLastName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [formError, setFormError] = useState<string | null>(null);
  const [checkingEligibility, setCheckingEligibility] = useState(false);

  // Exam Questions & State
  const [questions, setQuestions] = useState<Question[]>([]);
  const [loadingQuestions, setLoadingQuestions] = useState(false);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [selectedOption, setSelectedOption] = useState<string | null>(null);
  const [answers, setAnswers] = useState<
    Array<{ questionId: string; orderNumber: number; selectedOption: string }>
  >([]);
  const [wrongCount, setWrongCount] = useState(0);
  const [checkingAnswer, setCheckingAnswer] = useState(false);
  const [timeLeft, setTimeLeft] = useState(20 * 60);
  const [submitting, setSubmitting] = useState(false);
  const [examResult, setExamResult] = useState<any>(null);
  const [submitError, setSubmitError] = useState<string | null>(null);
  const [lastSubmittedAnswers, setLastSubmittedAnswers] = useState<
    Array<{ questionId: string; orderNumber: number; selectedOption: string }>
  >([]);
  const [stoppedEarlyModal, setStoppedEarlyModal] = useState(false);

  const selectedAssessment =
    assessments.find((a) => a.id === selectedAssessmentId) || assessments[0] || null;

  const examTargetLang = (selectedAssessment?.targetLanguage || 'en').toLowerCase() as Lang;
  const examIsRTL = examTargetLang === 'he' || examTargetLang === 'ar';
  const durationMinutes = selectedAssessment?.durationMinutes || 20;
  const maxMistakes = selectedAssessment?.maxMistakes || 4;
  const totalQuestionCount = questions.length || selectedAssessment?.questionCount || 0;

  // Timer & Answers Refs
  const timerRef = useRef<any>(null);
  const answersRef = useRef(answers);
  useEffect(() => {
    answersRef.current = answers;
  }, [answers]);

  const isRTL = lang === 'he' || lang === 'ar';
  const isExamActive = step === 'exam';
  const effectiveIsRTL = isExamActive ? examIsRTL : isRTL;

  // Apply direction to HTML element on change
  useEffect(() => {
    document.documentElement.dir = effectiveIsRTL ? 'rtl' : 'ltr';
    document.documentElement.lang = isExamActive ? examTargetLang : lang;
  }, [lang, effectiveIsRTL, isExamActive, examTargetLang]);

  // 1. Load active assessments on mount and honor ?assessment=<slug-or-id>
  useEffect(() => {
    const fetchAssessments = async () => {
      setLoadingAssessments(true);
      try {
        const res = await api.get('/placement-test/assessments');
        const list: PublicAssessment[] = res.data?.assessments || [];
        setAssessments(list);

        if (list.length > 0) {
          const params = new URLSearchParams(window.location.search);
          const queryParam = params.get('assessment')?.trim().toLowerCase();
          const matched = queryParam
            ? list.find(
                (a) =>
                  a.slug.toLowerCase() === queryParam ||
                  a.id.toLowerCase() === queryParam ||
                  a.targetLanguage.toLowerCase() === queryParam
              )
            : null;
          const fallback = list.find((a) => a.isDefault) || list[0];
          setSelectedAssessmentId((matched || fallback).id);
        }
      } catch (err) {
        console.error('Failed to load placement assessments:', err);
      } finally {
        setLoadingAssessments(false);
      }
    };
    fetchAssessments();
  }, []);

  // 2. Load questions whenever selected assessment changes
  useEffect(() => {
    const fetchQuestions = async () => {
      setLoadingQuestions(true);
      try {
        const res = await api.get('/placement-test/config', {
          params: selectedAssessmentId ? { assessment: selectedAssessmentId } : undefined,
        });
        if (res.data?.questions) {
          setQuestions(res.data.questions);
        }
      } catch (err) {
        console.error('Failed to load placement questions:', err);
      } finally {
        setLoadingQuestions(false);
      }
    };
    if (!loadingAssessments) {
      fetchQuestions();
    }
  }, [selectedAssessmentId, loadingAssessments]);

  // Timer Countdown in Exam Step
  useEffect(() => {
    if (step === 'exam') {
      timerRef.current = setInterval(() => {
        setTimeLeft((prev) => {
          if (prev <= 1) {
            clearInterval(timerRef.current);
            handleAutoSubmit();
            return 0;
          }
          return prev - 1;
        });
      }, 1000);
    } else {
      if (timerRef.current) clearInterval(timerRef.current);
    }
    return () => {
      if (timerRef.current) clearInterval(timerRef.current);
    };
  }, [step]);

  const formatTimer = (seconds: number) => {
    const m = Math.floor(seconds / 60);
    const s = seconds % 60;
    return `${m}:${s < 10 ? '0' : ''}${s}`;
  };

  // Step 1: Validate Registration & Check Eligibility
  const handleStartRegistration = async (e: React.FormEvent) => {
    e.preventDefault();
    setFormError(null);

    if (questions.length === 0) {
      setFormError(
        lang === 'he'
          ? 'אין שאלות זמינות כרגע למבחן זה. נא לבחור מבחן אחר.'
          : lang === 'ar'
          ? 'لا توجد أسئلة متاحة حالياً لهذا الاختبار. يرجى اختيار اختبار آخر.'
          : 'No questions are currently available for this assessment. Please select another test.'
      );
      return;
    }

    if (!firstName.trim() || !lastName.trim() || !email.trim() || !phone.trim()) {
      setFormError(
        lang === 'he'
          ? 'נא למלא את כל השדות כדי להמשיך'
          : lang === 'ar'
          ? 'يرجى ملء جميع الحقول للمتابعة'
          : 'Please fill in all fields to proceed'
      );
      return;
    }

    setCheckingEligibility(true);
    try {
      const res = await api.post('/placement-test/check-eligibility', {
        email: email.trim(),
        phone: phone.trim(),
        assessmentId: selectedAssessment?.id,
      });

      if (!res.data.eligible) {
        setFormError(
          lang === 'he'
            ? `כבר ביצעת את המבחן הזה בעבר. הרמה שנקבעה: ${res.data.submission?.evaluatedLevel || 'A1'}. מותר ניסיון אחד בלבד.`
            : lang === 'ar'
            ? `لقد أجريت هذا الاختبار مسبقاً. المستوى المقيّم: ${res.data.submission?.evaluatedLevel || 'A1'}. يُسمح بمحاولة واحدة فقط.`
            : `You have already completed this test. Evaluated Level: ${res.data.submission?.evaluatedLevel || 'A1'}. Only 1 attempt is allowed.`
        );
        return;
      }

      setStep('welcome');
    } catch (err: any) {
      setFormError(err.response?.data?.error || 'Validation error. Please verify your details.');
    } finally {
      setCheckingEligibility(false);
    }
  };

  // Step 2 -> Step 3: Advance to Exam
  const handleLaunchExam = () => {
    setStep('exam');
    setCurrentIndex(0);
    setSelectedOption(null);
    setAnswers([]);
    setWrongCount(0);
    setSubmitError(null);
    setStoppedEarlyModal(false);
    setTimeLeft(durationMinutes * 60);
  };

  // Step 3: Handle Answer Option Selection & Next
  const handleAnswerQuestion = (optionKey: string) => {
    setSelectedOption(optionKey);
  };

  const handleNextQuestion = async () => {
    if (!selectedOption || checkingAnswer || submitting) return;

    const currentQ = questions[currentIndex];
    const newAnswers = [
      ...answers,
      {
        questionId: currentQ.id,
        orderNumber: currentQ.orderNumber,
        selectedOption,
      },
    ];
    setAnswers(newAnswers);

    setCheckingAnswer(true);
    let nextWrongCount = wrongCount;
    try {
      const checkRes = await api.post('/placement-test/check-answer', {
        assessmentId: selectedAssessment?.id,
        questionId: currentQ.id,
        orderNumber: currentQ.orderNumber,
        selectedOption,
      });
      if (checkRes.data?.isMistake) {
        nextWrongCount = wrongCount + 1;
        setWrongCount(nextWrongCount);
      }
    } catch (err) {
      console.error('Check answer failed:', err);
      if (selectedOption === 'DONT_KNOW') {
        nextWrongCount = wrongCount + 1;
        setWrongCount(nextWrongCount);
      }
    } finally {
      setCheckingAnswer(false);
    }

    // Stop immediately when maxMistakes are reached
    if (nextWrongCount >= maxMistakes) {
      await submitFinalTest(newAnswers, true);
      return;
    }

    // Advance or Finish
    if (currentIndex + 1 < questions.length) {
      setCurrentIndex((prev) => prev + 1);
      setSelectedOption(null);
    } else {
      await submitFinalTest(newAnswers, false);
    }
  };

  const handleAutoSubmit = () => {
    submitFinalTest(answersRef.current, false);
  };

  const submitFinalTest = async (
    collectedAnswers: typeof answers,
    stoppedByMistakes = false
  ) => {
    setSubmitting(true);
    setSubmitError(null);
    setLastSubmittedAnswers(collectedAnswers);
    try {
      const res = await api.post('/placement-test/submit', {
        assessmentId: selectedAssessment?.id,
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        phone: phone.trim(),
        nativeLanguage: lang,
        timeSpentSeconds: Math.max(0, durationMinutes * 60 - timeLeft),
        answers: collectedAnswers,
      });

      setExamResult(res.data);
      setStep('result');
      if (stoppedByMistakes || res.data?.stoppedEarly) {
        setStoppedEarlyModal(true);
      } else {
        confetti({
          particleCount: 120,
          spread: 80,
          origin: { y: 0.6 },
        });
      }
    } catch (err: any) {
      console.error('Submission failed:', err);
      const msg =
        err.response?.data?.error ||
        err.response?.data?.message ||
        'Failed to submit test. Please try again or contact support.';
      setSubmitError(msg);
    } finally {
      setSubmitting(false);
    }
  };

  const targetLangDisplay = getTargetLangDisplay(examTargetLang, lang);
  const activeAssessmentTitle = getAssessmentTitle(selectedAssessment, lang);

  // Exam UI chrome strictly in the target language being tested
  const examChrome =
    examTargetLang === 'he'
      ? {
          headerTitle: `Engrew Academy • ${selectedAssessment?.titleHe || selectedAssessment?.title || 'מבחן רמה בעברית'}`,
          questionOf: `שאלה ${currentIndex + 1} מתוך ${questions.length}`,
          mistakesLabel: `טעויות: ${wrongCount} / ${maxMistakes}`,
          dontKnow: 'אינני יודע / לא בטוח',
          next: 'השאלה הבאה',
          finish: 'סיום והגשת המבחן',
          checking: 'בודק...',
          submitting: 'שולח...',
        }
      : examTargetLang === 'ar'
      ? {
          headerTitle: `Engrew Academy • ${selectedAssessment?.titleAr || selectedAssessment?.title || 'اختبار تحديد المستوى'}`,
          questionOf: `السؤال ${currentIndex + 1} من ${questions.length}`,
          mistakesLabel: `الأخطاء: ${wrongCount} / ${maxMistakes}`,
          dontKnow: 'لا أعرف',
          next: 'السؤال التالي',
          finish: 'إنهاء وتسليم الاختبار',
          checking: 'جاري التحقق...',
          submitting: 'جاري الإرسال...',
        }
      : {
          headerTitle: `Engrew Academy • ${selectedAssessment?.title || 'English Placement Test'}`,
          questionOf: `Question ${currentIndex + 1} of ${questions.length}`,
          mistakesLabel: `Mistakes: ${wrongCount} / ${maxMistakes}`,
          dontKnow: "I don't know",
          next: 'Next Question',
          finish: 'Finish & Submit Test',
          checking: 'Checking...',
          submitting: 'Submitting...',
        };

  // UI Translations Map (for Step 1, Step 2, Step 4)
  const t = {
    he: {
      pickerTitle: 'באיזו שפה תרצה לבדוק את הרמה שלך?',
      pickerSubtitle: 'בחר את מבחן הרמה המתאים לשפה שאתה רוצה ללמוד — השאלות יופיעו בשפת היעד בלבד.',
      instructionsTitle: 'הוראות למבחן:',
      instructions: [
        `ענו על כל השאלות: בסך הכל ישנן ${totalQuestionCount} שאלות, שבהן יש לבחור תשובה אחת בלבד.`,
        'היו כנים: כדי להפיק את המרב מהמבחן, הקפידו שהתשובות שלכם ישקפו את המציאות. אם אינכם יודעים את התשובה, בחרו באפשרות "אינני יודע". איש אינו שופט אתכם!',
        'קראו את השאלות בעיון: אל תמהרו בקריאת השאלות, וודאו שאתם מבינים אותן היטב לפני שאתם עונים.',
        'בדקו את התוצאות: לאחר סיום המבחן, תקבלו הערכה משוערת של הרמה הנוכחית שלכם.',
      ],
      highlights: {
        noFees: 'בלי תשלום',
        results: 'התוצאות מיידיות',
        questions: `${totalQuestionCount} שאלות`,
        time: `${durationMinutes} דקות`,
      },
      form: {
        title: 'פרטים אישיים לפני תחילת המבחן',
        subtitle: 'התוצאות וההמלצות יישלחו גם לכתובת האימייל והוואטסאפ שלך.',
        firstName: 'שם פרטי',
        lastName: 'שם משפחה',
        email: 'כתובת אימייל',
        phone: 'מספר טלפון / וואטסאפ',
        startBtn: 'התחלת המבחן',
        checking: 'בודק זכאות...',
      },
      welcome: {
        quote: `ברוכים הבאים ל${activeAssessmentTitle}!`,
        subtitle: `מבחן זה בוחן את הידע שלך ב${targetLangDisplay.name}.`,
        levelNote: 'השאלות מתחילות ברמה בסיסית (A1) והופכות לקשות יותר בהדרגה.',
        b1: `ענו על כל ${totalQuestionCount} השאלות.`,
        b2: `המבחן מסתיים אוטומטית לאחר ${maxMistakes} תשובות שגויות.`,
        b3: 'השאלות והתשובות יוצגו בשפת היעד בלבד ללא תרגום.',
        letsStart: 'בואו נתחיל!',
      },
      result: {
        congrats: 'כל הכבוד! סיימת את מבחן הרמה',
        evaluatedLevel: `רמת ה${targetLangDisplay.name} המשוערת שלך:`,
        correctAnswers: `תשובות נכונות מתוך ${examResult?.totalQuestions || totalQuestionCount}`,
        printTitle: 'תעודת רמה רשמית CEFR',
        printDesc: 'הדפס או שמור כ-PDF את תעודת ההערכה הרשמית שלך המעוצבת לפי תקן CEFR האירופי.',
        printBtn: 'הדפסת תעודת הרמה (PDF)',
        downloadBtn: 'הורדת תעודה (HTML/PDF)',
      },
    },
    en: {
      pickerTitle: 'Which language would you like to take the placement test for?',
      pickerSubtitle:
        'Select the language you want to learn — all exam questions are presented strictly in that target language.',
      instructionsTitle: 'Test instructions:',
      instructions: [
        `Answer all questions: There are ${totalQuestionCount} single-select questions in total.`,
        "Be honest: To get the most out of the test, make sure your answers are real. If you don't know the answer, select “I don't know”. No one is judging you!",
        "Read questions carefully: Don't rush when you read the questions and make sure you understand them before answering.",
        "Check your results: After the test, you'll get an approximate evaluation of your current level.",
      ],
      highlights: {
        noFees: 'No fees',
        results: 'Immediate results',
        questions: `${totalQuestionCount} questions`,
        time: `${durationMinutes} minutes`,
      },
      form: {
        title: 'Candidate Information Before Starting',
        subtitle: 'Your evaluation results and personalized learning path will be saved.',
        firstName: 'First Name',
        lastName: 'Last Name',
        email: 'Email Address',
        phone: 'Phone / WhatsApp',
        startBtn: 'Start the test',
        checking: 'Verifying eligibility...',
      },
      welcome: {
        quote: `Welcome to the ${activeAssessmentTitle}!`,
        subtitle: `This test evaluates your knowledge of ${targetLangDisplay.name}.`,
        levelNote:
          'The questions start at Elementary (A1) level and become gradually more difficult.',
        b1: `Answer all ${totalQuestionCount} questions.`,
        b2: `The test stops automatically after ${maxMistakes} wrong answers.`,
        b3: `All questions and options appear strictly in ${targetLangDisplay.name} with no translations.`,
        letsStart: "Let's start!",
      },
      result: {
        congrats: 'Congratulations! You have completed the test',
        evaluatedLevel: `Your Evaluated ${targetLangDisplay.name} Level:`,
        correctAnswers: `correct answers out of ${examResult?.totalQuestions || totalQuestionCount}`,
        printTitle: 'Official CEFR Placement Certificate',
        printDesc:
          'Print or save as PDF your verified certificate formatted according to the CEFR standard.',
        printBtn: 'Print Your Level (PDF Certificate)',
        downloadBtn: 'Download Certificate (HTML/PDF)',
      },
    },
    ar: {
      pickerTitle: 'أي لغة ترغب في تحديد مستواك فيها؟',
      pickerSubtitle:
        'اختر اختبار اللغة التي ترغب في تعلمها — ستظهر جميع أسئلة الاختبار بلغة الاختبار فقط دون ترجمة.',
      instructionsTitle: 'تعليمات الاختبار:',
      instructions: [
        `أجب عن جميع الأسئلة: يتكون الاختبار من ${totalQuestionCount} سؤالاً، ولكل سؤال إجابة واحدة صحيحة.`,
        'كن صادقاً: للحصول على أدق تقييم ممكن، تأكد من أن إجاباتك تعبر عن واقعك. إذا كنت لا تعرف الإجابة، فاختر "لا أعرف". لا أحد يقيّمك أو يحكم عليك!',
        'اقرأ الأسئلة بعناية: لا تتسرع في قراءة الأسئلة، وتأكد من فهمها جيداً قبل تقديم إجابتك.',
        'اطلع على نتائجك: بعد الانتهاء من الاختبار، ستحصل على تقييم تقريبي لمستواك الحالي.',
      ],
      highlights: {
        noFees: 'بدون أي رسوم',
        results: 'نتائج فورية',
        questions: `${totalQuestionCount} سؤالاً`,
        time: `${durationMinutes} دقيقة`,
      },
      form: {
        title: 'البيانات الشخصية قبل بدء الاختبار',
        subtitle: 'سيتم إرسال نتيجتك وخطة التطوير الموصى بها إلى بريدك ورقم الواتساب.',
        firstName: 'الاسم الأول',
        lastName: 'اسم العائلة',
        email: 'البريد الإلكتروني',
        phone: 'رقم الهاتف / الواتساب',
        startBtn: 'ابدأ الاختبار',
        checking: 'جاري التحقق...',
      },
      welcome: {
        quote: `مرحباً بك في ${activeAssessmentTitle}!`,
        subtitle: `يقيم هذا الاختبار مستواك في ${targetLangDisplay.name}.`,
        levelNote: 'تبدأ الأسئلة من المستوى التأسيسي (A1) وتزداد صعوبة بالتدريج.',
        b1: `أجب عن جميع الأسئلة (${totalQuestionCount} سؤالاً).`,
        b2: `ينتهي الاختبار تلقائياً بعد ${maxMistakes} إجابات خاطئة.`,
        b3: `تظهر جميع الأسئلة والخيارات بلغة الاختبار (${targetLangDisplay.name}) فقط دون ترجمة.`,
        letsStart: 'لنبدأ الآن!',
      },
      result: {
        congrats: 'أحسنت! لقد أكملت اختبار تحديد المستوى بنجاح',
        evaluatedLevel: `مستواك المقدر في ${targetLangDisplay.name}:`,
        correctAnswers: `إجابة صحيحة من أصل ${examResult?.totalQuestions || totalQuestionCount}`,
        printTitle: 'شهادة المستوى الرسمية معيار CEFR',
        printDesc: 'اطبع أو احفظ بصيغة PDF شهادتك المعتمدة المصممة وفق المعايير الأوروبية للغات.',
        printBtn: 'طباعة شهادة مستواك (PDF)',
        downloadBtn: 'تحميل الشهادة (HTML/PDF)',
      },
    },
  }[lang];

  return (
    <div
      className={`min-h-screen bg-slate-50 dark:bg-slate-950 text-slate-800 dark:text-slate-100 font-sans ${
        effectiveIsRTL ? 'rtl' : 'ltr'
      }`}
      dir={effectiveIsRTL ? 'rtl' : 'ltr'}
    >
      {/* Top Header Navigation */}
      <header className="sticky top-0 z-30 bg-white/90 dark:bg-slate-900/90 backdrop-blur-md border-b border-slate-200 dark:border-slate-800 px-4 lg:px-8 py-3 flex items-center justify-center shadow-xs">
        {isExamActive ? (
          <div
            className="flex items-center gap-2 font-bold text-xs sm:text-sm text-slate-700 dark:text-slate-200"
            dir={examIsRTL ? 'rtl' : 'ltr'}
          >
            <span className="w-2 h-2 rounded-full bg-emerald-500 animate-pulse" />
            <span>{examChrome.headerTitle}</span>
          </div>
        ) : (
          <div className="flex items-center gap-1.5 p-1 bg-slate-100 dark:bg-slate-800 rounded-xl border border-slate-200 dark:border-slate-700">
            <button
              onClick={() => handleLangChange('he')}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${
                lang === 'he'
                  ? 'bg-white dark:bg-slate-900 text-teal-600 dark:text-teal-400 shadow-xs'
                  : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
              }`}
            >
              <span>🇮🇱</span>
              <span>עברית</span>
            </button>
            <button
              onClick={() => handleLangChange('ar')}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${
                lang === 'ar'
                  ? 'bg-white dark:bg-slate-900 text-teal-600 dark:text-teal-400 shadow-xs'
                  : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
              }`}
            >
              <span>🇸🇦</span>
              <span>العربية</span>
            </button>
            <button
              onClick={() => handleLangChange('en')}
              className={`px-3 py-1.5 rounded-lg text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${
                lang === 'en'
                  ? 'bg-white dark:bg-slate-900 text-teal-600 dark:text-teal-400 shadow-xs'
                  : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
              }`}
            >
              <span>🇺🇸</span>
              <span>English</span>
            </button>
          </div>
        )}
      </header>

      {/* Main Container */}
      <main className="max-w-4xl mx-auto px-4 py-8 lg:py-12">
        {/* ========================================================================= */}
        {/* STEP 1: ASSESSMENT LANGUAGE PICKER + INSTRUCTIONS + REGISTRATION FORM     */}
        {/* ========================================================================= */}
        {step === 'instructions' && (
          <div className="space-y-8 animate-in fade-in duration-300">
            {/* Language / Assessment Selector */}
            {assessments.length > 0 && (
              <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl p-6 lg:p-7 shadow-sm space-y-4">
                <div className="space-y-1">
                  <div className="flex items-center gap-2 text-teal-600 dark:text-teal-400">
                    <Globe className="w-5 h-5" />
                    <h1 className="text-lg lg:text-xl font-extrabold text-slate-900 dark:text-white tracking-tight">
                      {t.pickerTitle}
                    </h1>
                  </div>
                  <p className="text-xs sm:text-sm text-slate-500 dark:text-slate-400">
                    {t.pickerSubtitle}
                  </p>
                </div>

                <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
                  {assessments.map((a) => {
                    const isSelected = selectedAssessment?.id === a.id;
                    const langInfo = getTargetLangDisplay(a.targetLanguage, lang);
                    const title = getAssessmentTitle(a, lang);
                    const desc = getAssessmentDesc(a, lang);

                    return (
                      <button
                        key={a.id}
                        type="button"
                        onClick={() => {
                          setSelectedAssessmentId(a.id);
                          setFormError(null);
                        }}
                        className={`p-4 rounded-2xl border-2 text-start transition-all flex items-start justify-between gap-3 cursor-pointer ${
                          isSelected
                            ? 'bg-teal-50/70 dark:bg-teal-950/40 border-teal-500 ring-2 ring-teal-500/20 shadow-sm'
                            : 'bg-slate-50/50 dark:bg-slate-800/40 border-slate-200 dark:border-slate-700 hover:border-teal-300 dark:hover:border-teal-700'
                        }`}
                      >
                        <div className="space-y-1.5 min-w-0">
                          <div className="flex items-center gap-2">
                            <span className="text-2xl leading-none">{langInfo.flag}</span>
                            <span className="text-base font-extrabold text-slate-900 dark:text-white truncate">
                              {title}
                            </span>
                          </div>
                          {desc && (
                            <p className="text-xs text-slate-500 dark:text-slate-400 line-clamp-2">
                              {desc}
                            </p>
                          )}
                          <div className="flex flex-wrap items-center gap-2 pt-1 text-[11px] font-bold text-slate-600 dark:text-slate-300">
                            <span className="px-2 py-0.5 rounded-md bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700">
                              {a.questionCount} Qs
                            </span>
                            <span className="px-2 py-0.5 rounded-md bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700">
                              {a.durationMinutes} min
                            </span>
                          </div>
                        </div>

                        <div
                          className={`w-6 h-6 rounded-full border-2 flex items-center justify-center shrink-0 mt-0.5 transition-all ${
                            isSelected
                              ? 'bg-teal-600 border-teal-600 text-white'
                              : 'border-slate-300 dark:border-slate-600'
                          }`}
                        >
                          {isSelected && <CheckCircle2 className="w-4 h-4" />}
                        </div>
                      </button>
                    );
                  })}
                </div>
              </div>
            )}

            {/* Header Title & Instructions */}
            <div className="space-y-3">
              <h2 className="text-2xl lg:text-3xl font-extrabold text-slate-900 dark:text-white tracking-tight">
                {t.instructionsTitle}
              </h2>
              <div className="space-y-2.5 text-sm lg:text-base text-slate-700 dark:text-slate-300 leading-relaxed">
                {t.instructions.map((inst, idx) => (
                  <div key={idx} className="flex items-start gap-2.5">
                    <span className="font-bold text-teal-600 dark:text-teal-400 shrink-0">
                      {idx + 1}.
                    </span>
                    <span>{inst}</span>
                  </div>
                ))}
              </div>
            </div>

            {/* 4 Feature Badges */}
            <div className="grid grid-cols-2 md:grid-cols-4 gap-4 py-4 border-y border-slate-200 dark:border-slate-800">
              <div className="flex items-center gap-3 p-3 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs">
                <div className="w-10 h-10 rounded-xl bg-teal-50 dark:bg-teal-950/50 text-teal-600 dark:text-teal-400 flex items-center justify-center shrink-0">
                  <ArrowRight className="w-5 h-5 rotate-180" />
                </div>
                <div>
                  <span className="block text-xs text-slate-500 dark:text-slate-400 font-medium leading-none">
                    Engrew Free
                  </span>
                  <span className="text-sm font-bold text-slate-900 dark:text-white">
                    {t.highlights.noFees}
                  </span>
                </div>
              </div>

              <div className="flex items-center gap-3 p-3 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs">
                <div className="w-10 h-10 rounded-xl bg-emerald-50 dark:bg-emerald-950/50 text-emerald-600 dark:text-emerald-400 flex items-center justify-center shrink-0">
                  <FileText className="w-5 h-5" />
                </div>
                <div>
                  <span className="block text-xs text-slate-500 dark:text-slate-400 font-medium leading-none">
                    Questions
                  </span>
                  <span className="text-sm font-bold text-slate-900 dark:text-white">
                    {t.highlights.questions}
                  </span>
                </div>
              </div>

              <div className="flex items-center gap-3 p-3 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs">
                <div className="w-10 h-10 rounded-xl bg-amber-50 dark:bg-amber-950/50 text-amber-600 dark:text-amber-400 flex items-center justify-center shrink-0">
                  <Zap className="w-5 h-5" />
                </div>
                <div>
                  <span className="block text-xs text-slate-500 dark:text-slate-400 font-medium leading-none">
                    Instant CEFR
                  </span>
                  <span className="text-sm font-bold text-slate-900 dark:text-white">
                    {t.highlights.results}
                  </span>
                </div>
              </div>

              <div className="flex items-center gap-3 p-3 rounded-2xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 shadow-2xs">
                <div className="w-10 h-10 rounded-xl bg-purple-50 dark:bg-purple-950/50 text-purple-600 dark:text-purple-400 flex items-center justify-center shrink-0">
                  <Clock className="w-5 h-5" />
                </div>
                <div>
                  <span className="block text-xs text-slate-500 dark:text-slate-400 font-medium leading-none">
                    Time Limit
                  </span>
                  <span className="text-sm font-bold text-slate-900 dark:text-white">
                    {t.highlights.time}
                  </span>
                </div>
              </div>
            </div>

            {/* Candidate Registration Form */}
            <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl p-6 lg:p-8 shadow-sm space-y-6">
              <div>
                <h3 className="text-lg font-bold text-slate-900 dark:text-white">
                  {t.form.title}
                </h3>
                <p className="text-xs text-slate-500 dark:text-slate-400 mt-1">
                  {t.form.subtitle}
                </p>
              </div>

              {formError && (
                <div className="p-4 rounded-2xl bg-red-50 dark:bg-red-950/40 border border-red-200 dark:border-red-800 flex items-center gap-3 text-red-700 dark:text-red-300 text-xs font-semibold">
                  <AlertCircle className="w-5 h-5 shrink-0" />
                  <span>{formError}</span>
                </div>
              )}

              <form onSubmit={handleStartRegistration} className="space-y-4">
                <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-xs font-bold text-slate-700 dark:text-slate-300 mb-1.5">
                      {t.form.firstName} *
                    </label>
                    <div className="relative">
                      <User className="w-4 h-4 text-slate-400 absolute top-3.5 right-3 rtl:right-3 ltr:left-3" />
                      <input
                        type="text"
                        required
                        value={firstName}
                        onChange={(e) => setFirstName(e.target.value)}
                        placeholder={lang === 'he' ? 'דוד / יונתן / John' : 'John / David'}
                        className={`w-full py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800/60 text-sm focus:outline-hidden focus:ring-2 focus:ring-teal-500 ${
                          isRTL ? 'pr-9 pl-3 text-right' : 'pl-9 pr-3 text-left'
                        }`}
                      />
                    </div>
                  </div>

                  <div>
                    <label className="block text-xs font-bold text-slate-700 dark:text-slate-300 mb-1.5">
                      {t.form.lastName} *
                    </label>
                    <div className="relative">
                      <User className="w-4 h-4 text-slate-400 absolute top-3.5 right-3 rtl:right-3 ltr:left-3" />
                      <input
                        type="text"
                        required
                        value={lastName}
                        onChange={(e) => setLastName(e.target.value)}
                        placeholder={lang === 'he' ? 'כהן / לוי / Cohen' : 'Smith / Cohen'}
                        className={`w-full py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800/60 text-sm focus:outline-hidden focus:ring-2 focus:ring-teal-500 ${
                          isRTL ? 'pr-9 pl-3 text-right' : 'pl-9 pr-3 text-left'
                        }`}
                      />
                    </div>
                  </div>
                </div>

                <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                  <div>
                    <label className="block text-xs font-bold text-slate-700 dark:text-slate-300 mb-1.5">
                      {t.form.email} *
                    </label>
                    <div className="relative">
                      <Mail className="w-4 h-4 text-slate-400 absolute top-3.5 right-3 rtl:right-3 ltr:left-3" />
                      <input
                        type="email"
                        required
                        value={email}
                        onChange={(e) => setEmail(e.target.value)}
                        placeholder="student@example.com"
                        className={`w-full py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800/60 text-sm focus:outline-hidden focus:ring-2 focus:ring-teal-500 ${
                          isRTL ? 'pr-9 pl-3 text-right' : 'pl-9 pr-3 text-left'
                        }`}
                      />
                    </div>
                  </div>

                  <div>
                    <label className="block text-xs font-bold text-slate-700 dark:text-slate-300 mb-1.5">
                      {t.form.phone} *
                    </label>
                    <div className="relative">
                      <Phone className="w-4 h-4 text-slate-400 absolute top-3.5 right-3 rtl:right-3 ltr:left-3" />
                      <input
                        type="tel"
                        required
                        value={phone}
                        onChange={(e) => setPhone(e.target.value)}
                        placeholder="+972 / +1 / +44 ..."
                        className={`w-full py-2.5 rounded-xl border border-slate-300 dark:border-slate-700 bg-slate-50 dark:bg-slate-800/60 text-sm focus:outline-hidden focus:ring-2 focus:ring-teal-500 ${
                          isRTL ? 'pr-9 pl-3 text-right' : 'pl-9 pr-3 text-left'
                        }`}
                      />
                    </div>
                  </div>
                </div>

                <div className="pt-2">
                  <button
                    type="submit"
                    disabled={checkingEligibility || loadingQuestions}
                    className="w-full py-3.5 rounded-2xl bg-teal-600 hover:bg-teal-700 text-white font-extrabold text-sm shadow-md hover:shadow-lg transition-all flex items-center justify-center gap-2 cursor-pointer disabled:opacity-60"
                  >
                    {checkingEligibility ? (
                      <span>{t.form.checking}</span>
                    ) : (
                      <>
                        <span>
                          {t.form.startBtn} ({targetLangDisplay.flag} {targetLangDisplay.name})
                        </span>
                        {isRTL ? (
                          <ArrowLeft className="w-4 h-4" />
                        ) : (
                          <ArrowRight className="w-4 h-4" />
                        )}
                      </>
                    )}
                  </button>
                </div>
              </form>
            </div>
          </div>
        )}

        {/* ========================================================================= */}
        {/* STEP 2: WELCOME SCREEN                                                    */}
        {/* ========================================================================= */}
        {step === 'welcome' && (
          <div className="max-w-2xl mx-auto bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl p-8 lg:p-12 shadow-md space-y-8 animate-in zoom-in-95 duration-300">
            <div className="text-4xl lg:text-5xl font-serif text-slate-400 dark:text-slate-600 leading-none select-none">
              &ldquo;
            </div>

            <div className="space-y-3">
              <div className="inline-flex items-center gap-2 px-3 py-1 rounded-full bg-teal-50 dark:bg-teal-950/60 text-teal-700 dark:text-teal-300 text-xs font-extrabold border border-teal-200 dark:border-teal-800">
                <span>{targetLangDisplay.flag}</span>
                <span>{activeAssessmentTitle}</span>
              </div>
              <h2 className="text-2xl lg:text-3xl font-extrabold text-slate-900 dark:text-white tracking-tight">
                {t.welcome.quote}
              </h2>
              <p className="text-base text-slate-600 dark:text-slate-300 font-medium">
                {t.welcome.subtitle}
              </p>
            </div>

            <p className="text-sm text-slate-500 dark:text-slate-400">{t.welcome.levelNote}</p>

            <div className="space-y-3 py-2 text-sm text-slate-700 dark:text-slate-300">
              <div className="flex items-center gap-3">
                <span className="text-emerald-500 text-base">✅</span>
                <span className="font-semibold">{t.welcome.b1}</span>
              </div>
              <div className="flex items-center gap-3">
                <span className="text-base">👀</span>
                <span className="font-semibold">{t.welcome.b2}</span>
              </div>
              <div className="flex items-center gap-3">
                <span className="text-base">🔒</span>
                <span className="font-semibold">{t.welcome.b3}</span>
              </div>
            </div>

            <div className="pt-4">
              <button
                onClick={handleLaunchExam}
                className="px-8 py-3.5 rounded-xl bg-[#ff4d88] hover:bg-[#ff3377] active:scale-98 text-white font-bold text-sm shadow-md hover:shadow-lg transition-all cursor-pointer"
              >
                {t.welcome.letsStart}
              </button>
            </div>
          </div>
        )}

        {/* ========================================================================= */}
        {/* STEP 3: EXAM INTERACTIVE EXPERIENCE (STRICTLY PURE TARGET LANGUAGE ONLY)  */}
        {/* ========================================================================= */}
        {step === 'exam' && questions.length > 0 && (
          <div
            className="space-y-6 animate-in fade-in duration-200"
            dir={examIsRTL ? 'rtl' : 'ltr'}
          >
            {/* Sticky Header with Timer & Progress */}
            <div
              className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-2xl p-4 shadow-xs flex flex-wrap items-center justify-between gap-4"
              dir={examIsRTL ? 'rtl' : 'ltr'}
            >
              <div className="flex items-center gap-3">
                <span className="text-xs font-bold px-2.5 py-1 rounded-lg bg-teal-100 dark:bg-teal-950/60 text-teal-700 dark:text-teal-300">
                  {examChrome.questionOf}
                </span>
                <span className="text-xs font-bold px-2.5 py-1 rounded-lg bg-indigo-50 dark:bg-indigo-950/50 text-indigo-600 dark:text-indigo-400">
                  CEFR: {questions[currentIndex]?.level || 'A1'}
                </span>
              </div>

              {/* Countdown Timer */}
              <div className="flex items-center gap-2 text-sm font-extrabold text-amber-600 dark:text-amber-400 px-3 py-1 bg-amber-50 dark:bg-amber-950/40 rounded-xl border border-amber-200 dark:border-amber-800">
                <Clock className="w-4 h-4 animate-pulse" />
                <span className="font-mono">{formatTimer(timeLeft)}</span>
              </div>

              {/* Live Mistakes Counter */}
              <div
                className={`flex items-center gap-2 text-xs font-bold px-3 py-1.5 rounded-xl border ${
                  wrongCount >= maxMistakes - 1
                    ? 'bg-rose-50 dark:bg-rose-950/50 border-rose-300 dark:border-rose-700 text-rose-700 dark:text-rose-300'
                    : wrongCount >= 1
                    ? 'bg-amber-50 dark:bg-amber-950/40 border-amber-200 dark:border-amber-800 text-amber-700 dark:text-amber-300'
                    : 'bg-slate-50 dark:bg-slate-800/60 border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-300'
                }`}
              >
                <ShieldAlert className="w-4 h-4 shrink-0" />
                <span>{examChrome.mistakesLabel}</span>
                {maxMistakes <= 8 && (
                  <div className="flex items-center gap-1 ms-1">
                    {Array.from({ length: maxMistakes }).map((_, idx) => (
                      <span
                        key={idx}
                        className={`w-2 h-2 rounded-full ${
                          idx < wrongCount ? 'bg-rose-500' : 'bg-slate-300 dark:bg-slate-600'
                        }`}
                      />
                    ))}
                  </div>
                )}
              </div>
            </div>

            {/* Progress Bar */}
            <div className="w-full h-2 rounded-full bg-slate-200 dark:bg-slate-800 overflow-hidden">
              <div
                className="h-full bg-gradient-to-r from-teal-500 to-emerald-500 transition-all duration-300"
                style={{ width: `${((currentIndex + 1) / questions.length) * 100}%` }}
              />
            </div>

            {/* Current Question Card - Strictly Target Language Only */}
            <div
              className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-3xl p-6 lg:p-10 shadow-sm space-y-6"
              dir={examIsRTL ? 'rtl' : 'ltr'}
            >
              <div className={`space-y-1 ${examIsRTL ? 'text-right' : 'text-left'}`}>
                <span className="text-xs font-bold text-teal-600 dark:text-teal-400 uppercase tracking-wider">
                  #{questions[currentIndex]?.orderNumber}
                </span>
                <h3 className="text-xl lg:text-2xl font-extrabold text-slate-900 dark:text-white leading-snug">
                  {formatExamContent(questions[currentIndex]?.questionText, examTargetLang)}
                </h3>
              </div>

              {/* 4 Standard Options - Strictly Target Language Only */}
              <div className="grid grid-cols-1 gap-3 pt-2">
                {[
                  {
                    key: 'A' as const,
                    text: formatExamContent(questions[currentIndex]?.optionA, examTargetLang),
                  },
                  {
                    key: 'B' as const,
                    text: formatExamContent(questions[currentIndex]?.optionB, examTargetLang),
                  },
                  {
                    key: 'C' as const,
                    text: formatExamContent(questions[currentIndex]?.optionC, examTargetLang),
                  },
                  {
                    key: 'D' as const,
                    text: formatExamContent(questions[currentIndex]?.optionD, examTargetLang),
                  },
                ].map(({ key, text }) => (
                  <button
                    key={key}
                    type="button"
                    onClick={() => handleAnswerQuestion(key)}
                    className={`w-full p-4 rounded-2xl font-semibold text-sm border transition-all flex items-center justify-between cursor-pointer ${
                      examIsRTL ? 'text-right' : 'text-left'
                    } ${
                      selectedOption === key
                        ? 'bg-teal-50 dark:bg-teal-950/50 border-teal-500 text-teal-900 dark:text-teal-100 ring-2 ring-teal-500/30'
                        : 'bg-slate-50/50 dark:bg-slate-800/40 border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-200 hover:bg-slate-100 dark:hover:bg-slate-800'
                    }`}
                  >
                    <div className="flex items-center gap-3">
                      <span
                        className={`w-7 h-7 rounded-lg flex items-center justify-center font-bold text-xs shrink-0 ${
                          selectedOption === key
                            ? 'bg-teal-600 text-white'
                            : 'bg-slate-200 dark:bg-slate-700 text-slate-700 dark:text-slate-300'
                        }`}
                      >
                        {key}
                      </span>
                      <span className="font-medium">{text}</span>
                    </div>
                    {selectedOption === key && (
                      <CheckCircle2 className="w-5 h-5 text-teal-600 dark:text-teal-400 shrink-0" />
                    )}
                  </button>
                ))}
              </div>

              {/* 5th Option: "I don't know" */}
              <div className="pt-2 border-t border-slate-100 dark:border-slate-800">
                <button
                  type="button"
                  onClick={() => handleAnswerQuestion('DONT_KNOW')}
                  className={`w-full p-3.5 rounded-2xl font-semibold text-xs border transition-all flex items-center justify-between cursor-pointer ${
                    examIsRTL ? 'text-right' : 'text-left'
                  } ${
                    selectedOption === 'DONT_KNOW'
                      ? 'bg-purple-50 dark:bg-purple-950/40 border-purple-500 text-purple-900 dark:text-purple-200 ring-2 ring-purple-500/30'
                      : 'bg-slate-50 dark:bg-slate-800/30 border-dashed border-slate-300 dark:border-slate-700 text-slate-500 dark:text-slate-400 hover:text-slate-800 dark:hover:text-slate-200'
                  }`}
                >
                  <div className="flex items-center gap-2.5">
                    <span className="text-base">🤷🏽</span>
                    <span>{examChrome.dontKnow}</span>
                  </div>
                  {selectedOption === 'DONT_KNOW' && (
                    <CheckCircle2 className="w-4 h-4 text-purple-600 dark:text-purple-400" />
                  )}
                </button>
              </div>

              {/* Navigation Actions */}
              <div className="flex items-center justify-between pt-4">
                <span className="text-xs text-slate-400">
                  {currentIndex + 1} / {questions.length}
                </span>

                <button
                  type="button"
                  disabled={!selectedOption || submitting || checkingAnswer}
                  onClick={handleNextQuestion}
                  className={`px-7 py-3 rounded-xl font-bold text-sm transition-all flex items-center gap-2 ${
                    selectedOption && !submitting && !checkingAnswer
                      ? 'bg-teal-600 hover:bg-teal-700 text-white shadow-md cursor-pointer'
                      : 'bg-slate-200 dark:bg-slate-800 text-slate-400 cursor-not-allowed'
                  }`}
                >
                  {submitting ? (
                    <span>{examChrome.submitting}</span>
                  ) : checkingAnswer ? (
                    <span>{examChrome.checking}</span>
                  ) : currentIndex + 1 === questions.length ? (
                    <>
                      <span>{examChrome.finish}</span>
                      <CheckCircle2 className="w-4 h-4" />
                    </>
                  ) : (
                    <>
                      <span>{examChrome.next}</span>
                      {examIsRTL ? (
                        <ArrowLeft className="w-4 h-4" />
                      ) : (
                        <ArrowRight className="w-4 h-4" />
                      )}
                    </>
                  )}
                </button>
              </div>
            </div>
          </div>
        )}

        {/* ========================================================================= */}
        {/* STEP 4: INSTANT RESULTS & CERTIFICATE CARD                                */}
        {/* ========================================================================= */}
        {step === 'result' && examResult && (
          <div className="max-w-2xl mx-auto space-y-8 animate-in zoom-in-95 duration-300">
            {/* Certificate Card */}
            <div className="bg-white dark:bg-slate-900 border-2 border-teal-500/40 rounded-3xl p-8 lg:p-12 shadow-lg text-center space-y-6 relative overflow-hidden">
              <div className="absolute top-0 right-0 left-0 h-2 bg-gradient-to-r from-teal-500 via-emerald-400 to-teal-600" />

              <div className="w-20 h-20 rounded-3xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 flex items-center justify-center mx-auto shadow-sm">
                <Award className="w-10 h-10" />
              </div>

              <div className="space-y-2">
                <span className="text-xs font-bold text-teal-600 dark:text-teal-400 uppercase tracking-widest block">
                  {targetLangDisplay.flag} {activeAssessmentTitle} • Engrew Verified
                </span>
                {examResult.stoppedEarly && (
                  <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-amber-50 dark:bg-amber-950/60 border border-amber-300 dark:border-amber-700 text-amber-800 dark:text-amber-300 text-xs font-bold mx-auto">
                    <ShieldAlert className="w-3.5 h-3.5" />
                    <span>
                      {lang === 'he'
                        ? `המבחן נעצר לאחר ${maxMistakes} טעויות — הרמה שלך נקבעה לפי השאלות שענית`
                        : lang === 'ar'
                        ? `توقف الاختبار عند الوصول إلى ${maxMistakes} أخطاء — تم تحديد مستواك بناءً على إجاباتك`
                        : `Exam stopped at ${maxMistakes} mistakes limit — your CEFR level was determined from your answers`}
                    </span>
                  </div>
                )}
                <h2 className="text-2xl lg:text-3xl font-extrabold text-slate-900 dark:text-white">
                  {examResult.stoppedEarly
                    ? lang === 'he'
                      ? `המבחן נעצר — נקבעה רמתך, ${firstName}`
                      : lang === 'ar'
                      ? `توقف الاختبار — تم تقدير مستواك، ${firstName}`
                      : `Test Stopped — Level Estimated, ${firstName}`
                    : `${t.result.congrats}, ${firstName}!`}
                </h2>
                <p className="text-sm text-slate-500 dark:text-slate-400">
                  {t.result.evaluatedLevel}
                </p>
              </div>

              {/* CEFR Level Highlight */}
              <div className="inline-flex items-center gap-3 px-8 py-4 rounded-2xl bg-gradient-to-r from-teal-600 to-emerald-600 text-white shadow-lg">
                <Sparkles className="w-6 h-6 text-yellow-300 animate-spin" />
                <span className="text-4xl font-extrabold tracking-tight">
                  {examResult.evaluatedLevel}
                </span>
                <span className="text-xs font-bold uppercase opacity-90 border-l pl-3 rtl:border-l-0 rtl:border-r rtl:pr-3 rtl:pl-0">
                  CEFR Benchmark
                </span>
              </div>

              {/* Score Breakdown */}
              <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700 flex items-center justify-around text-center">
                <div>
                  <span className="block text-2xl font-extrabold text-slate-900 dark:text-white">
                    {examResult.score} / {examResult.answeredCount ?? answers.length ?? examResult.totalQuestions}
                  </span>
                  <span className="text-xs text-slate-500 dark:text-slate-400">
                    {lang === 'he'
                      ? `תשובות נכונות מתוך ${examResult.answeredCount ?? answers.length ?? examResult.totalQuestions} שנענו`
                      : lang === 'ar'
                      ? `إجابات صحيحة من أصل ${examResult.answeredCount ?? answers.length ?? examResult.totalQuestions} سؤالاً تمت الإجابة عليه`
                      : `correct out of ${examResult.answeredCount ?? answers.length ?? examResult.totalQuestions} answered`}
                  </span>
                </div>
                <div className="h-8 w-px bg-slate-200 dark:bg-slate-700" />
                <div>
                  <span className="block text-2xl font-extrabold text-emerald-600 dark:text-emerald-400">
                    {(() => {
                      const answered = examResult.answeredCount ?? answers.length ?? examResult.totalQuestions;
                      return answered > 0 ? Math.round((examResult.score / answered) * 100) : 0;
                    })()}
                    %
                  </span>
                  <span className="text-xs text-slate-500 dark:text-slate-400">
                    {lang === 'he' ? 'דיוק (מהשאלות שנענו)' : lang === 'ar' ? 'نسبة الدقة (من الأسئلة المجابة)' : 'Accuracy (Answered)'}
                  </span>
                </div>
              </div>

              {/* CEFR Ladder Map */}
              <div className="space-y-2 pt-2">
                <span className="text-xs font-bold text-slate-500 dark:text-slate-400">
                  CEFR Progression Roadmap
                </span>
                <div className="grid grid-cols-6 gap-1.5 text-center text-xs font-bold">
                  {['A1', 'A2', 'B1', 'B2', 'C1', 'C2'].map((lvl) => {
                    const isTarget = examResult.evaluatedLevel === lvl;
                    return (
                      <div
                        key={lvl}
                        className={`py-2 rounded-xl transition-all ${
                          isTarget
                            ? 'bg-teal-600 text-white shadow-md scale-105 ring-2 ring-teal-400'
                            : 'bg-slate-100 dark:bg-slate-800 text-slate-400 dark:text-slate-500'
                        }`}
                      >
                        {lvl}
                      </div>
                    );
                  })}
                </div>
              </div>
            </div>

            {/* Print Official Certificate Card */}
            <div className="bg-white dark:bg-slate-900 border-2 border-teal-500/30 rounded-3xl p-6 lg:p-8 shadow-md space-y-4 text-center relative overflow-hidden">
              <div className="absolute top-0 right-0 left-0 h-1.5 bg-gradient-to-r from-teal-500 via-emerald-400 to-teal-600" />

              <div className="w-14 h-14 rounded-2xl bg-teal-50 dark:bg-teal-950/60 text-teal-600 dark:text-teal-400 flex items-center justify-center mx-auto shadow-xs">
                <Printer className="w-7 h-7" />
              </div>

              <div className="space-y-1">
                <h3 className="text-xl font-extrabold text-slate-900 dark:text-white">
                  {t.result.printTitle}
                </h3>
                <p className="text-xs text-slate-500 dark:text-slate-400 max-w-md mx-auto">
                  {t.result.printDesc}
                </p>
              </div>

              <div className="flex flex-col sm:flex-row items-center justify-center gap-3 pt-2">
                <button
                  type="button"
                  onClick={() =>
                    printPlacementCertificate(
                      {
                        candidateName: `${firstName.trim()} ${lastName.trim()}`,
                        email: email.trim(),
                        phone: phone.trim(),
                        evaluatedLevel: examResult.evaluatedLevel,
                        score: examResult.score,
                        totalQuestions: examResult.totalQuestions || totalQuestionCount,
                        timeSpentSeconds:
                          examResult.timeSpentSeconds || durationMinutes * 60 - timeLeft,
                        submissionId: examResult.submissionId,
                        issuedAt: examResult.createdAt || new Date(),
                      },
                      lang
                    )
                  }
                  className="w-full sm:w-auto px-8 py-3.5 rounded-2xl bg-gradient-to-r from-teal-600 to-emerald-600 hover:from-teal-700 hover:to-emerald-700 active:scale-98 text-white font-extrabold text-sm shadow-md hover:shadow-xl transition-all flex items-center justify-center gap-2.5 cursor-pointer"
                >
                  <Printer className="w-5 h-5" />
                  <span>{t.result.printBtn}</span>
                </button>

                <button
                  type="button"
                  onClick={() =>
                    downloadCertificateHtml(
                      {
                        candidateName: `${firstName.trim()} ${lastName.trim()}`,
                        email: email.trim(),
                        phone: phone.trim(),
                        evaluatedLevel: examResult.evaluatedLevel,
                        score: examResult.score,
                        totalQuestions: examResult.totalQuestions || totalQuestionCount,
                        timeSpentSeconds:
                          examResult.timeSpentSeconds || durationMinutes * 60 - timeLeft,
                        submissionId: examResult.submissionId,
                        issuedAt: examResult.createdAt || new Date(),
                      },
                      lang
                    )
                  }
                  className="w-full sm:w-auto px-6 py-3.5 rounded-2xl bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 font-bold text-xs transition-all flex items-center justify-center gap-2 cursor-pointer border border-slate-200 dark:border-slate-700"
                >
                  <Download className="w-4 h-4" />
                  <span>{t.result.downloadBtn}</span>
                </button>
              </div>
            </div>
          </div>
        )}
      </main>

      {/* Max-Mistakes Exam Stopped Popup Modal */}
      {stoppedEarlyModal && examResult && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/65 backdrop-blur-sm">
          <div className="bg-white dark:bg-slate-900 rounded-3xl max-w-md w-full p-6 sm:p-8 shadow-2xl border border-amber-300 dark:border-amber-700 space-y-5 text-center animate-in zoom-in-95 duration-200">
            <div className="w-16 h-16 rounded-2xl bg-amber-100 dark:bg-amber-950/70 text-amber-600 dark:text-amber-400 flex items-center justify-center mx-auto">
              <ShieldAlert className="w-8 h-8" />
            </div>

            <div className="space-y-2">
              <h3 className="text-xl font-black text-slate-900 dark:text-white">
                {lang === 'he'
                  ? `המבחן הסתיים (${maxMistakes} טעויות)`
                  : lang === 'ar'
                  ? `توقف الاختبار (تم الوصول إلى ${maxMistakes} أخطاء)`
                  : `Exam Stopped (${maxMistakes} Mistakes Limit Reached)`}
              </h3>
              <p className="text-xs sm:text-sm text-slate-600 dark:text-slate-300 leading-relaxed">
                {lang === 'he'
                  ? `המבחן נעצר אוטומטית לאחר ${maxMistakes} תשובות שגויות כדי לקבוע את רמתך המדויקת.`
                  : lang === 'ar'
                  ? `توقف الاختبار تلقائياً بعد ${maxMistakes} إجابات خاطئة لتحديد مستواك الدقيق في ${targetLangDisplay.name}.`
                  : `The placement test automatically stopped after ${maxMistakes} wrong answers to pinpoint your accurate ${targetLangDisplay.name} level.`}
              </p>
            </div>

            <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700 space-y-2">
              <p className="text-xs font-bold text-slate-500 dark:text-slate-400 uppercase tracking-wider">
                {lang === 'he'
                  ? 'הרמה שהושגה'
                  : lang === 'ar'
                  ? 'المستوى الذي تم الوصول إليه'
                  : 'CEFR Level Reached'}
              </p>
              <div className="inline-flex items-center gap-2 px-5 py-2 rounded-xl bg-gradient-to-r from-teal-600 to-emerald-600 text-white text-2xl font-black shadow-md">
                <Award className="w-5 h-5 text-yellow-300" />
                <span>{examResult.evaluatedLevel}</span>
              </div>
              <p className="text-xs text-slate-600 dark:text-slate-300 font-semibold pt-1">
                {lang === 'he'
                  ? `ציון: ${examResult.score} / ${examResult.totalQuestions} • נענו ${examResult.answeredCount ?? answers.length} שאלות`
                  : lang === 'ar'
                  ? `النتيجة: ${examResult.score} / ${examResult.totalQuestions} • تمت الإجابة على ${examResult.answeredCount ?? answers.length} سؤالاً`
                  : `Score: ${examResult.score} / ${examResult.totalQuestions} • ${examResult.answeredCount ?? answers.length} questions answered`}
              </p>
            </div>

            <button
              type="button"
              onClick={() => setStoppedEarlyModal(false)}
              className="w-full py-3 rounded-2xl bg-teal-600 hover:bg-teal-700 text-white font-extrabold text-sm shadow-md transition cursor-pointer"
            >
              {lang === 'he'
                ? 'צפה בתוצאות המלאות ובתעודה'
                : lang === 'ar'
                ? 'عرض النتيجة الكاملة والشهادة'
                : 'View Full Results & Certificate'}
            </button>
          </div>
        </div>
      )}

      {/* Custom Submission Error Modal with Retry */}
      {submitError && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-slate-950/65 backdrop-blur-sm">
          <div className="bg-white dark:bg-slate-900 rounded-3xl max-w-md w-full p-6 shadow-2xl border border-rose-300 dark:border-rose-800 space-y-5 text-center animate-in zoom-in-95 duration-200">
            <div className="w-14 h-14 rounded-2xl bg-rose-100 dark:bg-rose-950/70 text-rose-600 dark:text-rose-400 flex items-center justify-center mx-auto">
              <AlertCircle className="w-7 h-7" />
            </div>

            <div className="space-y-1.5">
              <h3 className="text-lg font-black text-slate-900 dark:text-white">
                {lang === 'he'
                  ? 'שגיאה בשליחת המבחן'
                  : lang === 'ar'
                  ? 'تعذر إرسال الاختبار'
                  : 'Test Submission Error'}
              </h3>
              <p className="text-xs sm:text-sm text-slate-600 dark:text-slate-300">
                {submitError}
              </p>
            </div>

            <div className="flex items-center gap-3">
              <button
                type="button"
                onClick={() => setSubmitError(null)}
                disabled={submitting}
                className="flex-1 py-2.5 px-4 rounded-xl bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-bold transition cursor-pointer"
              >
                {lang === 'he' ? 'סגור' : lang === 'ar' ? 'إغلاق' : 'Close'}
              </button>
              <button
                type="button"
                disabled={submitting}
                onClick={() => submitFinalTest(lastSubmittedAnswers, wrongCount >= maxMistakes)}
                className="flex-1 py-2.5 px-4 rounded-xl bg-teal-600 hover:bg-teal-700 text-white text-xs font-extrabold transition shadow-md flex items-center justify-center gap-1.5 cursor-pointer disabled:opacity-60"
              >
                <RotateCcw className="w-3.5 h-3.5" />
                <span>
                  {lang === 'he' ? 'נסה שוב' : lang === 'ar' ? 'إعادة المحاولة' : 'Retry Submit'}
                </span>
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default PlacementTestPage;
