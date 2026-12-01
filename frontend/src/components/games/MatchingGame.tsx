import React, { useState, useEffect } from 'react';
import confetti from 'canvas-confetti';
import { haptics } from '../../utils/haptics';
import { api } from '../../lib/api';
import { useTranslation } from '../../hooks/useTranslation';
import { Trophy, Sparkles, RefreshCw, CheckCircle2 } from 'lucide-react';
import { GamePointsBadge } from './GamePointsBadge';

interface Pair {
  hebrew?: string;
  english?: string;
  left?: string;
  right?: string;
  rightAr?: string;
  rightHe?: string;
}

interface MatchingGameProps {
  gameId: string;
  title: string;
  titleHe: string;
  titleAr?: string;
  contentLanguage?: string;
  pairs: Pair[];
  pointsReward: number;
  onFinish?: () => void;
}

export const MatchingGame: React.FC<MatchingGameProps> = ({
  gameId,
  title,
  titleHe,
  titleAr,
  contentLanguage,
  pairs,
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

  const [hebrewOrder, setHebrewOrder] = useState<number[]>([]);
  const [meaningOrder, setMeaningOrder] = useState<number[]>([]);
  const [selectedHebrew, setSelectedHebrew] = useState<string | null>(null);
  const [selectedEnglish, setSelectedEnglish] = useState<string | null>(null);
  const [matchedIds, setMatchedIds] = useState<string[]>([]);
  const [wrongPair, setWrongPair] = useState<{ hebrew: string; english: string } | null>(null);
  const [isCompleted, setIsCompleted] = useState(false);
  const [awardedPoints, setAwardedPoints] = useState(0);

  // Initialize and shuffle indices
  useEffect(() => {
    initGame();
  }, [pairs]);

  const initGame = () => {
    const indices = (pairs || []).map((_, idx) => idx);
    setHebrewOrder([...indices].sort(() => Math.random() - 0.5));
    setMeaningOrder([...indices].sort(() => Math.random() - 0.5));
    setSelectedHebrew(null);
    setSelectedEnglish(null);
    setMatchedIds([]);
    setWrongPair(null);
    setIsCompleted(false);
    setAwardedPoints(0);
  };

  const hebrewList = hebrewOrder.map((idx) => {
    const p: any = (pairs || [])[idx] || {};
    return { id: `pair-${idx}`, text: p.left || p.hebrew || '' };
  });

  const englishList = meaningOrder.map((idx) => {
    const p: any = (pairs || [])[idx] || {};
    const text = isContentAr
      ? p.rightAr || p.right || p.english || ''
      : isContentHe
      ? p.rightHe || p.right || p.english || ''
      : p.right || p.english || '';
    return { id: `pair-${idx}`, text };
  });

  const handleHebrewClick = (id: string) => {
    if (matchedIds.includes(id)) return;
    haptics.tap();
    setSelectedHebrew(id);

    if (selectedEnglish) {
      checkMatch(id, selectedEnglish);
    }
  };

  const handleEnglishClick = (id: string) => {
    if (matchedIds.includes(id)) return;
    haptics.tap();
    setSelectedEnglish(id);

    if (selectedHebrew) {
      checkMatch(selectedHebrew, id);
    }
  };

  const checkMatch = (hId: string, eId: string) => {
    if (hId === eId) {
      // Match found!
      haptics.success();
      const nextMatched = [...matchedIds, hId];
      setMatchedIds(nextMatched);
      setSelectedHebrew(null);
      setSelectedEnglish(null);
      setWrongPair(null);

      // Check if all matched
      if (nextMatched.length === pairs.length) {
        finishGame();
      }
    } else {
      // Wrong pair
      haptics.error();
      setWrongPair({ hebrew: hId, english: eId });
      setTimeout(() => {
        setSelectedHebrew(null);
        setSelectedEnglish(null);
        setWrongPair(null);
      }, 700);
    }
  };

  const finishGame = async () => {
    setIsCompleted(true);
    try {
      const res = await api.post(`/games/${gameId}/play`, {
        score: 100,
        completed: true,
      });
      const earned = typeof res.data?.pointsEarned === 'number' ? res.data.pointsEarned : 0;
      setAwardedPoints(earned);
      if (earned > 0) {
        confetti({
          particleCount: 120,
          spread: 80,
          origin: { y: 0.6 },
        });
      }
    } catch (err) {
      console.error('Failed to submit matching game session:', err);
      setAwardedPoints(0);
    }
  };

  if (isCompleted) {
    return (
      <div className="bg-white dark:bg-slate-900 rounded-3xl p-8 border border-slate-200 dark:border-slate-800 shadow-md text-center max-w-lg mx-auto transition-colors">
        <div className="w-16 h-16 rounded-full bg-amber-100 dark:bg-amber-950/60 text-amber-600 dark:text-amber-400 flex items-center justify-center mx-auto mb-4">
          <Trophy className="w-8 h-8" />
        </div>
        <h3 className="text-2xl font-bold text-slate-900 dark:text-white mb-1">{t('games.congrats')}</h3>
        <p className="text-sm text-slate-500 dark:text-slate-400 mb-4">
          {loc(
            `طابقت بنجاح جميع أزواج المفردات (${pairs.length})!`,
            `התאמת בהצלחה את כל ${pairs.length} זוגות המילים!`,
            `You correctly matched all ${pairs.length} Hebrew vocabulary pairs!`
          )}
        </p>

        <GamePointsBadge
          awardedPoints={awardedPoints}
          score={100}
          language={language}
          isPerfect={true}
        />

        <div className="flex gap-3 justify-center">
          <button
            onClick={initGame}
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
    <div className="max-w-xl mx-auto bg-white dark:bg-slate-900 rounded-3xl border border-slate-200 dark:border-slate-800 p-6 sm:p-8 shadow-xs transition-colors">
      <div className="flex items-center justify-between mb-4 gap-3">
        <div>
          <h3 className="font-bold text-slate-900 dark:text-white text-lg">
            {isAr ? titleAr || title : isHe ? titleHe : title}
          </h3>
          <p className="text-xs text-slate-500 dark:text-slate-400">
            {loc(
              'اختر الكلمة العبرية ثم اختر معناها المطابق.',
              'בחר מילה בעברית ולאחר מכן התאם לה את המשמעות הנכונה.',
              'Click a Hebrew word on the left, then click its English match on the right.'
            )}
          </p>
        </div>
        <span className="text-xs font-bold px-2.5 py-1 bg-brand-olive-50 dark:bg-brand-olive-950/60 text-brand-olive-700 dark:text-brand-olive-300 rounded-full border border-brand-olive-200 dark:border-brand-olive-800 shrink-0">
          {loc(`المطابقة: ${matchedIds.length} / ${pairs.length}`, `הותאמו: ${matchedIds.length} / ${pairs.length}`, `Matched: ${matchedIds.length} / ${pairs.length}`)}
        </span>
      </div>

      {/* Progress */}
      <div className="w-full h-1.5 bg-slate-100 dark:bg-slate-800 rounded-full overflow-hidden mb-6">
        <div
          className="h-full bg-brand-olive-500 transition-all duration-300"
          style={{ width: `${(matchedIds.length / Math.max(1, pairs.length)) * 100}%` }}
        />
      </div>

      {/* Grid: Hebrew column vs Meaning column */}
      <div className="grid grid-cols-2 gap-4">
        {/* Hebrew Words */}
        <div className="space-y-3">
          <span className="text-[11px] font-bold text-brand-teal-700 dark:text-brand-teal-400 uppercase tracking-wider block text-center">
            {loc('العبرية', 'עברית', 'Hebrew')}
          </span>
          {hebrewList.map((item) => {
            const isMatched = matchedIds.includes(item.id);
            const isSelected = selectedHebrew === item.id;
            const isWrong = wrongPair?.hebrew === item.id;

            let cardStyle =
              'border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800/80 hover:border-brand-teal-400 dark:hover:border-brand-teal-500 hover:bg-brand-teal-50/30 dark:hover:bg-brand-teal-950/30 text-slate-800 dark:text-slate-100';

            if (isMatched) {
              cardStyle = 'border-emerald-500 bg-emerald-50 dark:bg-emerald-950/40 text-emerald-800 dark:text-emerald-200 opacity-60 cursor-default';
            } else if (isWrong) {
              cardStyle = 'border-rose-500 bg-rose-50 dark:bg-rose-950/40 text-rose-800 dark:text-rose-200 animate-pulse';
            } else if (isSelected) {
              cardStyle = 'border-brand-teal-700 dark:border-brand-teal-400 bg-brand-teal-100/50 dark:bg-brand-teal-950/80 text-brand-teal-950 dark:text-brand-teal-100 ring-2 ring-brand-teal-500 font-bold';
            }

            return (
              <button
                key={item.id}
                dir="rtl"
                onClick={() => handleHebrewClick(item.id)}
                disabled={isMatched}
                className={`w-full py-3 px-4 rounded-xl border text-center transition-all font-hebrew text-base font-bold shadow-2xs ${cardStyle}`}
              >
                {item.text}
              </button>
            );
          })}
        </div>

        {/* Meanings */}
        <div className="space-y-3">
          <span className="text-[11px] font-bold text-slate-500 dark:text-slate-400 uppercase tracking-wider block text-center">
            {isContentAr ? 'المعنى بالعربية' : isContentHe ? 'משמעות / הגדרה' : 'English'}
          </span>
          {englishList.map((item) => {
            const isMatched = matchedIds.includes(item.id);
            const isSelected = selectedEnglish === item.id;
            const isWrong = wrongPair?.english === item.id;

            let cardStyle =
              'border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800/80 hover:border-brand-teal-400 dark:hover:border-brand-teal-500 hover:bg-brand-teal-50/30 dark:hover:bg-brand-teal-950/30 text-slate-800 dark:text-slate-100';

            if (isMatched) {
              cardStyle = 'border-emerald-500 bg-emerald-50 dark:bg-emerald-950/40 text-emerald-800 dark:text-emerald-200 opacity-60 cursor-default';
            } else if (isWrong) {
              cardStyle = 'border-rose-500 bg-rose-50 dark:bg-rose-950/40 text-rose-800 dark:text-rose-200 animate-pulse';
            } else if (isSelected) {
              cardStyle = 'border-brand-teal-700 dark:border-brand-teal-400 bg-brand-teal-100/50 dark:bg-brand-teal-950/80 text-brand-teal-950 dark:text-brand-teal-100 ring-2 ring-brand-teal-500 font-bold';
            }

            return (
              <button
                key={item.id}
                dir={isContentAr || isContentHe ? 'rtl' : 'ltr'}
                onClick={() => handleEnglishClick(item.id)}
                disabled={isMatched}
                className={`w-full py-3 px-4 rounded-xl border text-center transition-all text-sm font-semibold shadow-2xs ${cardStyle}`}
              >
                {item.text}
              </button>
            );
          })}
        </div>
      </div>
    </div>
  );
};

