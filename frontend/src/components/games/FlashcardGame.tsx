import React, { useState } from 'react';
import confetti from 'canvas-confetti';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { Sparkles, RotateCw, CheckCircle2, Trophy, Volume2 } from 'lucide-react';
import { GamePointsBadge } from './GamePointsBadge';

interface FlashcardItem {
  front: string;
  back: string;
  backAr?: string;
  backHe?: string;
  phonetic?: string;
  example?: string;
  exampleAr?: string;
  exampleHe?: string;
}

interface FlashcardGameProps {
  gameId: string;
  title: string;
  titleHe: string;
  titleAr?: string;
  contentLanguage?: string;
  targetLanguage?: string;
  cards: FlashcardItem[];
  pointsReward: number;
  onFinish?: () => void;
}

export const FlashcardGame: React.FC<FlashcardGameProps> = ({
  gameId,
  title,
  titleHe,
  titleAr,
  contentLanguage,
  targetLanguage,
  cards,
  pointsReward,
  onFinish,
}) => {
  const { t, language } = useTranslation();
  const effectiveLang = contentLanguage || language;
  const isAr = language === 'ar';
  const isHe = language === 'he';
  const isContentAr = effectiveLang === 'ar';
  const isContentHe = effectiveLang === 'he';
  const isTargetEn = (targetLanguage || '').toLowerCase() === 'en';
  const loc = (ar: string, he: string, en: string) => (isAr ? ar : isHe ? he : en);

  const [currentIndex, setCurrentIndex] = useState(0);
  const [isFlipped, setIsFlipped] = useState(false);
  const [knownCount, setKnownCount] = useState(0);
  const [isCompleted, setIsCompleted] = useState(false);
  const [awardedPoints, setAwardedPoints] = useState(0);

  const currentCard = cards[currentIndex] || { front: '', back: '' };
  const cardBack = isContentAr
    ? currentCard.backAr || currentCard.back
    : isContentHe
    ? currentCard.backHe || currentCard.back
    : currentCard.back;
  const cardExample = isContentAr
    ? currentCard.exampleAr || currentCard.example
    : isContentHe
    ? currentCard.exampleHe || currentCard.example
    : currentCard.example;

  const playCardAudio = (e: React.MouseEvent, text: string) => {
    e.stopPropagation();
    if ('speechSynthesis' in window) {
      window.speechSynthesis.cancel();
      const utterance = new SpeechSynthesisUtterance(text);
      utterance.lang = isTargetEn ? 'en-US' : 'he-IL';
      utterance.rate = 0.85;
      window.speechSynthesis.speak(utterance);
    }
  };

  const handleNext = (known: boolean) => {
    const nextKnown = known ? knownCount + 1 : knownCount;
    setKnownCount(nextKnown);
    setIsFlipped(false);

    if (currentIndex + 1 < cards.length) {
      setCurrentIndex(currentIndex + 1);
    } else {
      finishGame(nextKnown);
    }
  };

  const finishGame = async (finalKnown: number) => {
    setIsCompleted(true);
    const score = Math.round((finalKnown / cards.length) * 100);

    try {
      const res = await api.post(`/games/${gameId}/play`, {
        score,
        completed: true,
      });
      const earned = typeof res.data?.pointsEarned === 'number' ? res.data.pointsEarned : 0;
      setAwardedPoints(earned);
      if (earned > 0 || score >= 80) {
        confetti({
          particleCount: 110,
          spread: 75,
          origin: { y: 0.6 },
        });
      }
    } catch (err) {
      console.error('Failed to record game session:', err);
      setAwardedPoints(0);
    }
  };

  const restartGame = () => {
    setCurrentIndex(0);
    setIsFlipped(false);
    setKnownCount(0);
    setIsCompleted(false);
    setAwardedPoints(0);
  };

  if (isCompleted) {
    return (
      <div className="bg-white dark:bg-slate-900 rounded-3xl p-8 border border-slate-200 dark:border-slate-800 shadow-md text-center max-w-lg mx-auto transition-colors">
        <div className="w-16 h-16 rounded-full bg-amber-100 dark:bg-amber-950/60 text-amber-600 dark:text-amber-400 flex items-center justify-center mx-auto mb-4">
          <Trophy className="w-8 h-8" />
        </div>
        <h3 className="text-2xl font-bold text-slate-900 dark:text-white mb-2">{t('games.congrats')}</h3>
        <p className="text-slate-600 dark:text-slate-400 mb-4">
          {t('games.yourScore', { score: Math.round((knownCount / cards.length) * 100) })}
        </p>

        <GamePointsBadge
          awardedPoints={awardedPoints}
          score={Math.round((knownCount / cards.length) * 100)}
          language={language}
          isPerfect={knownCount === cards.length}
        />

        <div className="flex gap-3 justify-center">
          <button
            onClick={restartGame}
            className="px-5 py-2.5 bg-brand-teal-800 hover:bg-brand-teal-900 dark:bg-brand-teal-700 dark:hover:bg-brand-teal-600 text-white font-bold rounded-xl transition-colors shadow-xs"
          >
            {t('games.playAgain')}
          </button>
          {onFinish && (
            <button
              onClick={onFinish}
              className="px-5 py-2.5 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 font-bold rounded-xl transition-colors"
            >
              {loc('العودة للألعاب', 'חזור למשחקים', 'Back to Games')}
            </button>
          )}
        </div>
      </div>
    );
  }

  return (
    <div className="max-w-md mx-auto">
      {/* Header & Progress */}
      <div className="flex items-center justify-between mb-4">
        <div>
          <h3 className="font-bold text-slate-900 dark:text-white text-lg">
            {isAr ? titleAr || title : isHe ? titleHe : title}
          </h3>
          <p className="text-xs text-slate-500 dark:text-slate-400">
            {loc(`البطاقة ${currentIndex + 1} من ${cards.length}`, `כרטיסייה ${currentIndex + 1} מתוך ${cards.length}`, `Card ${currentIndex + 1} of ${cards.length}`)}
          </p>
        </div>
        <div className="text-xs font-bold px-2.5 py-1 bg-brand-olive-50 dark:bg-brand-olive-950/60 text-brand-olive-700 dark:text-brand-olive-300 rounded-full border border-brand-olive-200 dark:border-brand-olive-800">
          +{pointsReward} {loc('نقطة', 'נק׳', 'pts')}
        </div>
      </div>

      {/* Progress Bar */}
      <div className="w-full h-1.5 bg-slate-100 dark:bg-slate-800 rounded-full overflow-hidden mb-6">
        <div
          className="h-full bg-brand-teal-600 dark:bg-brand-teal-500 transition-all duration-300"
          style={{ width: `${((currentIndex + 1) / Math.max(1, cards.length)) * 100}%` }}
        />
      </div>

      {/* 3D Flashcard container */}
      <button
        type="button"
        onClick={() => setIsFlipped((prev) => !prev)}
        className="w-full h-80 cursor-pointer perspective-1000 mb-6 group block text-start focus:outline-none focus:ring-2 focus:ring-brand-teal-500/40 rounded-3xl"
        aria-label={loc('اقلب البطاقة', 'הפוך כרטיסייה', 'Click to flip card')}
      >
        <div
          className="relative w-full h-full transition-transform duration-500"
          style={{
            transformStyle: 'preserve-3d',
            transform: isFlipped ? 'rotateY(180deg)' : 'rotateY(0deg)',
          }}
        >
          {/* Front (Target language word with audio button) */}
          <div
            className="absolute inset-0 bg-white dark:bg-slate-900 border-2 border-slate-200 dark:border-slate-700 group-hover:border-brand-teal-400 dark:group-hover:border-brand-teal-400 rounded-3xl shadow-sm p-6 flex flex-col justify-between items-center transition-colors"
            style={{ backfaceVisibility: 'hidden', WebkitBackfaceVisibility: 'hidden' }}
          >
            <div className="w-full flex items-center justify-between">
              <span className="text-[11px] text-slate-400 dark:text-slate-500 uppercase tracking-widest font-bold">
                {isTargetEn ? loc('الإنجليزية', 'אנגלית', 'English') : loc('العبرية (עברית)', 'עברית', 'Hebrew (עברית)')}
              </span>
              <span
                role="button"
                tabIndex={0}
                onClick={(e) => playCardAudio(e, currentCard.front)}
                onKeyDown={(e) => {
                  if (e.key === 'Enter' || e.key === ' ') {
                    e.preventDefault();
                    playCardAudio(e as any, currentCard.front);
                  }
                }}
                className="p-2 rounded-xl bg-slate-100 dark:bg-slate-800 hover:bg-brand-teal-100 dark:hover:bg-brand-teal-950/70 text-brand-teal-800 dark:text-brand-teal-300 transition-colors"
                title={loc('استمع للنطق', 'האזן להגייה', 'Listen to pronunciation')}
              >
                <Volume2 className="w-4 h-4" />
              </span>
            </div>

            <div className="text-center my-auto">
              <span
                dir={isTargetEn ? 'ltr' : 'rtl'}
                className={`text-4xl sm:text-5xl font-black text-brand-teal-950 dark:text-brand-teal-100 block mb-3 drop-shadow-2xs ${isTargetEn ? 'font-sans' : 'font-hebrew'}`}
              >
                {currentCard.front}
              </span>
              {currentCard.phonetic && (
                <p className="text-xs font-semibold text-slate-500 dark:text-slate-400">
                  {currentCard.phonetic}
                </p>
              )}
            </div>

            <div className="flex items-center gap-1.5 text-xs text-slate-400 dark:text-slate-500 font-semibold">
              <RotateCw className="w-3.5 h-3.5" />
              <span>{t('games.flipCard') || loc('اضغط لقلب البطاقة', 'לחץ להיפוך הכרטיס', 'Click to flip')}</span>
            </div>
          </div>

          {/* Back (Meaning) */}
          <div
            className="absolute inset-0 bg-gradient-to-br from-brand-teal-900 to-brand-teal-950 text-white rounded-3xl shadow-md p-6 flex flex-col justify-between items-center"
            style={{
              backfaceVisibility: 'hidden',
              WebkitBackfaceVisibility: 'hidden',
              transform: 'rotateY(180deg)',
            }}
          >
            <span className="text-[11px] text-brand-teal-200 uppercase tracking-widest font-bold">
              {isContentAr ? 'المعنى بالعربية' : isContentHe ? 'משמעות והסבר' : 'Meaning & Example'}
            </span>

            <div className="text-center my-auto" dir={isContentAr || isContentHe ? 'rtl' : 'ltr'}>
              <h4 className="text-2xl sm:text-3xl font-extrabold mb-3 text-white">{cardBack}</h4>
              {cardExample && (
                <p className="text-sm text-brand-olive-300 font-medium italic">
                  {cardExample}
                </p>
              )}
            </div>

            <div className="flex items-center gap-1.5 text-xs text-brand-teal-300 font-medium">
              <RotateCw className="w-3.5 h-3.5" />
              <span>{loc('انقر للعودة للأمام', 'לחץ לחזרה לקדמת הכרטיס', 'Click to flip back')}</span>
            </div>
          </div>
        </div>
      </button>

      {/* Action Buttons */}
      <div className="grid grid-cols-2 gap-3">
        <button
          onClick={() => handleNext(false)}
          className="flex items-center justify-center gap-2 py-3 px-4 rounded-xl border border-slate-200 dark:border-slate-700 bg-white dark:bg-slate-800 hover:bg-slate-50 dark:hover:bg-slate-750 text-slate-700 dark:text-slate-200 font-bold text-xs transition-colors shadow-2xs"
        >
          {t('games.reviewAgain')}
        </button>
        <button
          onClick={() => handleNext(true)}
          className="flex items-center justify-center gap-2 py-3 px-4 rounded-xl bg-brand-olive-600 hover:bg-brand-olive-700 text-white font-bold text-xs transition-colors shadow-xs"
        >
          <CheckCircle2 className="w-4 h-4" />
          {t('games.knowIt')}
        </button>
      </div>
    </div>
  );
};
