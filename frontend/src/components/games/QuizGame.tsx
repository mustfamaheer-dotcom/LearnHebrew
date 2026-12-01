import React, { useState } from 'react';
import confetti from 'canvas-confetti';
import { haptics } from '../../utils/haptics';
import { triggerConfetti } from '../../utils/confetti';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { Check, X, Trophy, Sparkles, AlertCircle } from 'lucide-react';
import { GamePointsBadge } from './GamePointsBadge';

interface Question {
  question?: string;
  questionAr?: string;
  questionHe?: string;
  q?: string;
  a?: string;
  options?: string[];
  optionsAr?: string[];
  optionsHe?: string[];
  correctIndex?: number;
  explanation?: string;
  explanationAr?: string;
  explanationHe?: string;
}

interface QuizGameProps {
  gameId: string;
  title: string;
  titleHe: string;
  titleAr?: string;
  contentLanguage?: string;
  questions: Question[];
  pointsReward: number;
  onFinish?: () => void;
}

const hasHebrew = (str: string) => /[\u0590-\u05FF]/.test(str);
const stripParenNotes = (str: string) => str.replace(/\s*\([^)]*\)/g, '').replace(/[?!.,״"]/g, '').trim();

export const QuizGame: React.FC<QuizGameProps> = ({
  gameId,
  title,
  titleHe,
  titleAr,
  contentLanguage,
  questions,
  pointsReward,
  onFinish,
}) => {
  const { t, language } = useTranslation();
  const effectiveLang = contentLanguage || language;
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const isContentAr = effectiveLang === 'ar';
  const isContentHe = effectiveLang === 'he';
  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  const [currentIndex, setCurrentIndex] = useState(0);
  const [selectedOption, setSelectedOption] = useState<number | null>(null);
  const [isAnswered, setIsAnswered] = useState(false);
  const [correctAnswers, setCorrectAnswers] = useState(0);
  const [isCompleted, setIsCompleted] = useState(false);
  const [awardedPoints, setAwardedPoints] = useState(0);

  const safeQuestions = Array.isArray(questions) ? questions : [];
  const currentQ = safeQuestions[currentIndex] || {};

  const baseOptions =
    Array.isArray(currentQ.options) && currentQ.options.length > 0
      ? currentQ.options
      : currentQ.a
      ? [currentQ.a, 'Option B', 'Option C', 'Option D']
      : [];

  const qOptions =
    isContentAr && Array.isArray(currentQ.optionsAr) && currentQ.optionsAr.length > 0
      ? currentQ.optionsAr
      : isContentHe && Array.isArray(currentQ.optionsHe) && currentQ.optionsHe.length > 0
      ? currentQ.optionsHe
      : baseOptions;

  const correctIdx = typeof currentQ.correctIndex === 'number' ? currentQ.correctIndex : 0;

  let qText = isContentAr
    ? currentQ.questionAr || currentQ.question || currentQ.q || ''
    : isContentHe
    ? currentQ.questionHe || currentQ.question || currentQ.q || ''
    : currentQ.question || currentQ.q || '';

  // Anti-leak safeguard for Hebrew UI: ensure Hebrew question prompt never literally reveals the correct Hebrew answer
  if (isContentHe && qText) {
    const correctOpt = stripParenNotes(qOptions[correctIdx] || '');
    if (correctOpt.length >= 2 && hasHebrew(correctOpt)) {
      const normalizedPrompt = qText.replace(/[״"]/g, '"');
      if (normalizedPrompt.includes(`"${correctOpt}"`) || normalizedPrompt.includes(correctOpt)) {
        // Mask the leaked phrase or mask inside quotes so student cannot copy it from the question
        qText = qText.replace(new RegExp(`["״]?${correctOpt.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}["״]?`, 'g'), '"___"');
      }
    }
  }

  const qExplanation = isContentAr
    ? currentQ.explanationAr || currentQ.explanation || ''
    : isContentHe
    ? currentQ.explanationHe || currentQ.explanation || ''
    : currentQ.explanation || '';

  const handleSelectOption = (index: number) => {
    if (isAnswered) return;
    setSelectedOption(index);
    setIsAnswered(true);

    const isCorrect = index === correctIdx;
    if (isCorrect) {
      haptics.success();
      setCorrectAnswers((prev) => prev + 1);
    } else {
      haptics.error();
    }
  };

  const handleNextQuestion = () => {
    haptics.tap();
    setSelectedOption(null);
    setIsAnswered(false);

    if (currentIndex + 1 < safeQuestions.length) {
      setCurrentIndex((prev) => prev + 1);
    } else {
      finishQuiz();
    }
  };

  const finishQuiz = async () => {
    setIsCompleted(true);
    const total = Math.max(1, safeQuestions.length);
    const score = Math.round((correctAnswers / total) * 100);

    try {
      const res = await api.post(`/games/${gameId}/play`, {
        score,
        completed: true,
      });
      const earned = typeof res.data?.pointsEarned === 'number' ? res.data.pointsEarned : 0;
      setAwardedPoints(earned);
      if (earned > 0 || score >= 80) {
        if (score === 100) {
          triggerConfetti.fireworks();
        } else {
          triggerConfetti.celebrate();
        }
      }
    } catch (err) {
      console.error('Failed to submit quiz session:', err);
      setAwardedPoints(0);
    }
  };

  const restartQuiz = () => {
    setCurrentIndex(0);
    setSelectedOption(null);
    setIsAnswered(false);
    setCorrectAnswers(0);
    setIsCompleted(false);
    setAwardedPoints(0);
  };

  if (isCompleted) {
    const finalScore = Math.round((correctAnswers / questions.length) * 100);
    const isPerfect = finalScore === 100;

    return (
      <div className="bg-white dark:bg-slate-900 rounded-2xl p-8 border border-slate-200/80 dark:border-slate-800 shadow-md text-center max-w-lg mx-auto transition-colors">
        <div className="w-16 h-16 rounded-full bg-amber-100 dark:bg-amber-950/60 text-amber-600 dark:text-amber-400 flex items-center justify-center mx-auto mb-4">
          <Trophy className="w-8 h-8" />
        </div>
        <h3 className="text-2xl font-bold text-slate-900 dark:text-white mb-1">{t('games.congrats')}</h3>
        <p className="text-sm text-slate-500 dark:text-slate-400 mb-4">
          {loc(
            `أجبت بشكل صحيح على ${correctAnswers} من أصل ${safeQuestions.length} أسئلة.`,
            `ענית נכון על ${correctAnswers} מתוך ${safeQuestions.length} שאלות.`,
            `You got ${correctAnswers} out of ${safeQuestions.length} questions right.`
          )}
        </p>

        <div className="text-4xl font-extrabold text-brand-teal-700 dark:text-brand-teal-400 mb-4">{finalScore}%</div>

        <GamePointsBadge
          awardedPoints={awardedPoints}
          score={finalScore}
          language={language}
          isPerfect={isPerfect}
        />

        <div className="flex gap-3 justify-center">
          <button
            onClick={restartQuiz}
            className="px-5 py-2.5 bg-brand-teal-800 hover:bg-brand-teal-900 dark:bg-brand-teal-700 dark:hover:bg-brand-teal-600 text-white font-medium rounded-xl transition-colors shadow-xs"
          >
            {t('games.playAgain')}
          </button>
          {onFinish && (
            <button
              onClick={onFinish}
              className="px-5 py-2.5 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 font-medium rounded-xl transition-colors"
            >
              {loc('العودة للألعاب', 'חזור למשחקים', 'Back to Games')}
            </button>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-lg mx-auto bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-sm p-6 sm:p-8 transition-colors">
      {/* Quiz Progress Header */}
      <div className="flex items-center justify-between mb-4">
        <span className="text-xs font-bold text-brand-teal-700 dark:text-brand-teal-400 uppercase tracking-wider">
          {t('games.question', { current: currentIndex + 1, total: safeQuestions.length })}
        </span>
        <span className="text-xs font-semibold px-2.5 py-0.5 bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300 rounded-full">
          {loc('النتيجة:', 'ניקוד:', 'Score:')} {correctAnswers}/{currentIndex + (isAnswered ? 1 : 0)}
        </span>
      </div>

      <div className="w-full h-1.5 bg-slate-100 dark:bg-slate-800 rounded-full overflow-hidden mb-6">
        <div
          className="h-full bg-brand-teal-600 dark:bg-brand-teal-500 transition-all duration-300"
          style={{ width: `${((currentIndex + 1) / Math.max(1, safeQuestions.length)) * 100}%` }}
        />
      </div>

      {/* Question */}
      <h3
        dir={isContentAr || isContentHe ? 'rtl' : 'ltr'}
        className="text-xl font-bold text-slate-900 dark:text-white mb-6 leading-relaxed"
      >
        {qText}
      </h3>

      {/* Options List */}
      <div className="space-y-3 mb-6">
        {qOptions.map((option, idx) => {
          let stateStyle = 'border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800/80 hover:border-brand-teal-400 dark:hover:border-brand-teal-500 hover:bg-brand-teal-50/30 dark:hover:bg-brand-teal-950/30 text-slate-900 dark:text-white';

          if (isAnswered) {
            if (idx === correctIdx) {
              stateStyle = 'border-emerald-500 bg-emerald-50 dark:bg-emerald-950/40 text-emerald-900 dark:text-emerald-100 font-semibold';
            } else if (idx === selectedOption) {
              stateStyle = 'border-rose-500 bg-rose-50 dark:bg-rose-950/40 text-rose-900 dark:text-rose-100 line-through';
            } else {
              stateStyle = 'border-slate-200 dark:border-slate-800 opacity-50 text-slate-400 dark:text-slate-600';
            }
          }

          const optDir = hasHebrew(option) || isAr ? 'rtl' : isHe ? 'rtl' : 'ltr';

          return (
            <button
              key={idx}
              dir={optDir}
              onClick={() => handleSelectOption(idx)}
              disabled={isAnswered}
              className={`w-full flex items-center justify-between p-4 rounded-xl border text-start transition-all text-sm font-medium ${stateStyle}`}
            >
              <span className="font-hebrew text-base">{option}</span>
              {isAnswered && idx === correctIdx && (
                <Check className="w-5 h-5 text-emerald-600 shrink-0" />
              )}
              {isAnswered && idx === selectedOption && idx !== correctIdx && (
                <X className="w-5 h-5 text-rose-600 shrink-0" />
              )}
            </button>
          );
        })}
      </div>

      {/* Explanation Banner */}
      {isAnswered && qExplanation && (
        <div
          dir={isContentAr || isContentHe ? 'rtl' : 'ltr'}
          className="p-3.5 mb-5 rounded-xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700 text-xs text-slate-600 dark:text-slate-300 leading-relaxed"
        >
          <span className="font-bold text-slate-800 dark:text-white block mb-0.5">
            {loc('التوضيح:', 'הסבר:', 'Explanation:')}
          </span>
          {qExplanation}
        </div>
      )}

      {/* Next Button */}
      {isAnswered && (
        <button
          onClick={handleNextQuestion}
          className="w-full py-3 bg-brand-teal-800 hover:bg-brand-teal-900 dark:bg-brand-teal-700 dark:hover:bg-brand-teal-600 text-white font-semibold rounded-xl transition-colors shadow-xs"
        >
          {currentIndex + 1 < safeQuestions.length
            ? loc('السؤال التالي', 'לשאלה הבאה', 'Next Question')
            : loc('إنهاء الاختبار', 'סיום החידון', 'Finish Quiz')}
        </button>
      )}
    </div>
  );
};

