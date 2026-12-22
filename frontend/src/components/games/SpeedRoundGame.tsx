import React, { useState, useEffect } from 'react';
import confetti from 'canvas-confetti';
import { haptics } from '../../utils/haptics';
import { triggerConfetti } from '../../utils/confetti';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import {
  Trophy,
  Sparkles,
  Timer,
  Zap,
  CheckCircle2,
  XCircle,
  Play,
  RotateCcw,
} from 'lucide-react';
import { GamePointsBadge } from './GamePointsBadge';

interface SpeedRoundItem {
  prompt: string;
  promptAr?: string;
  promptHe?: string;
  options: string[];
  optionsAr?: string[];
  optionsHe?: string[];
  answer: string;
  answerAr?: string;
  answerHe?: string;
  verb?: string;
  pronoun?: string;
}

interface SpeedRoundGameProps {
  gameId: string;
  title: string;
  titleHe: string;
  titleAr?: string;
  contentLanguage?: string;
  targetLanguage?: string;
  rounds?: SpeedRoundItem[];
  questions?: Array<{
    question: string;
    questionAr?: string;
    questionHe?: string;
    options: string[];
    optionsAr?: string[];
    optionsHe?: string[];
    correctIndex?: number;
    answer?: string;
    answerAr?: string;
    answerHe?: string;
  }>;
  pointsReward: number;
  onFinish?: () => void;
  durationSeconds?: number;
}

export const SpeedRoundGame: React.FC<SpeedRoundGameProps> = ({
  gameId,
  title,
  titleHe,
  titleAr,
  contentLanguage,
  targetLanguage,
  rounds = [],
  questions = [],
  pointsReward,
  onFinish,
  durationSeconds = 45,
}) => {
  const { t, language } = useTranslation();
  const effectiveLang = contentLanguage || language;
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const isContentAr = effectiveLang === 'ar';
  const isContentHe = effectiveLang === 'he';
  const isTargetEn = (targetLanguage || '').toLowerCase() === 'en';
  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  const [isPlaying, setIsPlaying] = useState(false);
  const [timeLeft, setTimeLeft] = useState(durationSeconds);
  const [currentIndex, setCurrentIndex] = useState(0);
  const [score, setScore] = useState(0);
  const [streak, setStreak] = useState(0);
  const [maxStreak, setMaxStreak] = useState(0);
  const [isCompleted, setIsCompleted] = useState(false);
  const [awardedPoints, setAwardedPoints] = useState(0);
  const [lastFeedback, setLastFeedback] = useState<'correct' | 'wrong' | null>(null);

  // Support both `rounds` ({ prompt, options, answer }) and `questions` ({ question, options, correctIndex })
  const normalizedFromQuestions: SpeedRoundItem[] = Array.isArray(questions)
    ? questions
        .filter((q) => q && (q.question || q.questionAr || q.questionHe) && Array.isArray(q.options) && q.options.length > 0)
        .map((q) => {
          const idx = typeof q.correctIndex === 'number' ? q.correctIndex : 0;
          return {
            prompt: q.question,
            promptAr: q.questionAr,
            promptHe: q.questionHe,
            options: q.options,
            optionsAr: q.optionsAr,
            optionsHe: q.optionsHe,
            answer: q.answer || q.options[idx] || q.options[0] || '',
            answerAr: q.answerAr || (q.optionsAr ? q.optionsAr[idx] : undefined),
            answerHe: q.answerHe || (q.optionsHe ? q.optionsHe[idx] : undefined),
          };
        })
    : [];

  const safeRounds =
    Array.isArray(rounds) && rounds.length > 0
      ? rounds.filter((r) => r && (r.prompt || r.promptAr || r.promptHe) && Array.isArray(r.options) && r.options.length > 0)
      : normalizedFromQuestions;

  const hasValidQuestions = safeRounds.length > 0;
  const currentRound = safeRounds[currentIndex % Math.max(1, safeRounds.length)] || {
    prompt: '',
    options: [],
    answer: '',
  };
  const roundPrompt = isContentAr
    ? currentRound.promptAr || currentRound.prompt
    : isContentHe
    ? currentRound.promptHe || currentRound.prompt
    : currentRound.prompt;
  const roundOptions =
    isContentAr && Array.isArray(currentRound.optionsAr) && currentRound.optionsAr.length > 0
      ? currentRound.optionsAr
      : isContentHe && Array.isArray(currentRound.optionsHe) && currentRound.optionsHe.length > 0
      ? currentRound.optionsHe
      : currentRound.options || [];
  const roundAnswer =
    isContentAr && currentRound.answerAr
      ? currentRound.answerAr
      : isContentHe && currentRound.answerHe
      ? currentRound.answerHe
      : currentRound.answer || '';

  // Timer countdown — never start before a valid question is loaded
  useEffect(() => {
    let timer: any = null;
    if (isPlaying && hasValidQuestions && Boolean(roundPrompt) && timeLeft > 0 && !isCompleted) {
      timer = setInterval(() => {
        setTimeLeft((prev) => {
          if (prev <= 1) {
            clearInterval(timer);
            finishGame();
            return 0;
          }
          return prev - 1;
        });
      }, 1000);
    }
    return () => clearInterval(timer);
  }, [isPlaying, hasValidQuestions, roundPrompt, timeLeft, isCompleted]);

  const handleStart = () => {
    if (!hasValidQuestions) return;
    haptics.tap();
    setIsPlaying(true);
    setTimeLeft(durationSeconds);
    setCurrentIndex(0);
    setScore(0);
    setStreak(0);
    setMaxStreak(0);
    setIsCompleted(false);
    setAwardedPoints(0);
    setLastFeedback(null);
  };

  const handleAnswer = (chosen: string) => {
    if (!isPlaying || isCompleted) return;

    const isCorrect = chosen.trim().toLowerCase() === roundAnswer.trim().toLowerCase();

    if (isCorrect) {
      haptics.success();
      const nextStreak = streak + 1;
      const multiplier = nextStreak >= 5 ? 3 : nextStreak >= 3 ? 2 : 1;
      setScore((prev) => prev + 10 * multiplier);
      setStreak(nextStreak);
      setMaxStreak((prev) => Math.max(prev, nextStreak));
      setLastFeedback('correct');
    } else {
      haptics.error();
      setStreak(0);
      setLastFeedback('wrong');
    }

    // Advance to next round or loop back through questions if time remains
    if (currentIndex + 1 >= safeRounds.length && timeLeft > 0) {
      // Loop with bonus
      setCurrentIndex((prev) => prev + 1);
    } else {
      setCurrentIndex((prev) => prev + 1);
    }
  };

  const finishGame = async () => {
    setIsPlaying(false);
    setIsCompleted(true);

    const calculatedAccuracy = safeRounds.length > 0 ? Math.min(100, Math.round((score / (safeRounds.length * 10)) * 100)) : 100;

    try {
      const res = await api.post(`/games/${gameId}/play`, {
        score: calculatedAccuracy,
        completed: true,
      });
      const earned = typeof res.data?.pointsEarned === 'number' ? res.data.pointsEarned : 0;
      setAwardedPoints(earned);
      if (earned > 0 || calculatedAccuracy >= 80) {
        if (calculatedAccuracy === 100) {
          triggerConfetti.fireworks();
        } else {
          triggerConfetti.celebrate();
        }
      }
    } catch (err) {
      console.error('Failed to submit speed round session:', err);
      setAwardedPoints(0);
    }
  };

  // Ready Screen before start
  if (!isPlaying && !isCompleted) {
    return (
      <div className="max-w-md mx-auto bg-white dark:bg-slate-900 rounded-3xl p-8 border border-slate-200/80 dark:border-slate-800 shadow-sm text-center space-y-6">
        <div className="w-20 h-20 rounded-3xl bg-amber-500/10 text-amber-500 flex items-center justify-center mx-auto ring-8 ring-amber-500/5">
          <Zap className="w-10 h-10 animate-pulse" />
        </div>

        <div>
          <h3 className="text-2xl font-black text-slate-900 dark:text-white">
            {loc('سباق السرعة الفائق!', 'ספרינט מהיר נגד השעון!', 'Rapid Speed Sprint!')}
          </h3>
          <p className="text-sm text-slate-500 dark:text-slate-400 mt-2">
            {isTargetEn
              ? loc(
                  `لديك ${durationSeconds} ثانية للإجابة على أكبر عدد ممكن من الأسئلة الإنجليزية السريعة. حقق إجابات متتالية لمضاعفة النقاط 2x و 3x!`,
                  `יש לך ${durationSeconds} שניות לענות על כמה שיותר שאלות באנגלית במהירות. צבור רצף תשובות נכונות להכפלת הניקוד פי 2 ופי 3!`,
                  `You have ${durationSeconds} seconds to answer as many rapid-fire English questions as possible. Build combos for 2x & 3x score multipliers!`
                )
              : loc(
                  `لديك ${durationSeconds} ثانية للإجابة على أكبر عدد ممكن من الأسئلة العبرية السريعة. حقق إجابات متتالية لمضاعفة النقاط 2x و 3x!`,
                  `יש לך ${durationSeconds} שניות לענות על כמה שיותר שאלות במהירות. צבור רצף תשובות נכונות להכפלת הניקוד פי 2 ופי 3!`,
                  `You have ${durationSeconds} seconds to answer as many rapid-fire Hebrew questions as possible. Build combos for 2x & 3x score multipliers!`
                )}
          </p>
        </div>

        {!hasValidQuestions && (
          <div className="p-3 rounded-xl bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-800 text-xs font-bold text-amber-800 dark:text-amber-300">
            {loc('لا توجد أسئلة متاحة لهذه اللعبة حالياً.', 'אין שאלות זמינות למשחק זה כרגע.', 'No questions are available for this game yet.')}
          </div>
        )}

        <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/60 dark:border-slate-800 flex items-center justify-around text-xs font-bold text-slate-600 dark:text-slate-300">
          <div className="flex items-center gap-1.5">
            <Timer className="w-4 h-4 text-brand-teal-600" />
            <span>{durationSeconds} {loc('ثانية', 'שניות', 'Seconds')}</span>
          </div>
          <div className="flex items-center gap-1.5">
            <Zap className="w-4 h-4 text-amber-500" />
            <span>{loc('مضاعف السلسلة', 'מכפילי רצף', 'Combo Multipliers')}</span>
          </div>
          <div className="flex items-center gap-1.5">
            <Sparkles className="w-4 h-4 text-emerald-500" />
            <span>+{pointsReward} XP</span>
          </div>
        </div>

        <button
          type="button"
          onClick={handleStart}
          disabled={!hasValidQuestions}
          className="w-full py-4 rounded-2xl bg-gradient-to-r from-amber-500 to-orange-500 hover:from-amber-600 hover:to-orange-600 text-slate-950 font-black text-base shadow-lg shadow-amber-500/25 flex items-center justify-center gap-2 transition-all hover:scale-[1.02] active:scale-[0.98] cursor-pointer disabled:opacity-50 disabled:cursor-not-allowed"
        >
          <Play className="w-5 h-5 fill-slate-950" />
          <span>{loc('ابدأ التحدي', 'התחל ספרינט', 'Start Sprint')}</span>
        </button>
      </div>
    );
  }

  // Result Screen after timer expires
  if (isCompleted) {
    return (
      <div className="bg-white dark:bg-slate-900 rounded-3xl p-8 border border-slate-200/80 dark:border-slate-800 shadow-md text-center max-w-lg mx-auto transition-colors space-y-6">
        <div className="w-16 h-16 rounded-full bg-amber-100 dark:bg-amber-950/60 text-amber-600 dark:text-amber-400 flex items-center justify-center mx-auto">
          <Trophy className="w-8 h-8" />
        </div>

        <div>
          <h3 className="text-2xl font-black text-slate-900 dark:text-white">
            {loc('انتهى الوقت! أداء رائع!', 'נגמר הזמן! ספרינט מעולה!', "Time's Up! Great Sprint!")}
          </h3>
          <p className="text-sm text-slate-500 dark:text-slate-400 mt-1">
            {loc(
              `أجبت على ${currentIndex} سؤال بأطول سلسلة متتالية قدرها ${maxStreak}.`,
              `השלמת ${currentIndex} שאלות עם רצף שיא של ${maxStreak} תשובות ברצף.`,
              `You completed ${currentIndex} questions with a max streak of ${maxStreak} in a row.`
            )}
          </p>
        </div>

        <div className="grid grid-cols-2 gap-4">
          <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/60 dark:border-slate-800">
            <span className="text-[11px] font-bold text-slate-400 uppercase tracking-wider block">
              {loc('إجمالي النقاط', 'סה״כ נקודות', 'Total Points')}
            </span>
            <span className="text-3xl font-black text-slate-900 dark:text-white mt-1 block">{score}</span>
          </div>
          <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/60 dark:border-slate-800">
            <span className="text-[11px] font-bold text-slate-400 uppercase tracking-wider block">
              {loc('أطول سلسلة', 'רצף שיא', 'Max Streak')}
            </span>
            <span className="text-3xl font-black text-amber-500 mt-1 block">🔥 {maxStreak}</span>
          </div>
        </div>

        <GamePointsBadge
          awardedPoints={awardedPoints}
          score={safeRounds.length > 0 ? Math.min(100, Math.round((score / (safeRounds.length * 10)) * 100)) : 100}
          language={language}
          isPerfect={score >= (safeRounds.length * 10)}
        />

        <div className="flex gap-3 justify-center pt-2">
          <button
            type="button"
            onClick={handleStart}
            className="px-5 py-2.5 bg-amber-500 hover:bg-amber-600 text-slate-950 font-bold rounded-xl transition-colors shadow-xs"
          >
            {loc('العب مجدداً', 'ספרינט חדש', 'Sprint Again')}
          </button>
          {onFinish && (
            <button
              type="button"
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

  // Active Sprint Game View
  const progressPercent = (timeLeft / durationSeconds) * 100;
  const multiplier = streak >= 5 ? 3 : streak >= 3 ? 2 : 1;

  return (
    <div className="max-w-lg mx-auto bg-white dark:bg-slate-900 rounded-3xl border border-slate-200/80 dark:border-slate-800 shadow-sm p-6 sm:p-8 space-y-6">
      {/* Top Header: Timer Bar & Score */}
      <div className="space-y-2">
        <div className="flex items-center justify-between text-xs font-bold">
          <div className="flex items-center gap-1.5 text-amber-600 dark:text-amber-400">
            <Timer className="w-4 h-4 animate-spin" style={{ animationDuration: '3s' }} />
            <span className="font-mono text-sm">
              {loc(`متبقي ${timeLeft} ث`, `נותרו ${timeLeft} שנ׳`, `${timeLeft}s remaining`)}
            </span>
          </div>
          <div className="flex items-center gap-2">
            {streak > 1 && (
              <span className="px-2 py-0.5 rounded-full bg-orange-500 text-white text-[10px] font-black animate-bounce">
                {multiplier}x {loc('سلسلة', 'רצף', 'Combo')} (🔥{streak})
              </span>
            )}
            <span className="text-slate-900 dark:text-white font-extrabold text-sm">
              {loc('النقاط:', 'ניקוד:', 'Score:')} {score}
            </span>
          </div>
        </div>

        {/* Animated Countdown Progress Bar */}
        <div className="w-full h-2 rounded-full bg-slate-100 dark:bg-slate-800 overflow-hidden">
          <div
            className={`h-full transition-all duration-1000 ${
              timeLeft <= 10 ? 'bg-rose-500 animate-pulse' : timeLeft <= 20 ? 'bg-amber-500' : 'bg-brand-teal-500'
            }`}
            style={{ width: `${progressPercent}%` }}
          />
        </div>
      </div>

      {/* Question Prompt */}
      <div className="p-6 rounded-2xl bg-slate-50 dark:bg-slate-850 border border-slate-200/80 dark:border-slate-800 text-center min-h-[110px] flex flex-col justify-center">
        <span className="text-[11px] font-bold text-slate-400 dark:text-slate-500 uppercase tracking-wider mb-1 block">
          {loc(`السؤال #${currentIndex + 1}`, `שאלה #${currentIndex + 1}`, `Question #${currentIndex + 1}`)}
        </span>
        <h4
          className={`text-lg sm:text-xl font-bold text-slate-900 dark:text-white leading-relaxed ${isTargetEn ? 'font-sans' : 'font-hebrew'}`}
          dir={isTargetEn ? 'ltr' : 'rtl'}
        >
          {roundPrompt}
        </h4>
      </div>

      {/* Answer Options Grid */}
      <div className="grid grid-cols-2 gap-3">
        {roundOptions.map((option, idx) => (
          <button
            key={idx}
            type="button"
            onClick={() => handleAnswer(option)}
            className={`p-4 rounded-2xl bg-white dark:bg-slate-800 hover:bg-amber-50 dark:hover:bg-amber-950/40 border border-slate-200 dark:border-slate-700 hover:border-amber-400 text-slate-900 dark:text-white font-bold text-base transition-all hover:scale-105 active:scale-95 text-center shadow-xs cursor-pointer ${isTargetEn ? 'font-sans' : 'font-hebrew'}`}
            dir={isTargetEn ? 'ltr' : 'rtl'}
          >
            {option}
          </button>
        ))}
      </div>
    </div>
  );
};
