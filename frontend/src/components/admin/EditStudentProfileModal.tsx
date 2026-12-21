import React, { useState, useEffect } from 'react';
import { api } from '../../lib/api';
import { toast } from '../../store/toastStore';
import {
  X,
  User,
  Globe,
  Gift,
  Layers,
  Check,
  Sparkles,
  Plus,
  Save,
} from 'lucide-react';

interface LearningTrackDraft {
  languageCode: string;
  languageId?: string | null;
  levelCode: string;
  levelId?: string | null;
}

interface EditStudentProfileModalProps {
  isOpen: boolean;
  onClose: () => void;
  user: any | null;
  languages: any[];
  levels: any[];
  packages: any[];
  sessionTypes: any[];
  onUpdated: () => void;
  language: 'ar' | 'he' | 'en';
}

const getLangFlag = (code?: string) => {
  switch ((code || '').toLowerCase()) {
    case 'en':
      return '🇺🇸';
    case 'he':
      return '🇮🇱';
    case 'ar':
      return '🇸🇦';
    case 'fr':
      return '🇫🇷';
    case 'ru':
      return '🇷🇺';
    case 'es':
      return '🇪🇸';
    default:
      return '🌐';
  }
};

export const EditStudentProfileModal: React.FC<EditStudentProfileModalProps> = ({
  isOpen,
  onClose,
  user,
  languages,
  levels,
  packages,
  sessionTypes,
  onUpdated,
  language,
}) => {
  const isRTL = language === 'ar' || language === 'he';
  const [activeTab, setActiveTab] = useState<'profile' | 'gift' | 'package'>('profile');

  // Profile & Multi-Language Tracks
  const [firstName, setFirstName] = useState('');
  const [lastName, setLastName] = useState('');
  const [email, setEmail] = useState('');
  const [phone, setPhone] = useState('');
  const [tracks, setTracks] = useState<LearningTrackDraft[]>([]);
  const [savingProfile, setSavingProfile] = useState(false);

  // Gift / Bonus Lesson
  const [bonusSessionTypeId, setBonusSessionTypeId] = useState('');
  const [bonusQty, setBonusQty] = useState(1);
  const [bonusReason, setBonusReason] = useState('');
  const [addingBonus, setAddingBonus] = useState(false);

  // Package Reassignment
  const [selectedPackageId, setSelectedPackageId] = useState('');
  const [assigningPkg, setAssigningPkg] = useState(false);

  const learningLanguageOptions =
    languages && languages.length > 0
      ? languages.filter((l: any) => ['en', 'he', 'ar', 'fr', 'es', 'ru'].includes((l.code || '').toLowerCase()))
      : [
          { id: '', code: 'en', labelEn: 'English', labelNative: 'English', flagEmoji: '🇺🇸' },
          { id: '', code: 'he', labelEn: 'Hebrew', labelNative: 'עברית', flagEmoji: '🇮🇱' },
        ];

  const levelOptions =
    levels && levels.length > 0
      ? levels
      : [
          { id: '', code: 'A1', labelEn: 'A1 — Beginner' },
          { id: '', code: 'A2', labelEn: 'A2 — Elementary' },
          { id: '', code: 'B1', labelEn: 'B1 — Intermediate' },
          { id: '', code: 'B2', labelEn: 'B2 — Upper Intermediate' },
          { id: '', code: 'C1', labelEn: 'C1 — Advanced' },
          { id: '', code: 'C2', labelEn: 'C2 — Mastery' },
          { id: '', code: 'NATIVE', labelEn: 'Native — Bilingual' },
        ];

  useEffect(() => {
    if (!isOpen || !user) return;
    setActiveTab('profile');
    setFirstName(user.firstName || '');
    setLastName(user.lastName || '');
    setEmail(user.email || '');
    setPhone(user.phone || '');
    setBonusQty(1);
    setBonusReason('');
    setSelectedPackageId('');

    const existingTracks: any[] = user.studentProfile?.learningTracks || [];
    if (existingTracks.length > 0) {
      setTracks(
        existingTracks.map((t) => ({
          languageCode: (t.languageCode || t.language?.code || '').toLowerCase(),
          languageId: t.languageId || t.language?.id || null,
          levelCode: (t.levelCode || t.level?.code || 'A1').toUpperCase(),
          levelId: t.levelId || t.level?.id || null,
        }))
      );
    } else if (user.learningLanguage?.code) {
      setTracks([
        {
          languageCode: user.learningLanguage.code.toLowerCase(),
          languageId: user.learningLanguageId || user.learningLanguage.id || null,
          levelCode: (user.studentProfile?.levelModel?.code || 'A1').toUpperCase(),
          levelId: user.studentProfile?.levelId || user.studentProfile?.levelModel?.id || null,
        },
      ]);
    } else {
      setTracks([
        {
          languageCode: 'he',
          levelCode: (user.studentProfile?.levelModel?.code || 'A1').toUpperCase(),
        },
      ]);
    }

    if (sessionTypes && sessionTypes.length > 0) {
      setBonusSessionTypeId(sessionTypes[0].id);
    }
  }, [isOpen, user, sessionTypes]);

  if (!isOpen || !user) return null;

  const toggleLanguageTrack = (lang: any) => {
    const code = (lang.code || '').toLowerCase();
    const exists = tracks.some((t) => t.languageCode === code);
    if (exists) {
      if (tracks.length === 1) {
        toast.warning(
          language === 'ar'
            ? 'يجب أن يكون للطالب لغة تعلم واحدة على الأقل'
            : language === 'he'
            ? 'יש לבחור לפחות שפת לימוד אחת'
            : 'Student must have at least one learning language.'
        );
        return;
      }
      setTracks(tracks.filter((t) => t.languageCode !== code));
    } else {
      const defLvl = levelOptions[0];
      setTracks([
        ...tracks,
        {
          languageCode: code,
          languageId: lang.id || null,
          levelCode: (defLvl?.code || 'A1').toUpperCase(),
          levelId: defLvl?.id || null,
        },
      ]);
    }
  };

  const updateTrackLevel = (languageCode: string, levelCode: string) => {
    const lvl = levelOptions.find((l: any) => (l.code || '').toUpperCase() === levelCode.toUpperCase());
    setTracks(
      tracks.map((t) =>
        t.languageCode === languageCode
          ? { ...t, levelCode: levelCode.toUpperCase(), levelId: lvl?.id || null }
          : t
      )
    );
  };

  const handleSaveProfile = async (e: React.FormEvent) => {
    e.preventDefault();
    setSavingProfile(true);
    try {
      await api.put(`/users/${user.id}/profile`, {
        firstName: firstName.trim(),
        lastName: lastName.trim(),
        email: email.trim(),
        phone: phone.trim() || null,
        learningTracks: tracks,
      });
      toast.success(
        language === 'ar'
          ? 'تم تحديث بيانات الطالب ولغات التعلم بنجاح!'
          : language === 'he'
          ? 'פרופיל התלמיד ושפות הלימוד עודכנו בהצלחה!'
          : 'Student profile & learning languages updated!'
      );
      onUpdated();
      onClose();
    } catch (err: any) {
      toast.error(err.response?.data?.message || err.response?.data?.error || 'Failed to update profile.');
    } finally {
      setSavingProfile(false);
    }
  };

  const handleAddBonusLesson = async (qtyOverride?: number) => {
    const qty = qtyOverride ?? bonusQty;
    if (!bonusSessionTypeId) {
      toast.warning('Please select a session duration.');
      return;
    }
    setAddingBonus(true);
    try {
      await api.post(`/users/${user.id}/bonus-lesson`, {
        sessionTypeId: bonusSessionTypeId,
        quantity: qty,
        reason: bonusReason.trim() || 'Gift / Bonus Lesson from Admin',
      });
      toast.success(
        language === 'ar'
          ? `تمت إضافة ${qty} حصة هدية للطالب بنجاح!`
          : language === 'he'
          ? `נוספו ${qty} שיעורי מתנה לתלמיד בהצלחה!`
          : `Added +${qty} gift lesson(s) to ${user.firstName}'s balance!`
      );
      setBonusReason('');
      onUpdated();
    } catch (err: any) {
      toast.error(err.response?.data?.message || err.response?.data?.error || 'Failed to add gift lesson.');
    } finally {
      setAddingBonus(false);
    }
  };

  const handleAssignPackage = async () => {
    if (!selectedPackageId) {
      toast.warning('Please select a package to assign.');
      return;
    }
    setAssigningPkg(true);
    try {
      await api.put(`/users/${user.id}/profile`, {
        packageId: selectedPackageId,
      });
      toast.success(
        language === 'ar'
          ? 'تم تعيين الباقة الجديدة للطالب بنجاح!'
          : language === 'he'
          ? 'החבילה החדשה הוקצתה לתלמיד בהצלחה!'
          : 'New package assigned successfully!'
      );
      setSelectedPackageId('');
      onUpdated();
    } catch (err: any) {
      toast.error(err.response?.data?.message || err.response?.data?.error || 'Failed to assign package.');
    } finally {
      setAssigningPkg(false);
    }
  };

  const currentBalances: any[] = user.studentProfile?.sessionBalances || [];
  const activePkg = user.studentProfile?.packages?.find((p: any) => p.status === 'ACTIVE');

  return (
    <div
      className="fixed inset-0 z-[90] flex items-center justify-center p-3 sm:p-4 bg-slate-950/70 backdrop-blur-sm overflow-y-auto"
      onClick={onClose}
    >
      <div
        onClick={(e) => e.stopPropagation()}
        dir={isRTL ? 'rtl' : 'ltr'}
        className="bg-white dark:bg-slate-900 rounded-3xl max-w-2xl w-full shadow-2xl border border-slate-200 dark:border-slate-800 overflow-hidden my-auto flex flex-col max-h-[90vh]"
      >
        {/* Header */}
        <div className="p-5 sm:p-6 bg-gradient-to-r from-teal-700 via-emerald-700 to-teal-800 text-white flex items-center justify-between shrink-0">
          <div className="flex items-center gap-3">
            <div className="w-11 h-11 rounded-2xl bg-white/20 flex items-center justify-center font-black text-base">
              {(user.firstName?.[0] || 'S').toUpperCase()}
              {(user.lastName?.[0] || '').toUpperCase()}
            </div>
            <div>
              <h3 className="text-base sm:text-lg font-extrabold leading-tight">
                {user.firstName} {user.lastName}
              </h3>
              <p className="text-xs text-teal-100">{user.email}</p>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="p-2 rounded-xl hover:bg-white/20 text-white cursor-pointer"
          >
            <X className="w-5 h-5" />
          </button>
        </div>

        {/* Sub-Navigation Tabs */}
        <div className="flex items-center gap-2 p-3 border-b border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/40 shrink-0">
          <button
            type="button"
            onClick={() => setActiveTab('profile')}
            className={`flex-1 py-2 px-3 rounded-xl text-xs font-extrabold flex items-center justify-center gap-1.5 transition cursor-pointer ${
              activeTab === 'profile'
                ? 'bg-teal-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-300 hover:bg-slate-200/70 dark:hover:bg-slate-800'
            }`}
          >
            <Globe className="w-4 h-4" />
            <span>{language === 'ar' ? 'الملف واللغات' : language === 'he' ? 'פרופיל ושפות' : 'Profile & Languages'}</span>
          </button>

          <button
            type="button"
            onClick={() => setActiveTab('gift')}
            className={`flex-1 py-2 px-3 rounded-xl text-xs font-extrabold flex items-center justify-center gap-1.5 transition cursor-pointer ${
              activeTab === 'gift'
                ? 'bg-emerald-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-300 hover:bg-slate-200/70 dark:hover:bg-slate-800'
            }`}
          >
            <Gift className="w-4 h-4" />
            <span>{language === 'ar' ? 'إضافة حصة هدية' : language === 'he' ? 'הוסף שיעור מתנה' : '+ Gift Lesson'}</span>
          </button>

          <button
            type="button"
            onClick={() => setActiveTab('package')}
            className={`flex-1 py-2 px-3 rounded-xl text-xs font-extrabold flex items-center justify-center gap-1.5 transition cursor-pointer ${
              activeTab === 'package'
                ? 'bg-indigo-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-300 hover:bg-slate-200/70 dark:hover:bg-slate-800'
            }`}
          >
            <Layers className="w-4 h-4" />
            <span>{language === 'ar' ? 'تغيير الباقة' : language === 'he' ? 'שינוי חבילה' : 'Change Package'}</span>
          </button>
        </div>

        {/* Scrollable Content */}
        <div className="p-5 sm:p-6 overflow-y-auto space-y-5 text-xs flex-1">
          {/* TAB 1: PROFILE & MULTI-LANGUAGE TAGS */}
          {activeTab === 'profile' && (
            <form onSubmit={handleSaveProfile} className="space-y-5">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
                <div>
                  <label className="block font-bold mb-1">First Name</label>
                  <input
                    type="text"
                    required
                    value={firstName}
                    onChange={(e) => setFirstName(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Last Name</label>
                  <input
                    type="text"
                    required
                    value={lastName}
                    onChange={(e) => setLastName(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Email</label>
                  <input
                    type="email"
                    required
                    value={email}
                    onChange={(e) => setEmail(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
                <div>
                  <label className="block font-bold mb-1">Phone / WhatsApp</label>
                  <input
                    type="tel"
                    value={phone}
                    onChange={(e) => setPhone(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                  />
                </div>
              </div>

              {/* Multi-Language Learning Tags + Independent Level per Language */}
              <div className="p-4 rounded-2xl bg-slate-50 dark:bg-slate-800/40 border border-slate-200 dark:border-slate-700 space-y-3">
                <div>
                  <h4 className="font-extrabold text-sm text-slate-900 dark:text-white flex items-center gap-1.5">
                    <Globe className="w-4 h-4 text-teal-600" />
                    <span>
                      {language === 'ar'
                        ? 'لغات التعلم والمستوى لكل لغة (يمكن اختيار أكثر من لغة)'
                        : language === 'he'
                        ? 'שפות לימוד ורמה לכל שפה (ניתן לבחור מספר שפות)'
                        : 'Learning Languages & Level per Language (Multi-Select)'}
                    </span>
                  </h4>
                  <p className="text-[11px] text-slate-500 mt-0.5">
                    {language === 'ar'
                      ? 'يمكن للطالب تعلم الإنجليزية والعبرية معاً بمستوى مستقل لكل لغة.'
                      : 'Tag one or more languages and assign each language its own CEFR level.'}
                  </p>
                </div>

                {/* Toggle Chips */}
                <div className="flex flex-wrap gap-2">
                  {learningLanguageOptions.map((lang: any) => {
                    const code = (lang.code || '').toLowerCase();
                    const isSelected = tracks.some((t) => t.languageCode === code);
                    return (
                      <button
                        key={code}
                        type="button"
                        onClick={() => toggleLanguageTrack(lang)}
                        className={`px-3.5 py-2 rounded-xl border font-bold text-xs flex items-center gap-1.5 transition cursor-pointer ${
                          isSelected
                            ? 'bg-teal-600 text-white border-teal-600 shadow-xs'
                            : 'bg-white dark:bg-slate-900 text-slate-700 dark:text-slate-300 border-slate-200 dark:border-slate-700 hover:border-teal-400'
                        }`}
                      >
                        <span>{lang.flagEmoji || getLangFlag(code)}</span>
                        <span>{lang.labelEn}</span>
                        {isSelected && <Check className="w-3.5 h-3.5" />}
                      </button>
                    );
                  })}
                </div>

                {/* Per-Language Level Selectors */}
                <div className="space-y-2 pt-2">
                  {tracks.map((track) => (
                    <div
                      key={track.languageCode}
                      className="flex items-center justify-between gap-3 p-3 rounded-xl bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-700"
                    >
                      <div className="flex items-center gap-2 font-extrabold text-slate-800 dark:text-slate-100">
                        <span className="text-base">{getLangFlag(track.languageCode)}</span>
                        <span className="uppercase">{track.languageCode}</span>
                        <span className="text-slate-400 font-normal">Level:</span>
                      </div>
                      <select
                        value={track.levelCode}
                        onChange={(e) => updateTrackLevel(track.languageCode, e.target.value)}
                        className="px-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold text-xs"
                      >
                        {levelOptions.map((lvl: any) => (
                          <option key={lvl.code} value={lvl.code.toUpperCase()}>
                            {lvl.labelEn || lvl.code}
                          </option>
                        ))}
                      </select>
                    </div>
                  ))}
                </div>
              </div>

              <div className="flex items-center justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={onClose}
                  className="px-4 py-2.5 rounded-xl bg-slate-100 dark:bg-slate-800 font-bold text-slate-700 dark:text-slate-300 cursor-pointer"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={savingProfile}
                  className="px-5 py-2.5 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-extrabold flex items-center gap-1.5 shadow-sm cursor-pointer disabled:opacity-60"
                >
                  <Save className="w-4 h-4" />
                  <span>{savingProfile ? 'Saving...' : 'Save Profile & Tags'}</span>
                </button>
              </div>
            </form>
          )}

          {/* TAB 2: ADD GIFT / BONUS LESSON */}
          {activeTab === 'gift' && (
            <div className="space-y-4">
              {/* Current Balances */}
              <div className="p-4 rounded-2xl bg-emerald-50/60 dark:bg-emerald-950/30 border border-emerald-200 dark:border-emerald-800 space-y-2">
                <span className="font-bold text-emerald-800 dark:text-emerald-300 uppercase tracking-wider text-[10px]">
                  Current Remaining Session Balances
                </span>
                <div className="flex flex-wrap gap-2">
                  {currentBalances.length > 0 ? (
                    currentBalances.map((b: any) => (
                      <span
                        key={b.id}
                        className="px-3 py-1.5 rounded-xl bg-white dark:bg-slate-900 border border-emerald-200 dark:border-emerald-800 font-extrabold text-xs text-slate-800 dark:text-white"
                      >
                        {b.sessionType?.durationMinutes}m: <span className="text-emerald-600">{b.balance}</span> left
                      </span>
                    ))
                  ) : (
                    <span className="text-slate-500">No session credits yet.</span>
                  )}
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold mb-1">Lesson Duration *</label>
                  <select
                    value={bonusSessionTypeId}
                    onChange={(e) => setBonusSessionTypeId(e.target.value)}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  >
                    {sessionTypes.map((st: any) => (
                      <option key={st.id} value={st.id}>
                        {st.durationMinutes} min ({st.labelEn || st.name})
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <label className="block font-bold mb-1">Number of Gift Lessons</label>
                  <input
                    type="number"
                    min={1}
                    max={50}
                    value={bonusQty}
                    onChange={(e) => setBonusQty(Math.max(1, Number(e.target.value) || 1))}
                    className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                  />
                </div>
              </div>

              <div>
                <label className="block font-bold mb-1">Reason / Gift Note (Optional)</label>
                <input
                  type="text"
                  placeholder="e.g. Welcome gift / Referral bonus / Goodwill compensation"
                  value={bonusReason}
                  onChange={(e) => setBonusReason(e.target.value)}
                  className="w-full p-2.5 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800"
                />
              </div>

              <div className="flex flex-wrap items-center gap-2 pt-2">
                <button
                  type="button"
                  disabled={addingBonus}
                  onClick={() => handleAddBonusLesson(1)}
                  className="flex-1 py-3 px-4 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white font-extrabold flex items-center justify-center gap-1.5 shadow-sm cursor-pointer disabled:opacity-60"
                >
                  <Gift className="w-4 h-4" />
                  <span>+1 Gift Lesson (Instant)</span>
                </button>
                <button
                  type="button"
                  disabled={addingBonus}
                  onClick={() => handleAddBonusLesson()}
                  className="py-3 px-5 rounded-xl bg-teal-600 hover:bg-teal-700 text-white font-extrabold flex items-center justify-center gap-1.5 shadow-sm cursor-pointer disabled:opacity-60"
                >
                  <Plus className="w-4 h-4" />
                  <span>Add +{bonusQty}</span>
                </button>
              </div>
            </div>
          )}

          {/* TAB 3: CHANGE / ASSIGN PACKAGE */}
          {activeTab === 'package' && (
            <div className="space-y-4">
              <div className="p-4 rounded-2xl bg-indigo-50/60 dark:bg-indigo-950/30 border border-indigo-200 dark:border-indigo-800">
                <span className="text-[10px] font-bold uppercase text-indigo-600 dark:text-indigo-400">
                  Current Active Package
                </span>
                <p className="text-sm font-extrabold text-slate-900 dark:text-white mt-0.5">
                  {activePkg?.package?.name || 'No active package'}
                </p>
              </div>

              <div>
                <label className="block font-bold mb-1.5">Assign / Change to Package</label>
                <select
                  value={selectedPackageId}
                  onChange={(e) => setSelectedPackageId(e.target.value)}
                  className="w-full p-3 rounded-xl border border-slate-200 dark:border-slate-700 bg-slate-50 dark:bg-slate-800 font-bold"
                >
                  <option value="">-- Select a package --</option>
                  {packages.map((pkg: any) => (
                    <option key={pkg.id} value={pkg.id}>
                      {pkg.name} — {pkg.totalLessons || pkg.lessonsCount || ''} lessons ({pkg.currency || 'ILS'} {pkg.price})
                    </option>
                  ))}
                </select>
              </div>

              <button
                type="button"
                disabled={assigningPkg || !selectedPackageId}
                onClick={handleAssignPackage}
                className="w-full py-3 rounded-xl bg-indigo-600 hover:bg-indigo-700 text-white font-extrabold flex items-center justify-center gap-2 shadow-sm cursor-pointer disabled:opacity-50"
              >
                <Sparkles className="w-4 h-4" />
                <span>{assigningPkg ? 'Assigning...' : 'Assign Selected Package'}</span>
              </button>
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

export default EditStudentProfileModal;
