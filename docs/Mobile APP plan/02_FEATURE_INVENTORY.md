# 02 — COMPLETE PLATFORM FEATURE INVENTORY & MOBILE COMPATIBILITY MATRIX

> **Classification Key (Mandatory 6-Tier Taxonomy):**
> - **[1] Fully supported by existing APIs** — Backend endpoints, auth, and payloads work out-of-the-box for Flutter.
> - **[2] Supported but requiring API improvements** — Works today, but needs pagination, error-handling wrapper, token rotation fix, or payload optimization for mobile grade.
> - **[3] Available on the website but missing mobile integration** — Relies on browser-only APIs (`speechSynthesis`, `iframe.print()`, `EventSource ?token=`, `Blob` `.ics`) that must be implemented natively in Flutter against existing data.
> - **[4] Requires new backend functionality** — Requires additive, non-breaking backend endpoints/tables (e.g., FCM/APNs device tokens, App Store account deletion endpoint).
> - **[5] Requires a native mobile capability** — Leverages OS hardware/services (Camera, Photo Library, Biometrics, TTS, Push/Local Notifications, Native Share, Calendar EventKit/Intents, Deep Links).
> - **[6] Not suitable for mobile (with technical justification)** — Multi-column desktop authoring/matrix tools where mobile provides an adapted summary/triage view while full bulk authoring remains desktop-first.

---

## 1. Module-by-Module Deep Feature Inventory (26 Modules)

### Module M01: Public Discovery & Dynamic Landing Showcase
- **Purpose & Description:** Prospective learner storefront showcasing academy value proposition, interactive trilingual pronunciation soundboard, dynamic packages catalog, teacher intro video reels, verified testimonials, and FAQ.
- **Target Roles:** Guest / Unauthenticated, `STUDENT` (quick return to dashboard).
- **Available Functionality & Interactions:** Hero banner & live announcement bar (`landing_page_config`), interactive Hebrew/English/Arabic word pronunciation cards, currency-aware package cards (`USD`/`ILS`), modal teacher intro video player, WhatsApp advisor CTA, language (`en`/`he`/`ar`) & theme (`light`/`dark`) toggles.
- **Business Rules:** Dynamic CMS config cached 300s in Redis; falls back to hardcoded trilingual copy if DB key missing.
- **Backend & DB Dependencies:** `settings.router.ts`, `packages.router.ts`; `SystemSetting` (`landing_page_config`, `platform_currency`, `teacher_videos`), `Package`, `PackageSessionItem`, `SessionType`.
- **API Endpoints:** `GET /api/v1/settings/landing-page`, `GET /api/v1/settings/currency`, `GET /api/v1/settings/teacher-videos`, `GET /api/v1/packages`.
- **Permissions:** Public (no auth).
- **Existing Limitations:** Soundboard uses browser `window.speechSynthesis`.
- **Mobile Requirements:** Native Onboarding & Explore Hub using `flutter_tts` for instant zero-latency Hebrew/English/Arabic audio preview, native `video_player` for teacher intro MP4s, and 1-tap transition to Placement Test, WhatsApp Advisor, or Login.

### Module M02: Authentication, Lockout Security & Profile Settings
- **Purpose & Description:** Email/password authentication, token lifecycle, brute-force account lockout, mandatory password change (`mustChangePw`), trilingual preference sync, and WebP profile avatar customization.
- **Target Roles:** All authenticated roles (`STUDENT`, `TEACHER`, `SALES`, `CS`, `ADMIN`, `SUPER_ADMIN`).
- **Available Functionality & Interactions:** Login with real-time remaining-attempts warning & 15-minute live lockout countdown; silent token refresh; logout with server revocation; profile name/language edit; avatar upload; password change (`min 8 chars`).
- **Business Rules:** 5 consecutive failed logins → 15-minute lock (`HTTP 429`, `retryAfterSeconds`); timing-attack dummy bcrypt comparison on unknown email; `RefreshToken` SHA-256 hashed in DB (7-day expiry). Note: Web `ProfileSettingsModal.tsx:39` sets `canCustomizeAvatar = Boolean(user)` (all logged-in roles can upload avatars via `PATCH /auth/profile`, converted by Sharp to WebP).
- **Backend & DB Dependencies:** `auth` module; `User`, `RefreshToken`, `RoleDefinition`, `Permission`, `AuditLog`, `SystemLog`.
- **API Endpoints:** `POST /api/v1/auth/login`, `POST /api/v1/auth/refresh`, `POST /api/v1/auth/logout`, `POST /api/v1/auth/change-password`, `PATCH /api/v1/auth/profile`, `GET /api/v1/auth/me`.
- **Existing Limitations:** 60s concurrent refresh grace period returns revoked `oldToken`; no self-service forgot-password or account-deletion endpoints; `mustChangePw` flag is returned on `User` and cleared on `/auth/change-password`, requiring an explicit post-login guard screen on mobile.
- **Mobile Requirements:** `flutter_secure_storage` Keychain/Keystore storage, `Dio` `QueuedInterceptorsWrapper` serialized refresh, mandatory `ForceChangePasswordScreen` when `user.mustChangePw == true`, optional Biometric App Unlock (`local_auth`), native `image_picker` + WebP cropper, and additive `DELETE /api/v1/auth/me` account-deletion request endpoint for App Store / Play Store compliance.

### Module M03: Unified Family / Parent–Child Account Governance
- **Purpose & Description:** Enables one parent/guardian household to link multiple child/spouse `Student` profiles and switch between learner dashboards with one tap without re-entering credentials.
- **Target Roles:** `STUDENT` (`isParent: true`, `familyRole: PARENT | CHILD | SPOUSE`), `ADMIN`, `SUPER_ADMIN`, `SALES`.
- **Available Functionality & Interactions:** Student top `FamilyProfileSwitcher` banner showing active learner + 1-tap profile pills; Admin/Sales `FamilyManagementModal` & `AddChildModal` (auto-generates `parent+child@domain` email alias if omitted).
- **Business Rules:** Switching verifies parent, child, or sibling relationship in DB (`users.service.ts:749-753`). Each family member maintains independent `Student` level, packages, session balances, games, coins, and homework.
- **Backend & DB Dependencies:** `students` & `users` modules; `User` self-relation `FamilyMembers` (`parentId`), `Student`.
- **API Endpoints:** `GET /api/v1/students/family/profiles`, `POST /api/v1/students/family/switch/:targetUserId`, `GET /api/v1/users/:id/family`, `POST /api/v1/users/:id/children`, `POST /api/v1/users/:id/link-family`, `DELETE /api/v1/users/:id/unlink-family`.
- **Existing Limitations:** **CRITICAL BUG (`VERIFIED`)**: `switchFamilyProfile` issues a 15m/7d `accessToken` for the target child without issuing a `refreshToken`, causing silent identity reversion on token refresh.
- **Mobile Requirements:** Fix backend `switchFamilyProfile` to return `{ token, refreshToken, user }`; render persistent Liquid Glass / Material 3 Family Switcher Pill in Student AppBar with instant Riverpod state invalidation.

### Module M04: Multi-Language Student Learning Tracks
- **Purpose & Description:** Allows a single student to study multiple target languages simultaneously at independent CEFR levels (e.g., English `A2` + Hebrew `B1`).
- **Target Roles:** `STUDENT`, `ADMIN`, `SUPER_ADMIN`, `SALES`.
- **Available Functionality & Interactions:** Admin `EditStudentProfileModal` assigns multiple `{ languageCode, levelCode }` tracks; Student `PracticeShort` feed and `Games` filter dynamically adapt to all assigned tracks (`All My Tracks` vs per-language pills).
- **Business Rules:** Primary track (index 0) auto-synchronizes legacy `User.learningLanguageId`, `Student.levelId`, and `Student.level` enum for backward compatibility (`users.service.ts:843-863`).
- **Backend & DB Dependencies:** `users`, `students`, `shorts` modules; `StudentLearningTrack`, `Language`, `Level`.
- **API Endpoints:** `PUT /api/v1/users/:id/profile`, `GET /api/v1/students/:id`, `GET /api/v1/shorts?tracks=AR_EN:A2,AR_HE:B1`.
- **Mobile Requirements:** Track switcher chips on Student Home, Shorts, and Practice screens.

### Module M05: Session Packages, Multi-Duration Wallets & Gift Credits
- **Purpose & Description:** Catalog of session bundles allocating specific quantities of configurable durations (`15m`, `25m`, `40m`, `55m`), promotional coupons, direct admin credit grants, and gift bonus lessons.
- **Target Roles:** Public/Guest, `STUDENT`, `SALES`, `CS`, `ADMIN`, `SUPER_ADMIN`.
- **Available Functionality & Interactions:** Browse packages (with sale badges, strike-through original prices, `USD`/`ILS` formatting), validate promo codes, view per-duration `StudentSessionBalance` quotas, Admin/Sales package assignment, Admin custom credit grant & 1-click Gift Bonus Lesson (`1..50` sessions).
- **Business Rules:** Purchased/assigned package balances have `expiresAt: null` (3650-day horizon — valid until used up); Gift bonus lessons carry a 365-day `expiresAt` (`reminderJob.ts` clears `expiresAt` periodically!). Booking deducts `1` unit from matching `SessionType` balance and increments `StudentPackage.lessonsUsed` (`COMPLETED` when `lessonsUsed >= lessonsTotal`).
- **Backend & DB Dependencies:** `packages`, `session-types`, `students`, `users` modules; `Package`, `PackageSessionItem`, `SessionType`, `StudentPackage`, `StudentSessionBalance`, `SessionBalanceLedger`, `BalanceTransaction`, `Coupon`.
- **API Endpoints:** `GET /api/v1/packages`, `POST /api/v1/packages/validate-coupon`, `POST /api/v1/packages`, `PATCH /api/v1/packages/:id`, `DELETE /api/v1/packages/:id`, `POST /api/v1/packages/:id/assign`, `POST /api/v1/packages/grant-credits`, `GET /api/v1/packages/coupons/all`, `POST /api/v1/packages/coupons`, `DELETE /api/v1/packages/coupons/:id`, `POST /api/v1/users/:id/bonus-lesson`, `GET /api/v1/session-types` (+ CRUD).
- **Mobile Requirements:** Wallet screen displaying per-duration quota rings, coupon validator, and Apple Guideline 3.1.3(d)-compliant 1-on-1 live human tutoring copy (no external digital-goods checkout links).

### Module M06: Manual Proof-of-Payment Upload, Approval & Official PDF Receipts
- **Purpose & Description:** End-to-end financial verification workflow where Sales/Admin upload bank-transfer/wire screenshots (auto-converted to WebP), Admins approve/reject proofs to atomically activate packages, and Students download official itemized receipts/vouchers.
- **Target Roles:** `SALES`, `ADMIN`, `SUPER_ADMIN` (submission/review); `STUDENT` (unified transaction ledger & receipts).
- **Available Functionality & Interactions:** Multipart proof upload (`<= 10 MB`, JPEG/PNG/WebP/GIF/PDF), WebP preview lightbox, 1-click Admin Approve/Reject with reason, Student unified ledger (`PACKAGE_ACTIVATION`, `SESSION_BOOKING`, `SESSION_REFUND`, `ADMIN_ADJUSTMENT`) with official digital-seal receipt modal & PDF export.
- **Business Rules:** `SALES` sees only payments they created; approval runs an atomic Prisma `$transaction` creating `StudentPackage`, upserting `StudentSessionBalance` per `PackageSessionItem`, writing `SessionBalanceLedger`, and creating `PACKAGE_ACTIVATED` notification. Note: if `file.mimetype === 'application/pdf'`, `sharp(file.buffer)` in `payments.controller.ts:36` will fail unless Sharp has libvips PDF support (rare on Alpine/Vercel) — mobile should capture/upload images (`JPEG`/`PNG`/`WebP`/`HEIC` converted to JPEG/WebP).
- **Backend & DB Dependencies:** `payments`, `students` modules; `Payment`, `StudentPackage`, `StudentSessionBalance`, `SessionBalanceLedger`.
- **API Endpoints:** `GET /api/v1/payments`, `POST /api/v1/payments`, `POST /api/v1/payments/upload`, `POST /api/v1/payments/:id/approve`, `POST /api/v1/payments/:id/reject`, `GET /api/v1/students/:id/transactions`.
- **Mobile Requirements:** Native camera/photo-library receipt capture with `flutter_image_compress` for Sales/Admin, swipe/tap payment approval in Admin mobile hub, and native Dart `pdf` + `printing` vector PDF receipt generator & OS share sheet for Students.

### Module M07: 1-on-1 Lesson Booking Engine (One-Time & 4-Week Regular Schedules)
- **Purpose & Description:** Multi-step slot discovery and booking engine supporting both flexible single lessons (`ONE_TIME`) and recurring 4-week monthly reservations (`REGULAR`) across `25m`, `40m`, and `55m` durations.
- **Target Roles:** `STUDENT`, `CS`, `SALES`, `ADMIN`, `SUPER_ADMIN`.
- **Available Functionality & Interactions:** Choose mode (`One-Time` vs `Fixed Weekly Regular`), select duration (`25/40/55m`) showing live balance for that duration, browse available 12h Israel-Time slots aggregated across all teachers, filter/select available certified teacher (or view alternative open times for a busy teacher), confirm booking with atomic balance deduction.
- **Business Rules:**
  - Weekly Regular slot cap scales by package size: `>=16` lessons → max `4/wk`; `>=12` → `3/wk`; `>=8` → `2/wk`; `<8` → `1/wk` (books `N * 4` sessions across 4 weeks).
  - Overlap collision prevention across `[scheduledAt, scheduledAt + durationMinutes]` (`HTTP 409`).
  - Zero-balance block directs student to WhatsApp package renewal (`lessons.service.ts:154-159`), bypassed when booked by privileged staff (`ADMIN`, `SUPER_ADMIN`, `SALES`, `CS`).
- **Backend & DB Dependencies:** `lessons`, `teachers` modules; `Lesson`, `TimeSlot`, `Teacher`, `StudentSessionBalance`, `SessionBalanceLedger`, `StudentPackage`.
- **API Endpoints:** `GET /api/v1/teachers`, `GET /api/v1/teachers/:id/slots`, `POST /api/v1/lessons`, `POST /api/v1/lessons/regular`.
- **Mobile Requirements:** Touch-first 3-step bottom-sheet / wizard booking flow with dual timezone display (`Israel Time IST/IDT` + user's local device timezone toggle), haptic confirmation, and 1-tap native Calendar sync.

### Module M08: Live Classroom, Countdown Island, Rescheduling, Cancellation & Attendance
- **Purpose & Description:** Live lesson lifecycle management from pre-lesson countdown to Zoom launch, zero-fee rescheduling, credit-refunding cancellation, attendance tracking, and completion XP rewards.
- **Target Roles:** `STUDENT`, `TEACHER`, `CS`, `ADMIN`, `SUPER_ADMIN`.
- **Available Functionality & Interactions:** `LiveLessonCountdownIsland` (pulses emerald when `<=15m` or live now), 1-tap `Join Class (Zoom)`, Google/Apple Calendar sync, `RescheduleModal` (moves lesson to new open slot of same teacher at zero credit cost), Cancel Lesson (restores +1 session balance & frees `TimeSlot`), Teacher Attendance (`ATTENDED`, `ABSENT`, `EXCUSED`), Complete Lesson (`+50 XP` default + milestone coins).
- **Business Rules:** Cancelling a `SCHEDULED` lesson atomically refunds `+1` to `StudentSessionBalance`, records `LESSON_REFUND` in `SessionBalanceLedger`, decrements `StudentPackage.lessonsUsed`, and resets `StudentPackage.status` to `ACTIVE`. (Note: Receipt policy copy mentions 12-hour notice, though `cancelLesson` in `lessons.service.ts:668` currently refunds any `SCHEDULED` lesson without enforcing a 12h cutoff in backend code — `VERIFIED`!).
- **Backend & DB Dependencies:** `lessons` module; `Lesson`, `TimeSlot`, `StudentSessionBalance`, `SessionBalanceLedger`, `PointsLedger`, `CoinTransaction`, `Notification`.
- **API Endpoints:** `GET /api/v1/lessons`, `GET /api/v1/lessons/:id`, `PATCH /api/v1/lessons/:id`, `DELETE /api/v1/lessons/:id`, `POST /api/v1/lessons/:id/reschedule`, `POST /api/v1/lessons/:id/complete`, `PUT /api/v1/lessons/:id/attendance`.
- **Mobile Requirements:** Prominent Hero Countdown Island on Student & Teacher Home screens, iOS Live Activity / Dynamic Island & Android Ongoing Countdown Notification (`PROPOSED IMPROVEMENT`), native Zoom app deep-link launch, and native EventKit / Calendar intent integration.

### Module M09: Structured Lesson Notes (Hebrew + Nikud Virtual Keyboard) & Cloud Recordings
- **Purpose & Description:** Rich post-lesson pedagogical study guides authored by teachers (with built-in Hebrew alphabet + 14 Nikud vowel marks keyboard, vocabulary tables, color-highlighted idioms, and audio pronunciation clips) plus categorized Google Drive / YouTube / MP4 class recordings.
- **Target Roles:** `TEACHER`, `ADMIN`, `SUPER_ADMIN` (authoring); `STUDENT` (studying & replay).
- **Available Functionality & Interactions:** `StructuredNotesEditorModal` (4 tabs: Summary + Hebrew/Nikud virtual keyboard, Vocab builder, Color highlights, Audio clip URLs + auto-synced Recording URL), `StructuredNotesViewer` (1-tap copy phrases, inline audio player, vocabulary table), `RecordedSession` categorized repository & `DriveViewerModal`.
- **Business Rules:** `Lesson.teacherNotes` stores serialized JSON (`StructuredNotesData`) or plain text fallback; students see recordings explicitly assigned to their `studentId` OR broadcast recordings where `studentId == null` (`recorded-sessions.service.ts:20-23`).
- **Backend & DB Dependencies:** `lessons`, `recorded-sessions` modules; `Lesson`, `RecordedSession`, `Notification`.
- **API Endpoints:** `PATCH /api/v1/lessons/:id`, `POST /api/v1/lessons/:id/recording`, `GET /api/v1/recorded-sessions`, `POST /api/v1/recorded-sessions`, `PATCH /api/v1/recorded-sessions/:id`, `DELETE /api/v1/recorded-sessions/:id`.
- **Mobile Requirements:** Custom Flutter Hebrew + 14-Nikud (`ַ ָ ִ ֵ ֶ ֹ ֻ ְ ּ ׁ ׂ ֲ ֳ ֱ`) keyboard accessory bar above system keyboard for Teachers; native `just_audio` clip player + `flutter_tts` tap-to-pronounce on vocab rows; offline Drift caching of structured notes; pooled `InAppWebView` / `video_player` for Google Drive & MP4 recordings.

### Module M10: Teacher Availability Calendar & 4-Week Schedule Matrix
- **Purpose & Description:** Instructor schedule planning up to 45 days ahead across 28 daily 25-minute blocks (`08:00`–`21:55` Israel Time), batch slot opening, day-to-day schedule copying, default Zoom link sync, and 4-week matrix monitoring.
- **Target Roles:** `TEACHER`, `ADMIN`, `SUPER_ADMIN`.
- **Available Functionality & Interactions:** Morning/Afternoon/Evening slot filters, 1-tap open/delete slot, mandatory/default Zoom URL configuration, `BulkOpenSlotsModal` (multi-day batch creation), `CopyScheduleModal` (clone one weekday's slots across multiple weekdays), Clear unbooked day slots, `TeachersCalendarTab` (`matrix` vs `detailed` week view), and `TeacherShareModal`.
- **Business Rules:** Open slots cannot be planned >45 days in advance (`teachers.service.ts:157-160`); updating `defaultZoomLink` retroactively updates all unbooked slots that had empty or placeholder Zoom links (`teachers.service.ts:209-223`); `clearDaySlots` never deletes booked slots (`isBooked: false`).
- **Backend & DB Dependencies:** `teachers` module; `Teacher`, `TimeSlot`, `Lesson`.
- **API Endpoints:** `GET /api/v1/teachers/:id`, `GET /api/v1/teachers/:id/calendar`, `GET /api/v1/teachers/:id/slots`, `PATCH /api/v1/teachers/:id/zoom-link`, `POST /api/v1/teachers/:id/slots`, `POST /api/v1/teachers/:id/slots/batch`, `POST /api/v1/teachers/:id/slots/copy-day`, `DELETE /api/v1/teachers/:id/slots/day/:dayOfWeek`, `DELETE /api/v1/teachers/:id/slots/:slotId`, `GET /api/v1/teachers/:id/students`.
- **Mobile Requirements:** Native horizontal week-strip + Morning/Afternoon/Evening grouped slot pills for effortless single-handed slot toggling, batch open bottom sheet, and native OS share sheet for teacher booking profile link.

### Module M11: Central Homework Bank, Interactive Reading Solver & Legacy Homework
- **Purpose & Description:** Dual-mode homework system: (1) Admin-authored `HomeworkTemplate` bank of CEFR reading passages & auto-graded `TRUE_FALSE` / `MULTIPLE_CHOICE` / `SHORT_ANSWER` questions assigned by Teachers from a searchable catalog; and (2) custom free-form homework with Drive/PDF attachments, student text notes, and teacher feedback.
- **Target Roles:** `ADMIN`/`SUPER_ADMIN` (Template Bank CRUD), `TEACHER` (Catalog browse, assign template or custom HW, inspect/review submissions), `STUDENT` (Interactive solver + free-form submission).
- **Available Functionality & Interactions:** `HomeworkBankTab` template authoring, Teacher `catalog` vs `submissions` toggle, Student `InteractiveHomeworkSolverModal` (sanitized questions before submission, instant auto-grading, score/percentage badge, `+20 XP` confetti celebration, post-submission answer & explanation reveal).
- **Business Rules:** `getHomeworkForSolving` strips `correctAnswer` and `explanation` until `status` is `SUBMITTED` or `REVIEWED` (`homework.service.ts:395-408`). Submitting homework awards XP (`PointRule` `HOMEWORK_SUBMITTED`, default 20–25 pts) and triggers teacher/student notifications.
- **Backend & DB Dependencies:** `homework` module; `HomeworkTemplate`, `Homework`, `PointsLedger`, `Notification`.
- **API Endpoints:** `GET/POST /api/v1/homework/templates`, `GET/PUT/DELETE /api/v1/homework/templates/:id`, `GET /api/v1/homework/catalog`, `POST /api/v1/homework/assign-template`, `GET /api/v1/homework/:id/solve`, `POST /api/v1/homework/:id/submit-interactive`, `GET/POST /api/v1/homework`, `PATCH /api/v1/homework/:id/submit`, `PATCH /api/v1/homework/:id/review`, `GET /api/v1/students/:id/homework`.
- **Existing Limitations:** **RBAC Seed Gap (`VERIFIED`)**: `homework:view_bank` and `homework:assign` must be seeded for `TEACHER` role so teachers don't hit `403` on catalog/assign!
- **Mobile Requirements:** Distraction-free mobile reading-comprehension split/collapsible passage reader + interactive question cards for Students (with offline passage read cache); quick catalog assignment & submission review for Teachers; Admin template CRUD optimized for desktop with mobile read/toggle/assign capability.

### Module M12: Learn in Shorts (`PracticeShort` Vertical Video Reels)
- **Purpose & Description:** TikTok/Reels-style 9:16 vertical short-form video feed tailored automatically to the student's active language track(s) and CEFR proficiency level(s).
- **Target Roles:** `STUDENT`, `TEACHER` (view/interact); `ADMIN`, `SUPER_ADMIN` (`ShortsManagementTab` CRUD & drag-reorder).
- **Available Functionality & Interactions:** Track switcher (`All My Tracks` / per-language pill / `Explore All`), vertical swipe feed, double-tap heart animation & like counter, bookmark/save toggle, expandable pedagogical notes overlay, native share, view count tracking.
- **Business Rules:** Supports multi-track query (`?tracks=AR_EN:A2,AR_HE:B1`), auto-extracts `googleDriveId` and generates Drive thumbnail URL (`https://drive.google.com/thumbnail?id={id}&sz=w1000`).
- **Backend & DB Dependencies:** `shorts` module; `PracticeShort`, `ShortInteraction`, `Level`.
- **API Endpoints:** `GET /api/v1/shorts`, `POST /api/v1/shorts/:id/interact`, `POST /api/v1/shorts/:id/view`, `GET /api/v1/shorts/admin/all`, `POST /api/v1/shorts`, `PUT /api/v1/shorts/:id`, `DELETE /api/v1/shorts/:id`, `POST /api/v1/shorts/admin/reorder`.
- **Mobile Requirements:** Full-bleed edge-to-edge vertical `PageView.builder` theater with translucent Liquid Glass action rail, optimistic like/bookmark state, and `EngrewAdaptiveVideoPlayer` (native `video_player` for MP4 URLs + pooled single-active `InAppWebView` with thumbnail pre-render for Google Drive embeds so vertical page swipes remain 120 FPS fluid!).

### Module M13: CEFR Interactive Games Suite, Teacher Builder & Anti-Farming XP Engine
- **Purpose & Description:** Gamified language drills across CEFR levels (`A1`–`C2` & `NATIVE`) and target languages (`he`, `en`, `ar`), plus Teacher custom game authoring and lesson-specific game unlocks.
- **Target Roles:** `STUDENT` (play & earn XP/Coins), `TEACHER` (author custom `FLASHCARD`/`MATCHING`/`QUIZ` games & unlock games per lesson), `ADMIN`/`SUPER_ADMIN`.
- **Available Functionality & Interactions:**
  - **7 Active Interactive Game Modes**:
    1. `FLASHCARD` (3D flip card, Nikud Hebrew text, `he-IL` TTS audio button, "Review Again" vs "Know It").
    2. `PRONUNCIATION` (renders via `FlashcardGame` with phonetic drill mapping + TTS).
    3. `QUIZ` (4-option multiple choice, anti-answer-leak Hebrew prompt masker, explanation reveal).
    4. `MATCHING` (2-column shuffled Hebrew ↔ meaning tap-to-pair with mismatch pulse & haptic feedback).
    5. `SENTENCE_BUILDER` (tap-to-assemble scrambled word chips into grammatical sentences + hint & TTS playback).
    6. `WORD_SCRAMBLE` (letter-tile spelling slots with phonetic clue & TTS).
    7. `SPEED_ROUND` (45-second rapid-fire sprint with 2x/3x combo streak multipliers).
  - *(Note: 5 additional `GameType` enum values — `FILL_BLANK`, `LISTENING`, `DRAG_DROP`, `CROSSWORD`, `MEMORY_CARDS` — exist in Prisma schema without web renderers; mobile will include a graceful fallback card or optional Phase 2 renderers.)*
- **Business Rules:**
  - **Level A1 Answer-Leak Protection (`StudentDashboard.tsx:3422-3430`)**: When UI language is Hebrew on an `A1` Hebrew game, prompts stay in the student's native language (`ar` or `en`) so answers aren't leaked!
  - **Anti-Farming Delta XP Formula (`games.service.ts:435-481`)**: Passing requires `completed && score >= 50`. `potentialPoints = round(pointsReward * score / 100) + (score == 100 ? 25 : 0)`. Points awarded = `max(0, potentialPoints - totalPointsAlreadyEarned)`! Every 100 cumulative XP automatically mints `+10 Coins`!
- **Backend & DB Dependencies:** `games`, `point-rules` modules; `Game`, `StudentGameSession`, `StudentGameUnlock`, `PointsLedger`, `PointRule`, `CoinTransaction`.
- **API Endpoints:** `GET /api/v1/games`, `GET /api/v1/games/:id`, `GET /api/v1/games/:id/access`, `POST /api/v1/games/:id/unlock`, `POST /api/v1/games`, `PUT/PATCH /api/v1/games/:id`, `DELETE /api/v1/games/:id`, `POST /api/v1/games/:id/play`, `GET/PUT /api/v1/point-rules`.
- **Mobile Requirements:** 120 FPS native Flutter game widgets (`Matrix4.rotationY` 3D card flip, `Wrap` animated word/letter chips, `flutter_tts` offline-capable pronunciation, native `HapticFeedback`, confetti particle overlay, and Drift offline deck caching).

### Module M14: Gamification Cosmetics Store, Coins Economy, Leaderboards, Badges & Certificates
- **Purpose & Description:** Dual-currency retention loop where XP drives **Leaderboard** rank (`weekly`, `monthly`, `all_time`, per-level) & seasonal **Badges**, while **Coins** buy equippable **Avatar Frames** (15 presets + studio tokens) and **Styled Nicknames** (13 presets + studio tokens), complemented by verifiable **Completion Certificates**.
- **Target Roles:** `STUDENT` (browse, redeem, equip, leaderboard, certificates), `ADMIN`/`SUPER_ADMIN` (Store CRUD, coin grant/deduct, season reset), `CS` (coin transaction audit).
- **Available Functionality & Interactions:** Animated coin balance counter, rarity filters (`COMMON`, `RARE`, `EPIC`, `LEGENDARY`), live preview on student's own avatar/name, custom redemption confirmation sheet, 1-tap equip/unequip immediately reflected across Navbar/Leaderboard/Lessons, coin transaction history, top-50 leaderboard podium, official certificate viewer & PDF print/share.
- **Business Rules:** Points are NEVER deducted when spending Coins; students cannot buy the same item twice (`@@unique([studentId, storeItemId])`); equipping an item automatically unequips any other item of the same `StoreItemType`.
- **Backend & DB Dependencies:** `store`, `games`, `students` modules; `StoreItem`, `StudentStoreItem`, `CoinTransaction`, `Badge`, `Certificate`, `PointsLedger`.
- **API Endpoints:** `GET /api/v1/store/items`, `GET /api/v1/store/items/:id`, `GET /api/v1/store/my-coins`, `GET /api/v1/store/my-inventory`, `POST /api/v1/store/redeem`, `POST /api/v1/store/equip`, `POST /api/v1/store/items`, `PUT /api/v1/store/items/:id`, `DELETE /api/v1/store/items/:id`, `POST /api/v1/store/grant-coins`, `GET /api/v1/store/transactions`, `GET /api/v1/store/transactions/:studentId`, `GET /api/v1/games/leaderboard`, `POST /api/v1/games/leaderboard/reset-season`, `GET/POST /api/v1/students/:id/certificates`.
- **Mobile Requirements:** Native `CustomPainter` (`SweepGradient` rotating conic rings, radar glow pulses, ornament badges) + `ShaderMask` animated shimmer nicknames faithfully reproducing all 15 frame + 13 nickname presets and studio tokens (`ring:*`, `thick:*`, `glow:*`, `shape:*`, `ornament:*`, `fill:*`, `textfx:*`); native PDF export for Certificates.

### Module M15: Level Advancement Exams & Student Progress Analytics
- **Purpose & Description:** Teacher-unlocked formal level progression exams with single-attempt integrity and automatic level promotion, paired with an 8-week student learning telemetry dashboard.
- **Target Roles:** `STUDENT` (take unlocked exam, view progress charts), `TEACHER` (unlock exam for student), `ADMIN`/`SUPER_ADMIN` (author exams, reset attempts).
- **Available Functionality & Interactions:** `StudentExamsAndWalletModal` exam runner, automatic grading against `passingScore` (default `70%`), instant promotion to next `Level` (`sortOrder + 1`) + `+100 XP`, `StudentProgressTab` 8-week attendance & XP charts (`Recharts` → Flutter `fl_chart`), per-game-type accuracy bars, and Alef-to-Vav milestone roadmap.
- **Backend & DB Dependencies:** `level-exams`, `students`, `levels` modules; `LevelExam`, `StudentLevelExam`, `Level`, `Student`.
- **API Endpoints:** `GET/POST /api/v1/level-exams`, `POST /api/v1/level-exams/:examId/open/:studentId`, `GET /api/v1/level-exams/my-exams`, `POST /api/v1/level-exams/:id/submit`, `POST /api/v1/level-exams/:id/reset`, `GET /api/v1/students/:id/progress`, `GET/POST/PUT/DELETE /api/v1/levels`.
- **Existing Limitations:** `level-exams.controller.ts` lacks `try/catch -> next(err)`! Also `StudentExamsAndWalletModal` calls broken `/students/me/dashboard` instead of `/students/${user.id}/dashboard`.
- **Mobile Requirements:** Full-screen focus exam mode with accidental-exit confirmation dialog, native `fl_chart` interactive touch charts, and UUID-based student dashboard queries.

### Module M16: Public Adaptive Placement Test & Lead Conversion Engine
- **Purpose & Description:** Multi-assessment public language placement engine (`en`, `he`, `ar`) capturing candidate leads (`firstName`, `lastName`, `email`, `phone`, `nativeLanguage`), enforcing 1 attempt per email/phone, stopping early on `maxMistakes` (default 4), computing CEFR `A1–C2`, generating a branded certificate, and allowing Staff 1-click conversion into an active `Student` account.
- **Target Roles:** Public Candidate (unauthenticated), `SALES`, `CS`, `ADMIN`, `SUPER_ADMIN`.
- **Available Functionality & Interactions:** Assessment selector, eligibility check, strict target-language question renderer (`cleanEnglishText` strips parenthetical translations so answers never leak), countdown timer (default `20m`) with auto-submit, live per-question mistake counter via `/check-answer`, result screen with CEFR badge + PDF certificate + WhatsApp advisor share; Admin/Sales/CS submissions CRM with 1-click `Allow Retake` and `Convert to Student`.
- **Backend & DB Dependencies:** `placement-test` module; `PlacementAssessment`, `PlacementTestQuestion`, `PlacementTestSubmission`, `User`, `Student`.
- **API Endpoints:** All 17 `/api/v1/placement-test/*` endpoints.
- **Mobile Requirements:** Native guest-accessible Placement Test flow right from the Welcome/Login screen (also a huge App Store review advantage because reviewers can test a complete interactive exam flow immediately without credentials!), native PDF certificate generation/sharing, and Universal Link support for `https://placementtest.engrew.com`.

### Module M17: Free Trials CRM, Lesson Feedback, Teacher Surveys & Verified Review Links
- **Purpose & Description:** Acquisition and quality-assurance loops: Free Trial scheduling & student conversion; post-lesson 3-axis ratings (`quality`, `difficulty`, `pace`); 1-per-teacher `TeacherSurvey` (`communication`, `knowledge`, `punctuality`, `overallRating`) with a **7-day edit window lock**; and tokenized public `ReviewLink` invitations.
- **Target Roles:** `STUDENT`, `TEACHER`, `SALES`, `CS`, `ADMIN`, `SUPER_ADMIN`, Public Reviewer (`/review/:token`).
- **Backend & DB Dependencies:** `free-trials`, `feedback`, `review-links` modules; `FreeTrial`, `LessonFeedback`, `TeacherSurvey`, `ReviewLink`, `ReviewSubmission`.
- **API Endpoints:** 6 `/api/v1/free-trials/*`, 8 `/api/v1/feedback/*`, 5 `/api/v1/review-links/*`.
- **Mobile Requirements:** Post-lesson native rating bottom sheet, Teacher Survey editor showing remaining edit-window countdown (`editLockedAt`), Universal Link `/review/:token` native review screen, and mobile Free Trials CRM with 1-tap WhatsApp & Zoom launch for Sales/CS/Teachers/Admins.

### Module M18: Real-Time Notifications, Reminder Engine & Enterprise Admin Governance
- **Purpose & Description:** Real-time user notification inbox, user reminder preferences (`24h` & `1h` custom lead minutes + muted categories), admin broadcast & reminder sweep controls, executive analytics overview, dynamic RBAC matrix, languages, settings/CMS, and system/security audit logs.
- **Target Roles:** All authenticated roles (inbox & preferences); `ADMIN` & `SUPER_ADMIN` (governance, analytics, broadcasts, logs).
- **Backend & DB Dependencies:** `notifications`, `analytics`, `roles`, `languages`, `settings`, `system-logs`, `users` modules; `Notification`, `UserNotificationPreference`, `AuditLog`, `SystemLog`, `SystemSetting`, `RoleDefinition`, `Permission`.
- **API Endpoints:** 11 `/api/v1/notifications/*`, `PUT /api/v1/users/:id/notification-preferences`, `GET /api/v1/analytics/overview`, 5 `/api/v1/roles/*`, 5 `/api/v1/languages/*`, 12 `/api/v1/settings/*`, 7 `/api/v1/system-logs/*`.
- **Mobile Requirements:** Unified Push (FCM/APNs) + Foreground SSE (`Authorization: Bearer` header) + Local Scheduled Lesson Reminders (`flutter_local_notifications`), swipe-to-read/delete notification center, Notification Preferences screen, and focused Admin Mobile Command screens (KPIs, Broadcasts, Payment Approvals, User/Family Lookup, Critical Logs) while keeping bulk multi-column CMS/RBAC/Exam authoring desktop-primary.

---

## 2. Master Feature Compatibility Matrix (All 68 Platform Features)

| ID | Feature Name | Roles | Primary Classification | Secondary Tags | Backend / Mobile Action Required |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **F01** | Dynamic Landing Hero, Stats & FAQ Showcase | Guest, All | **[1]** | — | Consume `GET /settings/landing-page` in mobile Explore/Welcome hub. |
| **F02** | Interactive Trilingual Audio Soundboard | Guest, All | **[3]** | **[5]** | Replace browser `speechSynthesis` with native `flutter_tts` (`he-IL`, `en-US`, `ar-SA`). |
| **F03** | Public Packages & Currency (`USD`/`ILS`) Catalog | Guest, Student, Sales | **[1]** | — | Consume `GET /packages` & `GET /settings/currency`. |
| **F04** | Teacher Introductory Video Reels | Guest, Student | **[1]** | **[5]** | Native `video_player` / `chewie` modal playback from `GET /settings/teacher-videos`. |
| **F05** | Email/Password Login & 5-Attempt Lockout Timer | All | **[1]** | — | Consume `POST /auth/login`; render live `429` `retryAfterSeconds` countdown. |
| **F06** | Silent JWT Refresh Rotation & Session Persistence | All | **[2]** | **[5]** | Store in `flutter_secure_storage`; serialize refreshes via `QueuedInterceptorsWrapper`; fix 60s `oldToken` grace return. |
| **F07** | Mandatory First-Login Password Change (`mustChangePw`) | All | **[1]** | — | Route guard redirects `user.mustChangePw == true` to `ForceChangePasswordScreen` (`POST /auth/change-password`). |
| **F08** | Biometric Quick Unlock (Face ID / Touch ID / Fingerprint) | All | **[5]** | — | Optional local biometric gate (`local_auth`) unlocking Keychain/Keystore session. |
| **F09** | Self-Service Account Deletion Request (Store Policy) | All | **[4]** | — | **New additive endpoint** `DELETE /api/v1/auth/me` (Apple Guideline 5.1.1(v) & Google Play compliance). |
| **F10** | Profile Name, Trilingual Locale (`en`/`he`/`ar`) & Dark Mode | All | **[1]** | — | Consume `PATCH /auth/profile`; instant RTL/LTR & theme switch in Riverpod. |
| **F11** | Custom Profile Avatar Capture & WebP Upload | All | **[2]** | **[5]** | Native `image_picker` + WebP compression → `PATCH /auth/profile`; `EngrewAdaptiveImage` for Base64/URL rendering. |
| **F12** | Family Parent–Child Instant Profile Switcher | Student (Family) | **[2]** | — | Fix `POST /students/family/switch/:targetUserId` to also issue `refreshToken`. |
| **F13** | Multi-Language Learning Track Switcher (`EN` + `HE`) | Student | **[1]** | — | Read `student.learningTracks` from `GET /students/:id`; filter Shorts & Games. |
| **F14** | Student Dashboard Overview (Balances, Next Lesson, HW, XP) | Student | **[2]** | — | Consume `GET /students/:userId/dashboard` (never pass `'me'`!). |
| **F15** | Live Lesson Countdown Island & 1-Tap Zoom Classroom Launch | Student, Teacher | **[1]** | **[5]** | Launch Zoom app via `url_launcher` (`zoomus://` / `https://zoom.us/...`); optional iOS Live Activity. |
| **F16** | Native Device Calendar Sync (EventKit / Android Calendar / `.ics`) | Student, Teacher | **[3]** | **[5]** | Replace browser `.ics` blob download with native `add_2_calendar` / `.ics` share sheet. |
| **F17** | 1-Time Flexible Lesson Booking (`25m` / `40m` / `55m`) | Student, CS, Sales, Admin | **[1]** | — | Consume `GET /teachers` + `POST /lessons` anchored strictly to `Asia/Jerusalem`. |
| **F18** | 4-Week Fixed Regular Weekly Schedule Booking (`1–4 slots/wk`) | Student, CS, Admin | **[1]** | — | Consume `POST /lessons/regular` with package-tier weekly slot cap validation. |
| **F19** | Zero-Charge Lesson Rescheduling | Student, CS, Admin | **[1]** | — | Consume `GET /teachers/:id/slots` + `POST /lessons/:id/reschedule`. |
| **F20** | Lesson Cancellation with Atomic Quota Refund | Student, Teacher, CS, Admin | **[1]** | — | Consume `DELETE /lessons/:id`. |
| **F21** | Promotional Coupon Code Validation | Student | **[1]** | — | Consume `POST /packages/validate-coupon` with celebratory haptic/confetti feedback. |
| **F22** | Unified Session Balance Ledger & Itemized History | Student | **[1]** | — | Consume `GET /students/:id/transactions` (offline-readable via Drift). |
| **F23** | Official Digital-Seal Payment & Booking PDF Receipts | Student | **[3]** | **[5]** | Replace browser `iframe.print()` with native Dart `pdf` + `printing` + `share_plus`. |
| **F24** | Structured Lesson Notes Viewer (Nikud, Vocab, Highlights, Audio) | Student, Teacher | **[3]** | **[5]** | Parse `Lesson.teacherNotes` JSON; play audio clips via `just_audio`; `flutter_tts` on vocab; Drift offline cache. |
| **F25** | Categorized Recorded Sessions Library (Drive / YouTube / MP4) | Student, Teacher | **[3]** | **[5]** | Consume `GET /recorded-sessions`; render via `EngrewAdaptiveVideoPlayer` (native MP4 + pooled `InAppWebView`). |
| **F26** | Interactive Reading-Comprehension Homework Solver | Student | **[1]** | — | Consume `GET /homework/:id/solve` & `POST /homework/:id/submit-interactive`. |
| **F27** | Legacy Attachment/Text Homework View & Note Submission | Student | **[1]** | **[5]** | View Drive PDF/doc attachment in `InAppWebView` + submit `PATCH /homework/:id/submit`. |
| **F28** | Learn in Shorts (9:16 Vertical Practice Video Feed) | Student, Teacher | **[3]** | **[5]** | Consume `GET /shorts`, `POST /shorts/:id/interact`, `POST /shorts/:id/view` in native vertical `PageView`. |
| **F29** | 3D Alef-Bet Audio Flashcards & Pronunciation Drills | Student, Teacher | **[3]** | **[5]** | Native 3D `Matrix4` card flip + `flutter_tts` (`he-IL`) + `POST /games/:id/play`. |
| **F30** | Vocabulary Matching Pairs Game | Student, Teacher | **[1]** | **[5]** | Native 2-column animated grid + haptics + `POST /games/:id/play`. |
| **F31** | Timed / Multiple-Choice Vocabulary Quiz (with Anti-Leak Mask) | Student, Teacher | **[1]** | **[5]** | Native quiz runner preserving Hebrew prompt anti-leak logic + `POST /games/:id/play`. |
| **F32** | Sentence Builder Word-Chip Assembly Game | Student | **[3]** | **[5]** | Native animated chip pool + `flutter_tts` sentence playback + `POST /games/:id/play`. |
| **F33** | Hebrew Word Scramble Spelling Game | Student | **[3]** | **[5]** | Native letter-slot spelling tiles + phonetic clue + `flutter_tts` + `POST /games/:id/play`. |
| **F34** | 45-Second Speed Round Sprint (2x/3x Combo Multipliers) | Student | **[1]** | **[5]** | Native high-FPS ticker timer + combo haptics + `POST /games/:id/play`. |
| **F35** | XP Leaderboard (`Weekly`, `Monthly`, `All-Time`, Level Filter) | Student, All | **[2]** | — | Consume `GET /games/leaderboard`; optimize Base64 avatar decoding in scrolling list. |
| **F36** | Gamification Cosmetics Store (Browse, Redeem, Equip, History) | Student | **[1]** | — | Consume `/store/items`, `/store/my-coins`, `/store/my-inventory`, `/store/redeem`, `/store/equip`. |
| **F37** | Animated Avatar Frames (15 Presets) & Nicknames (13 Presets) | All | **[3]** | — | Re-implement CSS conic gradients/glows/shimmers via Flutter `CustomPainter` & `ShaderMask`. |
| **F38** | Unlocked Level Progression Exam Runner (Single-Attempt) | Student | **[2]** | — | Wrap `level-exams.controller.ts` in `try/catch`; consume `/level-exams/my-exams` & `/:id/submit`. |
| **F39** | 8-Week Student Progress Analytics & Level Roadmap | Student | **[1]** | — | Consume `GET /students/:id/progress`; render native `fl_chart` area/bar charts. |
| **F40** | Official Completion Certificates Viewer & PDF Export | Student | **[3]** | **[5]** | Consume `GET/POST /students/:id/certificates`; export vector PDF via `pdf` + `share_plus`. |
| **F41** | Post-Lesson 3-Axis Feedback Rating | Student | **[1]** | — | Consume `POST /feedback/lesson/:lessonId`. |
| **F42** | Teacher Survey Rating (with 7-Day Edit Window Lock) | Student | **[1]** | — | Consume `POST /feedback/survey/:teacherId` respecting `editLockedAt`. |
| **F43** | Public Tokenized Review Invitation Form (`/review/:token`) | Public, Student | **[2]** | **[5]** | Wrap `review-links.controller.ts` in `try/catch`; handle Universal Link `/review/:token`. |
| **F44** | Public Adaptive CEFR Placement Assessment + PDF Certificate | Guest, All | **[3]** | **[5]** | Native guest exam runner (`/placement-test/*`) + native PDF certificate + WhatsApp share. |
| **F45** | Foreground Real-Time Notification Inbox & Sound Chime | All | **[2]** | **[5]** | Connect `Dio` SSE stream with `Authorization: Bearer` header (drop `?token=` query leak!) + `just_audio` chime. |
| **F46** | Background Push Notifications (FCM / APNs) & Local Reminders | All | **[4]** | **[5]** | **New additive `UserDeviceToken` table & endpoints** + `firebase_messaging` + `flutter_local_notifications` 24h/1h alarms + route all 6 direct `prisma.notification.create` calls through `notificationService`. |
| **F47** | User Notification Preferences (`24h`/`1h` Timing & Muted Categories) | All | **[1]** | — | Consume `PUT /users/me/notification-preferences`. |
| **F48** | Teacher 45-Day Availability Slot Matrix (Single, Batch, Copy, Clear) | Teacher, Admin | **[1]** | — | Consume `/teachers/:id/calendar` & `/teachers/:id/slots/*` in mobile day-strip + period pills. |
| **F49** | Teacher Default Zoom Link Configuration & Retroactive Slot Sync | Teacher | **[1]** | — | Consume `PATCH /teachers/:id/zoom-link`. |
| **F50** | Teacher Quick Attendance Marker & Post-Lesson Game Unlocker | Teacher | **[1]** | — | Consume `PUT /lessons/:id/attendance`, `POST /lessons/:id/complete`, `POST /games/:id/unlock`. |
| **F51** | Teacher Structured Notes Editor with Hebrew + Nikud Keyboard | Teacher | **[3]** | — | Native Flutter editor sheet with custom collapsible Hebrew + 14-Nikud input toolbar (`PATCH /lessons/:id`). |
| **F52** | Teacher My Students Roster, Progress & Level Exam Unlock | Teacher | **[2]** | — | Consume `GET /teachers/:id/students` & `POST /level-exams/:examId/open/:studentId` (add controller `try/catch`). |
| **F53** | Teacher Homework Catalog Assignment & Submission Grading | Teacher | **[2]** | — | Seed `homework:view_bank` & `homework:assign` for `TEACHER`; consume `/homework/catalog`, `/assign-template`, `/:id/review`. |
| **F54** | Teacher Recorded Sessions Publisher & Manager | Teacher, Admin | **[1]** | — | Consume `GET/POST/PATCH/DELETE /recorded-sessions`. |
| **F55** | Teacher Custom Interactive Game Builder (`FLASHCARD`/`MATCHING`/`QUIZ`) | Teacher, Admin | **[1]** | — | Mobile-adapted card/pair/question form builder + live in-app preview (`POST/PUT/DELETE /games`). |
| **F56** | Sales Student Onboarding + Camera Payment Proof Submission | Sales, Admin | **[2]** | **[5]** | Native `image_picker` camera/gallery + WebP compress → `POST /users` & `POST /payments` (seed `users:edit` if needed). |
| **F57** | Free Trials CRM Pipeline, WhatsApp Outreach & 1-Click Conversion | Sales, CS, Teacher, Admin | **[2]** | **[5]** | Seed `free_trials:*` permissions; consume `/free-trials/*` + 1-tap `url_launcher` WhatsApp & Zoom. |
| **F58** | CS Student Balance Lookup, Expiring Alerts & Assisted Booking | CS, Admin | **[1]** | — | Mobile CS workspace consuming `/users`, `/lessons`, `/teachers`, `/feedback/surveys`. |
| **F59** | Admin Executive KPIs, Revenue MTD & Low-Quota Alerts | Admin, Super Admin | **[1]** | — | Consume `GET /analytics/overview` in mobile executive cards & `fl_chart` trends. |
| **F60** | Admin Payment Proof Review Queue (Approve / Reject WebP) | Admin, Super Admin | **[1]** | — | Swipe/tap payment approval cards with pinch-to-zoom WebP receipt inspector (`POST /payments/:id/approve|reject`). |
| **F61** | Admin Users & Family CRM, Track Editor & Gift Bonus Credits | Admin, Super Admin | **[2]** | — | Mobile searchable CRM cards + bottom sheets (`/users/*`, `/packages/grant-credits`); add server pagination for >250 users. |
| **F62** | Admin Placement Submissions Triage (Allow Retake / Convert) | Admin, Sales, CS | **[2]** | — | Seed `placement_test:*` permissions; mobile submission triage cards (`/placement-test/submissions/*`). |
| **F63** | Admin Notification Broadcasts & Manual Reminder Engine Trigger | Admin, Super Admin | **[1]** | — | Consume `POST /notifications/broadcast`, `POST /notifications/reminders/trigger-check`, `GET /notifications/admin/stats`. |
| **F64** | Admin Store Item Toggle, Coin Grant/Deduct & Tx Audit | Admin, CS | **[1]** | — | Mobile coin grant/deduct & transaction audit (`/store/grant-coins`, `/store/transactions`) + item active toggle; full studio CSS token authoring stays desktop-first. |
| **F65** | Admin System Health Telemetry & Critical Security Log Stream | Super Admin, Admin | **[1]** | — | Paginated mobile log inspector (`GET /system-logs/stats`, `GET /system-logs`, `POST /system-logs/maintenance`). |
| **F66** | Admin Multi-Column 58×N RBAC Checkbox Matrix Editor | Super Admin, Admin | **[6]** | **[2]** | **Desktop-Primary Justification:** A 74-permission × N-role 2D matrix is ergonomically hazardous on 6" screens (accidental production privilege revocation). Mobile provides a **safe role-detail accordion & read/toggle view** with confirmation guards, while bulk matrix editing remains desktop-recommended. |
| **F67** | Admin Bulk Question Authoring (Homework Bank / Level Exams / Placement Questions) | Admin, Super Admin | **[6]** | **[1]** | **Desktop-Primary Justification:** Authoring 36-question trilingual exams and long reading passages is a keyboard-intensive authoring workflow. Mobile supports **browsing, previewing, activating/deactivating, resetting attempts, and assigning**, while heavy multi-locale authoring remains desktop-optimized. |
| **F68** | Admin Full Landing Page CMS JSON & Bulk CSV Exports | Admin, Super Admin | **[6]** | **[5]** | **Desktop-Primary Justification:** Editing 20+ trilingual landing page hero/feature/testimonial copy blocks is web-CMS specific (affects website landing page). Mobile provides **Quick Announcement Banner & Currency/Pricing toggles** (`/settings/currency`, `/settings/session-pricing`) and shares CSV exports via native OS Share Sheet when requested. |
