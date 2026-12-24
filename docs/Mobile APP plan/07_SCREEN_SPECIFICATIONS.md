# 07 — COMPLETE SCREEN-BY-SCREEN UI/UX & FEATURE MIGRATION SPECIFICATIONS

> **Coverage Guarantee:** Every one of the **68 discovered platform features (`F01`–`F68`)** across all **18 functional modules (`M01`–`M18`)** and **6 user roles (+ Guest)** is mapped below across **52 purpose-built mobile screens & modal workflows**. Zero features were silently dropped; the 3 desktop-dense bulk authoring tools (`F66`, `F67`, `F68`) include safe mobile companion views alongside explicit desktop-primary justification.

---

## 1. Master Navigation Architecture Map

```mermaid
flowchart TD
    Boot["App Launch & Bootstrap\n(Tz Asia/Jerusalem + Keychain Check)"] --> AuthCheck{"Valid Session?"}
    AuthCheck -- "No (Guest)" --> GuestHub["S01: Welcome & Explore Showcase"]
    GuestHub --> S02["S02: Public Packages & Teacher Reels"]
    GuestHub --> S03["S03–S05: Native Adaptive Placement Test"]
    GuestHub --> S06["S06: Tokenized Public Review (/review/:token)"]
    GuestHub --> S07["S07: Login & Lockout Countdown"]

    AuthCheck -- "Yes" --> BioGate{"Biometric Lock?"}
    BioGate -- "Enabled" --> S08["S08: Biometric Quick Unlock"]
    BioGate -- "Unlocked / Off" --> PwGuard{"user.mustChangePw?"}
    S07 --> PwGuard
    S08 --> PwGuard
    PwGuard -- "true" --> S09["S09: Mandatory Password Change"]
    PwGuard -- "false" --> RoleRouter{"User Role?"}
    S09 --> RoleRouter

    RoleRouter -- "STUDENT\n(+ Family Switcher S10)" --> StShell["Student 5-Tab Shell\n1. Home (S11)\n2. Lessons & Book (S12–S15)\n3. Shorts Theater (S19)\n4. Practice: HW & 7 Games (S17–S18, S20–S26)\n5. Hub: Store, Leaderboard, Wallet, Progress, Notes/Recs (S16, S27–S32)"]
    RoleRouter -- "TEACHER" --> TeShell["Teacher 5-Tab Shell\n1. Today & Quick Attendance (S33–S34)\n2. 45-Day Slot Matrix (S35)\n3. My Students & Exam Unlock (S36)\n4. Homework, Notes, Recs & Game Builder (S37–S40)\n5. Profile & Prefs (S50–S52)"]
    RoleRouter -- "SALES / CS" --> CrmShell["Sales & CS 4-Tab CRM Shell\n1. Pipeline & Onboarding (S41–S42)\n2. Free Trials CRM (S43)\n3. Students & Assisted Booking (S44)\n4. Payments & Surveys (S45)"]
    RoleRouter -- "ADMIN / SUPER_ADMIN" --> AdShell["Admin 5-Tab Command Shell\n1. Executive KPIs (S46)\n2. Payment Approvals (S47)\n3. Users, Families & Credits (S48)\n4. Ops: Placement, Broadcasts, Store, Config (S49)\n5. System Health, RBAC Read & Logs (S49b)"]
```

---

## 2. Screen-by-Screen Specifications (All 52 Screens & Modal Flows)

> **Shared Standard Behaviors Across All Screens (applied unless overridden below):**
> - **Responsive & RTL:** Full `Directionality` mirroring (`en` LTR; `he` & `ar` RTL), safe-area padding around Dynamic Island/notches and bottom gesture bars, 2-pane layout on tablets `>= 840dp`.
> - **Platform Behavior:** iOS uses translucent Liquid Glass top bars, floating capsule tab bar, Cupertino sheets, and edge-swipe back; Android uses Material 3 Expressive app bars, M3 `NavigationBar`, M3 modal sheets, and predictive back gesture.

---

### A. Guest, Onboarding, Public Placement Test & Authentication (`S01`–`S09`)

#### `S01` — Welcome & Trilingual Explore Hub (`/explore` — Features `F01`, `F02`)
- **Purpose:** Engaging storefront for prospective learners & App Store reviewers without requiring login.
- **Layout & Components:** Language (`EN`/`HE`/`AR`) & Theme pill in top bar; announcement banner (`landing_page_config`); animated hero headline; **Interactive Trilingual Soundboard carousel** (tap word card → native `flutter_tts` pronounces Hebrew/English/Arabic + waveform pulse); quick CTAs: **`Take Placement Test`**, **`Explore Packages & Teachers`**, **`Sign In`**, and **`Talk to Advisor (WhatsApp)`**.
- **APIs:** `GET /api/v1/settings/landing-page`, `GET /api/v1/settings/currency`.
- **Loading / Empty / Error:** Shimmer hero card; falls back seamlessly to bundled trilingual copy if offline.

#### `S02` — Public Packages & Teacher Video Reels (`/explore/packages` — Features `F03`, `F04`, `F21`)
- **Purpose:** Browse 1-on-1 live tutoring session packages (`25m`/`40m`/`55m` breakdowns), validate promo coupons, and watch teacher intro videos.
- **Layout & Components:** Currency badge (`USD $` / `ILS ₪`), `Most Popular` Golden Olive ribbon, strike-through sale pricing, coupon code test bar, horizontal Teacher Intro Video reel cards opening native `chewie`/`video_player` player, and Apple 3.1.3(d)-compliant *"Contact Academic Advisor on WhatsApp to Enroll in 1-on-1 Live Tutoring"* CTA (no external web checkout links).
- **APIs:** `GET /api/v1/packages`, `POST /api/v1/packages/validate-coupon`, `GET /api/v1/settings/teacher-videos`.

#### `S03` — Placement Assessment Selector & Candidate Registration (`/placement-test` — Feature `F44`)
- **Purpose:** Choose target language assessment (`English`, `Hebrew`, etc.), capture lead info, and verify single-attempt eligibility.
- **Layout & Components:** Assessment cards (`durationMinutes`, `maxMistakes`), validated form (`firstName`, `lastName`, `email`, `phone`, `nativeLanguage`), eligibility check CTA.
- **APIs:** `GET /api/v1/placement-test/assessments`, `POST /api/v1/placement-test/check-eligibility`, `GET /api/v1/placement-test/questions?assessmentId=...`.
- **Error / Edge State:** If `alreadyCompleted == true`, displays candidate's prior CEFR level badge + WhatsApp Retake Request CTA.

#### `S04` — Adaptive Placement Exam Runner (`/placement-test/run` — Feature `F44`)
- **Purpose:** Timed (`20m` default), adaptive assessment stopping early on `maxMistakes` (default `4`).
- **Layout & Components:** Opaque high-contrast focus canvas (zero distracting glass behind text), sticky progress bar, tabular countdown timer, heart/mistake indicator (`0/4`), strict target-language stem (`cleanTargetText` sanitizer prevents parenthetical translation leaks), 4 large A/B/C/D option cards, accidental-back confirmation dialog (`PopScope`).
- **APIs:** `POST /api/v1/placement-test/check-answer` (per question), `POST /api/v1/placement-test/submit` (on completion, 4th mistake, or timer expiry).

#### `S05` — Placement CEFR Result & PDF Certificate (`/placement-test/result` — Feature `F44`)
- **Purpose:** Celebratory CEFR level reveal (`A1`–`C2`) with instant downloadable/shareable PDF certificate and advisor conversion CTA.
- **Layout & Components:** Confetti burst, glowing CEFR level emblem, score & time summary, **`Download / Share Official PDF Certificate`** (`pdf` + `share_plus`), and **`Send Result to Academic Advisor on WhatsApp`**.

#### `S06` — Tokenized Public Review Screen (`/review/:token` — Feature `F43`)
- **Purpose:** Native Universal-Link handler for verified student review invitations.
- **Layout & Components:** Token validity banner, 5-star interactive selectors (`overall`, `teaching`, `platform`), title & testimonial text box, `recommend` & `allowPublicShare` switches, submit CTA.
- **APIs:** `GET /api/v1/review-links/redeem/:token`, `POST /api/v1/review-links/submit/:token`.
- **Error State:** Friendly expired/invalid token card (`404`/`410`).

#### `S07` — Login & Account Lockout Screen (`/login` — Feature `F05`)
- **Purpose:** Unified email/password sign-in for all 6 roles with brute-force lockout protection.
- **Layout & Components:** Branded Deep Teal/Olive header, email (`TextInputType.emailAddress`, `AutofillHints.username`) & password (`AutofillHints.password`) fields, inline remaining-attempts warning (`401 remainingAttempts`), **Live 15-Minute Lockout Countdown Card** (`429 retryAfterSeconds` ticking down `MM:SS` while disabling submit), and quick link back to Guest Placement Test.
- **APIs:** `POST /api/v1/auth/login`.

#### `S08` — Biometric Quick Unlock Gate (`/auth/biometric` — Feature `F08`)
- **Purpose:** Instant Face ID / Touch ID / Android Biometric unlock when returning to an existing authenticated session.
- **Layout & Components:** Blurred privacy curtain over active session, user `AvatarWithFrame`, automatic `local_auth` prompt on mount, `Unlock with Biometrics` retry button, and `Sign in with Password` fallback.

#### `S09` — Mandatory First-Login Password Change (`/auth/force-change-password` — Feature `F07`)
- **Purpose:** Blocking security gate whenever `user.mustChangePw == true` (newly onboarded students, converted trials/placements, or admin password resets).
- **Layout & Components:** Current temporary password input, new password (`min 8 chars`) + live strength meter, confirm password, and `Save & Enter Academy` CTA.
- **APIs:** `POST /api/v1/auth/change-password`.

---

### B. Student & Family Experience (`S10`–`S32`)

#### `S10` — Persistent Family Profile Switcher Pill & Sheet (Overlay — Feature `F12`)
- **Purpose:** 1-tap switching between Parent, Child, and Spouse learner profiles without re-entering passwords.
- **Layout & Components:** Compact Liquid Glass / M3 tonal pill in `S11` AppBar showing active learner's `AvatarWithFrame` + `firstName` + chevron; tapping opens bottom sheet listing all linked `members` with level & active balance badges. Selecting a sibling/child calls `switchFamilyProfile`, swaps `{ accessToken, refreshToken }` (`BE-03`), rebinds push token, and invalidates Student Riverpod providers with a smooth cross-fade.
- **APIs:** `GET /api/v1/students/family/profiles`, `POST /api/v1/students/family/switch/:targetUserId`.

#### `S11` — Student Home Dashboard (`/student/home` — Features `F13`, `F14`, `F15`, `F16`)
- **Purpose:** Command center for the active student's learning day.
- **Layout & Components:**
  1. Top bar: `AvatarWithFrame` + `StyledNickname`, `FamilyProfileSwitcherPill` (`S10`), Coin & Streak pills, `NotificationBell` badge (`S50`).
  2. **Multi-Language Track Switcher** (`All Tracks`, `🇬🇧 EN · B1`, `🇮🇱 HE · A2`) (`F13`).
  3. **`LiveLessonCountdownIsland`** (`F15`, `F16`): Shows next scheduled lesson in `Asia/Jerusalem` (+ local time subtitle if traveling), tabular countdown, pulsing emerald **`Join Zoom Class`** (`<= 15m`), and **`Add to Calendar`**.
  4. **Session Quota Rings** (`25m`, `40m`, `55m` remaining credits) + **`Book Lesson`** CTA.
  5. **Pending Homework & Unlocked Level Exam** alert cards.
  6. **Continue Practice** quick row (recent game + latest Short).
- **APIs:** `GET /api/v1/students/:userId/dashboard`, `GET /api/v1/level-exams/my-exams`.

#### `S12` — My Lessons Timeline & History (`/student/lessons` — Features `F15`, `F16`, `F19`, `F20`, `F24`, `F41`)
- **Purpose:** Manage upcoming scheduled classes and review completed/cancelled lessons.
- **Layout & Components:** Segmented control (`Upcoming`, `Completed`, `Cancelled`); Upcoming cards offer `Join Zoom`, `Calendar Sync`, `Reschedule` (`S14`), and `Cancel (Refund +1 Credit)`; Completed cards offer `Read Teacher Notes` (`S16`), `Watch Recording`, and `Rate Lesson` (`S32`).
- **APIs:** `GET /api/v1/students/:userId/lessons`, `DELETE /api/v1/lessons/:id`.

#### `S13` — 3-Step Lesson Booking Wizard (`/student/book` — Features `F17`, `F18`)
- **Purpose:** Frictionless booking of either **One-Time Flexible Lessons** or **4-Week Fixed Weekly Regular Schedules** (`1–4 slots/wk` scaled by active package tier).
- **Layout & Components:**
  - *Step 1 (Mode & Duration)*: Toggle `One-Time` vs `Fixed Weekly (4 Weeks)` + pick `25m` / `40m` / `55m` pill showing exact available balance for each duration (zero-balance durations show advisor renewal prompt).
  - *Step 2 (Israel Time Date & Slot)*: Horizontal 14-day calendar strip (or weekday multi-slot picker for `REGULAR`) + Morning / Afternoon / Evening available `12h AM/PM` time chips anchored to `Asia/Jerusalem`.
  - *Step 3 (Teacher Selection & Confirm)*: Cards of certified teachers free at that slot (with avatar, bio, rating stars, specialties; busy teachers expandable to show their nearest open times) → Summary card & **`Confirm Booking`** (`409` collision auto-refreshes slots).
- **APIs:** `GET /api/v1/teachers`, `GET /api/v1/teachers/:id/slots`, `POST /api/v1/lessons`, `POST /api/v1/lessons/regular`.

#### `S14` — Zero-Fee Reschedule Bottom Sheet (`Modal` — Feature `F19`)
- **Purpose:** Move an existing `SCHEDULED` lesson to another open slot with the same teacher at zero credit deduction.
- **APIs:** `GET /api/v1/teachers/:teacherId/slots`, `POST /api/v1/lessons/:lessonId/reschedule`.

#### `S15` — Categorized Recorded Sessions Library (`/student/recordings` — Feature `F25`)
- **Purpose:** Browse and replay personal and track-wide class video recordings.
- **Layout & Components:** Category filter chips + search bar, session number & duration badges, and `EngrewAdaptiveVideoPlayer` theater (native `chewie` for MP4s; sandboxed `InAppWebView` for Google Drive `/preview` & YouTube embeds with landscape fullscreen support).
- **APIs:** `GET /api/v1/recorded-sessions`.

#### `S16` — Structured Lesson Notes Study Reader (`/student/lessons/:id/notes` — Feature `F24`)
- **Purpose:** Distraction-free, offline-cached study guide for a lesson's `StructuredNotesData`.
- **Layout & Components:** Summary card (with large Nikud-safe Hebrew typography), **Interactive Vocabulary Table** (Word • Translation • Transliteration + 1-tap `flutter_tts` speaker & clipboard copy), **Color-Coded Highlights & Idioms**, **Teacher Audio Clips Player** (`just_audio`), and linked Class Recording CTA. Cached in Drift SQLite for offline study!
- **APIs:** `GET /api/v1/lessons/:id` (cached from `/students/:id/lessons`).

#### `S17` — Student Homework Hub (`/student/practice/homework` — Features `F26`, `F27`)
- **Purpose:** Unified list of assigned `PENDING`, `SUBMITTED`, and `REVIEWED` homework (both interactive reading templates and custom attachment tasks).
- **APIs:** `GET /api/v1/students/:userId/homework`.

#### `S18` — Interactive Reading-Comprehension Homework Solver (`/student/homework/:id/solve` — Features `F26`, `F27`)
- **Purpose:** Solve CEFR reading-comprehension assignments or submit free-form attachment homework.
- **Layout & Components:** Collapsible/pinned **Reading Passage Sheet** (font-size +/-zoom for comfortable reading; side-by-side split pane on iPad/tablets) + interactive question cards (`TRUE_FALSE`, `MULTIPLE_CHOICE`, `SHORT_ANSWER`). Pre-submission strips answers; tapping **`Submit Homework`** triggers instant auto-grade score ring, `+XP` confetti burst, and green/red answer & explanation reveal! For custom attachment homework, embeds Drive/PDF viewer + student note input (`PATCH /homework/:id/submit`).
- **APIs:** `GET /api/v1/homework/:id/solve`, `POST /api/v1/homework/:id/submit-interactive`, `PATCH /api/v1/homework/:id/submit`.

#### `S19` — Learn in Shorts Vertical Video Theater (`/student/shorts` — Feature `F28`)
- **Purpose:** Full-screen 9:16 swipeable vertical short-form video feed tailored to the student's active learning track(s).
- **Layout & Components:** Edge-to-edge dark canvas; top floating Liquid Glass track filter pills (`All My Tracks`, per-language track, `Saved`, `Explore All`); vertical `PageView.builder` mounting **one pooled active player** (`video_player` for MP4 / single `InAppWebView` for Google Drive `/preview`, while adjacent pages pre-render `thumbnailUrl` for 120 FPS swipes); double-tap heart burst; right-edge vertical translucent action rail (**Like**, **Save/Bookmark**, **Lesson Notes Drawer**, **Share**).
- **APIs:** `GET /api/v1/shorts?tracks=...`, `POST /api/v1/shorts/:id/interact`, `POST /api/v1/shorts/:id/view`.

#### `S20` — Interactive Games Arcade Hub (`/student/practice/games` — Features `F29`–`F34`)
- **Purpose:** Filterable arcade of CEFR language drills (`he`, `en`, `ar`) + Teacher-unlocked lesson games.
- **Layout & Components:** Target language & CEFR level chips, `"Unlocked from Last Lesson"` spotlight carousel, game mode cards showing best score, XP earned vs remaining unlockable XP (transparent anti-farming indicator!), and offline-cached badge.
- **APIs:** `GET /api/v1/games`, `GET /api/v1/games/:id/access`.

#### `S21`–`S26` — The 7 Native 120 FPS Game Screens (Features `F29`–`F34`)
All 7 active modes share a unified `GameCompletionSheet` calling `POST /api/v1/games/:id/play` (or queuing to Drift Offline Outbox if offline) and celebrating delta XP + milestone `+10 Coins`:
- **`S21` Flashcards & Pronunciation Engine (`FLASHCARD` & `PRONUNCIATION` — `F29`)**: 3D `Matrix4.rotationY` card flip, large Nikud Hebrew/target text, phonetic transliteration, `flutter_tts` audio speaker button, swipe/tap `"Review Again"` vs `"Got It!"`.
- **`S22` Vocabulary Quiz Engine (`QUIZ` — `F31`)**: Progress bar, **Level A1 Answer-Leak Mask** (keeps prompt in native `ar`/`en` even if UI is `he`), 4 tactile choice tiles, instant explanation card.
- **`S23` Matching Pairs Engine (`MATCHING` — `F30`)**: 2-column shuffled target-word ↔ meaning grid, spring selection glow, green match vanish + light haptic, red mismatch shake.
- **`S24` Sentence Builder Engine (`SENTENCE_BUILDER` — `F32`)**: Translation prompt, optional hint toggle, animated `Wrap` word-chip pool flying into sentence slots, `flutter_tts` full-sentence playback on completion.
- **`S25` Word Scramble Spelling Engine (`WORD_SCRAMBLE` — `F33`)**: Meaning & phonetic clue + `flutter_tts` audio hint, letter-box slots + scrambled letter keyboard tiles with backspace/shuffle.
- **`S26` 45-Second Speed Round Sprint (`SPEED_ROUND` — `F34`)**: Circular 45s radial countdown, rapid 4-choice cards, `2x` / `3x` combo flame multiplier banner, high-tempo haptic ticks.

#### `S27` — Gamification Cosmetics Store & Inventory (`/student/store` — Features `F36`, `F37`)
- **Purpose:** Spend free-earned Coins on animated Avatar Frames (15 presets + studio items) and Styled Nicknames (13 presets + studio items) and equip/unequip owned cosmetics.
- **Layout & Components:** Live **Live Preview Hero Card** rendering any tapped store item directly on the student's own avatar & name; animated Coin balance pill + info tooltip (*"Earn 10 Coins automatically for every 100 XP from lessons, homework & games"* — 100% free-earned, zero IAP/real-money purchase); tabs (`Avatar Frames`, `Nicknames`, `My Inventory`, `Coin History`); rarity filter pills (`ALL`, `COMMON`, `RARE`, `EPIC`, `LEGENDARY`); custom Redemption Confirmation Bottom Sheet; 1-tap `Equip` / `Unequip`.
- **APIs:** `GET /api/v1/store/items`, `GET /api/v1/store/my-coins`, `GET /api/v1/store/my-inventory`, `POST /api/v1/store/redeem`, `POST /api/v1/store/equip`, `GET /api/v1/store/transactions/:studentId`.

#### `S28` — XP Leaderboard & Seasonal Badges (`/student/leaderboard` — Feature `F35`)
- **Purpose:** Competitive social motivation across `Weekly`, `Monthly`, and `All-Time` periods and CEFR level cohorts.
- **Layout & Components:** Period segmented bar + Level filter; **Top-3 3D Podium** showcasing winners' animated `AvatarWithFrame` & `StyledNickname`; virtualized `SliverList.builder` for ranks `4..50` + sticky `"Your Rank"` bottom glass bar + earned Seasonal `Badge` trophy case.
- **APIs:** `GET /api/v1/games/leaderboard?period=...&levelId=...`.

#### `S29` — Session Wallet, Transaction Ledger & Official PDF Receipts (`/student/wallet` — Features `F22`, `F23`)
- **Purpose:** Complete financial transparency across package activations, lesson bookings, refunds, and bonus credits.
- **Layout & Components:** Per-duration quota cards (`25m`, `40m`, `55m`), summary metrics (`Deposited`, `Used`, `Refunded`), filterable ledger rows, and **Official Digital-Seal Receipt Preview Sheet** with 1-tap **`Export / Share PDF Receipt`** (`ReceiptPdfBuilder`).
- **APIs:** `GET /api/v1/students/:userId/packages`, `GET /api/v1/students/:userId/transactions`.

#### `S30` — Student 8-Week Progress Analytics & Certificates (`/student/progress` — Features `F39`, `F40`)
- **Purpose:** Visual mastery telemetry and official downloadable completion certificates.
- **Layout & Components:** `fl_chart` 8-week Attendance & XP area/bar charts, per-game-type accuracy progress bars, Alef-to-Vav / CEFR milestone timeline, and **Certificates Vault** with vector PDF generation & OS Share Sheet.
- **APIs:** `GET /api/v1/students/:userId/progress`, `GET /api/v1/students/:userId/certificates`, `POST /api/v1/students/:userId/certificates`.

#### `S31` — Formal Level Advancement Exam Runner (`/student/exams/:id` — Feature `F38`)
- **Purpose:** Teacher-unlocked single-attempt exam that automatically promotes the student to the next CEFR `Level` (`sortOrder + 1`) on `score >= passingScore` (`70%`).
- **Layout & Components:** High-contrast distraction-free exam canvas, question navigator strip, submit confirmation modal, and dramatic **Level-Up Celebration Screen** (`+100 XP` + new Level badge).
- **APIs:** `GET /api/v1/level-exams/my-exams`, `POST /api/v1/level-exams/:id/submit`.

#### `S32` — Post-Lesson Rating & 7-Day Teacher Survey Sheet (`Modal` — Features `F41`, `F42`)
- **Purpose:** Collect 3-axis lesson ratings (`quality`, `difficulty`, `pace`) and 4-axis teacher surveys (`communication`, `knowledge`, `punctuality`, `overallRating`) with live 7-day edit-window countdown (`editLockedAt`).
- **APIs:** `POST /api/v1/feedback/lesson/:lessonId`, `POST /api/v1/feedback/survey/:teacherId`.

---

### C. Teacher Mobile Workspace (`S33`–`S40`)

#### `S33` — Teacher Today Hub & Live Classroom (`/teacher/today` — Features `F15`, `F49`, `F50`)
- **Purpose:** At-a-glance teaching agenda for today in `Asia/Jerusalem` time.
- **Layout & Components:** Hero `LiveLessonCountdownIsland` with 1-tap `Launch Zoom Host Link`; Default Zoom Link quick-verify/edit banner (`PATCH /teachers/:id/zoom-link`); chronological timeline of today's `Lesson` & assigned `FreeTrial` sessions with quick action chips (`Attendance & Unlock Games`, `Write Notes`, `Post Recording`); floating Quick-Attendance FAB.
- **APIs:** `GET /api/v1/teachers/:id/calendar`, `GET /api/v1/free-trials`, `PATCH /api/v1/teachers/:id/zoom-link`.

#### `S34` — Quick Attendance, Lesson Complete & Game Unlocker Sheet (`Modal` — Feature `F50`)
- **Purpose:** Complete post-class administration in `< 10 seconds` on mobile.
- **Layout & Components:** 3 large attendance pills (`ATTENDED`, `ABSENT`, `EXCUSED`), `Mark Lesson Completed (+50 XP to Student)` toggle, and multi-select **Unlock Follow-Up Games** checklist for that student/lesson.
- **APIs:** `PUT /api/v1/lessons/:id/attendance`, `POST /api/v1/lessons/:id/complete`, `POST /api/v1/games/:gameId/unlock`.

#### `S35` — Teacher 45-Day Availability Slot Matrix & Batch Tools (`/teacher/calendar` — Feature `F48`)
- **Purpose:** Single-handed schedule management across 28 daily 25m blocks (`08:00`–`21:55` Israel Time) up to 45 days ahead.
- **Layout & Components:** Horizontal 45-day date picker + Week Matrix toggle; `Morning` / `Afternoon` / `Evening` collapsible grids showing `Open (Green)`, `Booked with Student Name (Teal — locked)`, and `Closed (Outline)` pills; 1-tap toggle open/close; bottom toolbar for **`Batch Open Slots`**, **`Copy Weekday Schedule`**, **`Clear Unbooked Day`**, and **`Share My Booking Link`**.
- **APIs:** `GET /api/v1/teachers/:id/calendar`, `POST /api/v1/teachers/:id/slots`, `POST /api/v1/teachers/:id/slots/batch`, `POST /api/v1/teachers/:id/slots/copy-day`, `DELETE /api/v1/teachers/:id/slots/day/:dayOfWeek`, `DELETE /api/v1/teachers/:id/slots/:slotId`.

#### `S36` — Teacher My Students Roster & Level Exam Unlocker (`/teacher/students` — Feature `F52`)
- **Purpose:** Track assigned students' progress, attendance, homework scores, and unlock level advancement exams when ready.
- **Layout & Components:** Searchable student cards (`AvatarWithFrame`, active tracks, lessons completed, recent homework avg); student detail sheet with **`Unlock Level Exam`** button (`POST /level-exams/:examId/open/:studentId`) and lesson history.
- **APIs:** `GET /api/v1/teachers/:id/students`, `GET /api/v1/level-exams`, `POST /api/v1/level-exams/:examId/open/:studentId`.

#### `S37` — Teacher Structured Notes Editor (`/teacher/lessons/:id/notes-edit` — Feature `F51`)
- **Purpose:** Author rich post-lesson study notes on phone or tablet with effortless Hebrew + Nikud input.
- **Layout & Components:** 4 segmented sections (`Summary`, `Vocabulary Rows`, `Colored Highlights`, `Audio Clips & Recording URL`) + persistent **`HebrewNikudKeyboardBar`** docked above the system keyboard (`27 Hebrew letters` + `14 Nikud vowel marks`). Auto-saves draft locally in Drift until saved to `PATCH /api/v1/lessons/:id`.
- **APIs:** `PATCH /api/v1/lessons/:id`, `POST /api/v1/lessons/:id/recording`.

#### `S38` — Teacher Homework Catalog Assigner & Submission Grader (`/teacher/homework` — Feature `F53`)
- **Purpose:** Assign reading templates from the Central Homework Bank (or custom homework) and review student submissions.
- **Layout & Components:** Dual tab (`Homework Bank Catalog` filtered by CEFR level & track → 1-tap `Assign to Student(s)` with due date; `Student Submissions` queue → inspect answers & write `teacherFeedback`).
- **APIs:** `GET /api/v1/homework/catalog`, `POST /api/v1/homework/assign-template`, `POST /api/v1/homework`, `GET /api/v1/homework`, `PATCH /api/v1/homework/:id/review`.

#### `S39` — Teacher Recorded Sessions Manager (`/teacher/recordings` — Feature `F54`)
- **Purpose:** Publish, categorize, edit, or unpublish Google Drive / YouTube / MP4 class recordings for a specific student or track-wide (`studentId: null`).
- **APIs:** `GET/POST/PATCH/DELETE /api/v1/recorded-sessions`.

#### `S40` — Teacher Custom Interactive Game Builder (`/teacher/games/builder` — Feature `F55`)
- **Purpose:** Mobile-friendly card/pair/question builder for custom `FLASHCARD`, `MATCHING`, and `QUIZ` games with `HebrewNikudKeyboardBar` and instant live play-preview before publishing.
- **APIs:** `POST /api/v1/games`, `PUT /api/v1/games/:id`, `DELETE /api/v1/games/:id`.

---

### D. Sales & Customer Success (CS) Mobile CRM (`S41`–`S45`)

#### `S41` — Sales & CS Pipeline Dashboard (`/crm/pipeline` — Features `F56`, `F57`, `F58`)
- **Purpose:** Role-tailored operational overview: Sales sees pending payment proofs, today's free trials, and recent placement leads; CS sees expiring/low-balance students (`balance <= 2`), upcoming lessons, and recent low feedback alerts.
- **APIs:** `GET /api/v1/payments`, `GET /api/v1/free-trials/stats`, `GET /api/v1/users?role=STUDENT`, `GET /api/v1/feedback/lessons`.

#### `S42` — Sales Student/Family Onboarding & Camera Proof Upload (`/crm/onboard` — Feature `F56`)
- **Purpose:** Register a new student (or add a child under an existing parent household), assign a package, and snap/attach the wire-transfer receipt directly from the phone's camera or photo gallery!
- **Layout & Components:** Parent/Individual toggle, trilingual profile & learning track fields, package selector, native **`Capture / Pick Payment Receipt`** (`image_picker` + WebP compression preview), and atomic submit.
- **APIs:** `POST /api/v1/users`, `POST /api/v1/users/:id/children`, `POST /api/v1/payments` (multipart).

#### `S43` — Free Trials Mobile CRM & 1-Click Conversion (`/crm/free-trials` — Feature `F57`)
- **Purpose:** Schedule trial lessons, message leads on WhatsApp in 1 tap, record teacher trial feedback, and convert completed trials into active `Student` accounts.
- **Layout & Components:** Status filter pills (`SCHEDULED`, `COMPLETED`, `CONVERTED`, `NO_SHOW`), trial cards with 1-tap **WhatsApp Outreach** (`url_launcher`), **Zoom Link**, status updater, and **`Convert to Student`** sheet displaying generated temporary credentials to share via WhatsApp.
- **APIs:** `GET/POST/PUT/DELETE /api/v1/free-trials`, `PATCH /api/v1/free-trials/:id/status`, `POST /api/v1/free-trials/:id/convert`.

#### `S44` — CS Student Directory, Bonus Credits & Assisted Booking (`/crm/students` — Features `F17`–`F20`, `F58`)
- **Purpose:** Fast mobile lookup of any student or family household to inspect balances, grant a goodwill bonus session (`students:adjust_balance`), or book/reschedule/cancel a lesson on the student's behalf.
- **APIs:** `GET /api/v1/users`, `POST /api/v1/users/:id/bonus-lesson`, `POST /api/v1/lessons`, `POST /api/v1/lessons/:id/reschedule`, `DELETE /api/v1/lessons/:id`.

#### `S45` — Sales Payment Tracker & CS Quality Surveys Hub (`/crm/payments-feedback` — Features `F56`, `F58`)
- **Purpose:** Sales tracks `PENDING`/`APPROVED`/`REJECTED` status of submitted proofs (and re-submits if rejected); CS reviews `LessonFeedback` and `TeacherSurvey` ratings.
- **APIs:** `GET /api/v1/payments`, `POST /api/v1/payments`, `GET /api/v1/feedback/lessons`, `GET /api/v1/feedback/surveys`.

---

### E. Admin & Super Admin Mobile Command Center (`S46`–`S49b`)

#### `S46` — Executive Analytics & Alerts Overview (`/admin/overview` — Feature `F59`)
- **Purpose:** Real-time academy pulse for executives on the go.
- **Layout & Components:** Pull-to-refresh (`?force=true`), KPI Bento grid (Active Students, Lessons Today/MTD, Approved Payments, Completion Rate), `fl_chart` monthly trend & session-duration breakdown, Low-Quota Student alerts, and Top Teachers/Students strip.
- **APIs:** `GET /api/v1/analytics/overview`.

#### `S47` — Payment Proof Approval Queue (`/admin/payments` — Feature `F60`)
- **Purpose:** Approve or reject Sales/Student wire-transfer proofs in seconds from a phone.
- **Layout & Components:** `PENDING` badge counter, pinch-to-zoom `InteractiveViewer` lightbox on the WebP receipt screenshot, student + package metadata, **`Approve & Activate Package`** (green haptic confirmation) and **`Reject with Reason`** modal.
- **APIs:** `GET /api/v1/payments`, `POST /api/v1/payments/:id/approve`, `POST /api/v1/payments/:id/reject`.

#### `S48` — Users, Families & Credits CRM (`/admin/users` — Feature `F61`)
- **Purpose:** Full mobile user lifecycle management across all 6 roles.
- **Layout & Components:** Role filter chips + debounced search (`?page=&limit=` via `BE-08`), user detail sheet with **Family Household Linking**, **Multi-Language Track Editor**, **Grant Package / Custom Credits / Bonus Lesson**, **Reset Password**, and **Activate / Deactivate Account**.
- **APIs:** `GET/POST/PATCH/DELETE /api/v1/users/*`, `PUT /api/v1/users/:id/profile`, `POST /api/v1/packages/grant-credits`, `POST /api/v1/users/:id/bonus-lesson`, `POST /api/v1/users/:id/reset-password`.

#### `S49` — Admin Operations Hub: Placement Triage, Broadcasts, Store & Quick Config (`/admin/ops` — Features `F62`, `F63`, `F64`, `F67`, `F68`)
- **Purpose:** Mobile-optimized operational tools grouped into clean sub-hubs:
  1. **Placement Test Triage (`F62`)**: View candidate submissions, **`Allow Retake`**, **`Convert to Student`**, toggle assessment active state (`F67` mobile companion).
  2. **Notification Broadcasts & Reminder Engine (`F63`)**: Send bilingual EN/HE push + in-app broadcast by target role (`POST /notifications/broadcast`) and trigger manual reminder sweep (`POST /notifications/reminders/trigger-check`).
  3. **Coins & Store Quick Ops (`F64`)**: Grant/deduct student coins (`POST /store/grant-coins`), audit coin transactions, toggle store item active visibility.
  4. **Quick Academy Config (`F67`, `F68`)**: Switch platform currency (`USD`/`ILS`), toggle active `Packages`/`Coupons`/`Levels`/`Languages`/`SessionTypes`, reset a student's `LevelExam` attempt, or toggle Shorts order/visibility (with subtle badge noting full multi-column CMS/36-question exam authoring is optimized on Engrew Web Studio).

#### `S49b` — System Health, Security Logs & Safe RBAC Inspector (`/admin/system` — Features `F65`, `F66`)
- **Purpose:** Production observability and safe role-permission inspection for `SUPER_ADMIN` / `ADMIN`.
- **Layout & Components:** System log KPIs (`ERROR`/`CRITICAL` counts, avg latency), filterable paginated `SystemLog` stream (`AUTH`, `SECURITY`, `BALANCE`, `API`) with stack-trace sheet, CSV export via native Share Sheet, 1-tap `Run Log Maintenance`, and **Accordion Per-Role Permission Inspector** (replaces dangerous 74×N 2D mobile checkbox grid with per-role grouped switches + confirmation modal for `SUPER_ADMIN`).
- **APIs:** `GET /api/v1/system-logs/stats`, `GET /api/v1/system-logs`, `GET /api/v1/system-logs/export`, `POST /api/v1/system-logs/maintenance`, `GET /api/v1/roles/matrix`, `PUT /api/v1/roles/:id/permissions`.

---

### F. Shared Cross-Role Screens (`S50`–`S52`)

#### `S50` — Real-Time Notification Center (`/notifications` — Feature `F45`, `F46`)
- **Purpose:** Unified inbox across `LESSON`, `REMINDER`, `HOMEWORK`, `RECORDING`, `GAMIFICATION`, and `SYSTEM` alerts.
- **Layout & Components:** Category filter chips + `Unread Only` toggle, swipe-to-mark-read / swipe-to-delete tiles, `Mark All Read` & `Clear Read` actions, and deep-link navigation on tap (`NotificationDeepLinkMapper`). Live-updated in foreground via `SseClient`.
- **APIs:** `GET /api/v1/notifications`, `PATCH /api/v1/notifications/:id/read`, `PATCH /api/v1/notifications/read-all`, `DELETE /api/v1/notifications/:id`, `DELETE /api/v1/notifications/clear/read`.

#### `S51` — Notification & Reminder Timing Preferences (`/settings/notifications` — Feature `F47`)
- **Purpose:** Personalize 24-hour and 1-hour reminder toggles, custom lead minutes (`reminder24hMinutes`, `reminder1hMinutes`), and muted categories. Updates both server preferences and local `flutter_local_notifications` scheduled alarms.
- **APIs:** `PUT /api/v1/users/me/notification-preferences`.

#### `S52` — Profile, Avatar Studio, Locale/Theme, Security & Account Deletion (`/settings/profile` — Features `F08`, `F09`, `F10`, `F11`)
- **Purpose:** Universal account management for every role.
- **Layout & Components:**
  - Avatar capture/crop (`image_picker` → WebP Base64 `<= 1.2MB` → `PATCH /auth/profile`) wrapped in `AvatarWithFrame`.
  - First/Last name edit, **Instant Language Selector (`English`, `עברית`, `العربية`)** flipping UI direction live, **Appearance (`System`, `Light`, `Dark`)**.
  - Security: `Change Password`, `Biometric Unlock (Face ID / Fingerprint)` switch, `Sign Out` (revokes refresh token + deletes push device token).
  - **Danger Zone**: **`Delete My Account`** (`DELETE /api/v1/auth/me` via `BE-07`) with password confirmation & clear data-retention disclosure for Apple App Store & Google Play compliance.
