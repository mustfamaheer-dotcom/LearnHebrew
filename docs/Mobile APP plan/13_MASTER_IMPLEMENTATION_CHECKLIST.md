# 13 — MASTER IMPLEMENTATION CHECKLIST

> **Usage:** Trackable engineering checklist covering all **8 Non-Breaking Backend Readiness Tasks (`BE-01`–`BE-08`)**, **Core Flutter Infrastructure**, **2027 Design System & Cosmetics**, **All 68 Platform Features (`F01`–`F68`) across 52 Screens (`S01`–`S52`)**, **Security & Performance**, **Automated QA**, and **App Store / Google Play Release**.

---

## 1. Non-Breaking Backend & API Readiness (`Phase 3`)
- [ ] **`BE-01` (`P0`)**: Remove hardcoded fallback secrets from `backend/src/config/env.ts` & `render.yaml`; enforce startup env validation; rotate production DB & JWT secrets.
- [ ] **`BE-02` (`P0`)**: Wrap all async handlers in `asyncHandler` across `level-exams`, `roles`, `review-links`, `levels`, `languages`, `session-types`, and `point-rules` controllers.
- [ ] **`BE-03` (`P0`)**: Issue & persist a dedicated 7-day `RefreshToken` inside `switchFamilyProfile` (`users.service.ts`) returning `{ token, refreshToken, user }`.
- [ ] **`BE-04` (`P1`)**: Fix 60s concurrent refresh grace window in `auth.service.ts` so revoked `oldToken` is never returned.
- [ ] **`BE-05` (`P1`)**: Enforce self/staff ownership guards on `GET /users/:id`, `PUT /users/:id/notification-preferences`, `GET /users/:id/family`, `GET /students`, `PATCH /students/:id/level`; strip `correctAnswer` from `GET /level-exams` for `STUDENT`; seed all 13 missing RBAC permission codes (`homework:*`, `free_trials:*`, `placement_test:*`, `shorts:*`).
- [ ] **`BE-06` (`P1`)**: Add `UserDeviceToken` Prisma model & `/api/v1/notifications/devices` endpoints; integrate `firebase-admin` FCM HTTP v1 push in `NotificationService.createNotification()`; route all 6 direct `prisma.notification.create` sites through `NotificationService`; configure Vercel Cron for `/api/v1/notifications/reminders/trigger-check`.
- [ ] **`BE-07` (`P1`)**: Add `DELETE /api/v1/auth/me` password-confirmed self-service account deletion/deactivation endpoint.
- [ ] **`BE-08` (`P2`)**: Add backward-compatible optional `?page=&limit=&compactMedia=true` query support on `/users` & `/payments`.
- [ ] **Web Regression Verification**: Run `npm run build` & smoke tests on `frontend/` and `backend/` confirming 0 breaking changes.

---

## 2. Flutter Project Foundation & Core Engine (`Phase 4`)
- [ ] Scaffold `/mobile` (`com.engrew.academy`) on Flutter `3.29+` / Dart `3.7+` with `dev`, `staging`, `prod` flavors.
- [ ] Bundle trilingual fonts (`Inter`, `Assistant`, `Rubik`, `Heebo`, `Cairo`) and configure `l10n.yaml` (`app_en.arb`, `app_he.arb`, `app_ar.arb`).
- [ ] Implement `IsraelTime` (`timezone` `Asia/Jerusalem` initialization, 12h AM/PM slot formatters, dual local-timezone detector).
- [ ] Implement `SecureTokenStore` (Keychain `first_unlock_this_device` + Android `EncryptedSharedPreferences` + fresh-install Keychain wipe) & `PreferencesStore`.
- [ ] Implement `DioClient`, `ApiErrorParser` (`error ?? message` + `429` lockout fields), `AuthQueuedInterceptor` (serialized 401 refresh), and `ConnectivityMonitor`.
- [ ] Implement `Drift` SQLite `AppDatabase` (`CachedDashboards`, `CachedLessonsAndNotes`, `CachedGames`, `CachedHomework`, `LocalDrafts`, `SyncOutbox`).

---

## 3. 2027 Design System & Store Cosmetics (`Phase 5`)
- [ ] Implement `EngrewColors` (Deep Mediterranean Teal `#0C4A60` & Sunlit Golden Olive `#8EA53D` palettes + Light/Dark Slate semantic tokens).
- [ ] Implement `EngrewTypography` with strict Hebrew `FontWeight.w700` max-weight clamp & `+0.01em` letter-spacing.
- [ ] Implement iOS 26 **Liquid Glass** components (`LiquidGlassIsland`, `LiquidGlassAppBar`, `SpecularCapsule`, `CupertinoSheetRoute`) with `ReduceTransparency` opaque fallback.
- [ ] Implement Android **Material 3 Expressive** adaptations (`NavigationBar` / `NavigationRail`, `SystemUiMode.edgeToEdge`, predictive back `PopScope`, `ModalBottomSheet`).
- [ ] Implement `EngrewAdaptiveImage` (SHA-1 LRU `Uint8List` cache for `data:image/webp;base64`, `/uploads/*` host prefixing, Drive thumbnails, deterministic initials fallback).
- [ ] Implement `EngrewAdaptiveVideoPlayer` (native `video_player`/`chewie` for MP4 + single-pooled origin-allowlisted `InAppWebView` for Google Drive `/preview` & YouTube).
- [ ] Implement `AvatarWithFrame` (`CustomPainter` covering all 15 CSS frame presets + studio tokens `ring:*`, `thick:*`, `glow:*`, `grad2:*`, `shape:*`, `ornament:*`).
- [ ] Implement `StyledNickname` (`ShaderMask` covering all 13 CSS nickname presets + studio tokens `fill:*`, `grad2:*`, `pillbg:*`, `shimmer:1`, `textfx:*`).
- [ ] Implement `HebrewNikudKeyboardBar` (27 Hebrew letters + 14 Nikud vowel marks with cursor insertion).

---

## 4. Complete Feature & Screen Checklist (`F01`–`F68` / `S01`–`S52`)

### A. Guest Storefront, Placement Test, Reviews & Auth (`S01`–`S09`, `S52`)
- [ ] **`F01`, `F02` (`S01`)**: Welcome & Explore Showcase + Trilingual `flutter_tts` Pronunciation Soundboard.
- [ ] **`F03`, `F04`, `F21` (`S02`)**: Public 1-on-1 Tutoring Packages Catalog (`USD`/`ILS`), Promo Coupon Validator, and Teacher Intro Video Reels.
- [ ] **`F44` (`S03`–`S05`)**: Guest Adaptive Placement Assessment (Selector, Eligibility Check, 20m Timer, 4-Mistake Early Stop, Target-Language Anti-Leak Sanitizer, CEFR Result, Vector PDF Certificate & WhatsApp Advisor CTA).
- [ ] **`F43` (`S06`)**: Public Tokenized Review Screen (`/review/:token` Universal Link).
- [ ] **`F05`, `F06` (`S07`)**: Login Screen with Remaining-Attempts Banner & Live 15m (`429`) Lockout Countdown Timer.
- [ ] **`F08` (`S08`)**: Optional Biometric Quick Unlock (`local_auth` Face ID / Touch ID / BiometricPrompt).
- [ ] **`F07` (`S09`)**: Non-bypassable Mandatory First-Login Password Change Gate (`user.mustChangePw == true`).
- [ ] **`F09`, `F10`, `F11` (`S52`)**: Profile Editor, Camera/Gallery WebP Avatar Upload (`<= 1.2MB`), Instant Trilingual Locale (`en`/`he`/`ar`) & Dark/Light Switcher, Password Change, and Self-Service Account Deletion (`DELETE /auth/me`).

### B. Student & Family Learning Experience (`S10`–`S32`)
- [ ] **`F12` (`S10`)**: Persistent Family Profile Switcher Pill & Sheet (1-tap Parent/Child/Spouse switch with `refreshToken` rotation).
- [ ] **`F13`, `F14`, `F15`, `F16` (`S11`)**: Student Home Dashboard (`GET /students/:userId/dashboard`), Multi-Language Track Switcher, `LiveLessonCountdownIsland`, 1-Tap Zoom Launch & Native Calendar Sync (`add_2_calendar`).
- [ ] **`F17`, `F18` (`S13`)**: 3-Step Lesson Booking Wizard (`One-Time` + `4-Week Regular` `1–4 slots/wk` cap, `Asia/Jerusalem` time, `409` race handling).
- [ ] **`F19`, `F20`, `F41`, `F42` (`S12`, `S14`, `S32`)**: My Lessons Timeline, Zero-Fee Reschedule Sheet, Atomic Refund Cancellation, 3-Axis Lesson Feedback & 7-Day Lock Teacher Survey.
- [ ] **`F22`, `F23` (`S29`)**: Multi-Duration Session Wallet, Unified Transaction Ledger & Official Digital-Seal Vector PDF Receipt Generator (`pdf` + `share_plus`).
- [ ] **`F24`, `F25` (`S16`, `S15`)**: Offline-Cached Structured Lesson Notes Reader (`just_audio` + `flutter_tts` vocab) & Categorized Recorded Sessions Library.
- [ ] **`F26`, `F27` (`S17`, `S18`)**: Homework Hub, Auto-Graded Interactive Reading-Comprehension Solver (`TRUE_FALSE`/`MULTIPLE_CHOICE`/`SHORT_ANSWER`) & Legacy Attachment Submission.
- [ ] **`F28` (`S19`)**: Learn in Shorts 9:16 Vertical Video Theater (single-pooled player, double-tap like, save, notes drawer, share).
- [ ] **`F29`–`F34` (`S20`–`S26`)**: Games Arcade Hub + all 7 Native 120 FPS Game Engines (`FLASHCARD`, `PRONUNCIATION`, `QUIZ` w/ A1 anti-leak, `MATCHING`, `SENTENCE_BUILDER`, `WORD_SCRAMBLE`, `SPEED_ROUND`) + Offline Outbox sync.
- [ ] **`F35`, `F36`, `F37` (`S27`, `S28`)**: Gamification Cosmetics Store (Live Avatar/Name Preview, Redeem, Equip, Coin History) & Top-50 XP Leaderboard + Seasonal Badges.
- [ ] **`F38`, `F39`, `F40` (`S30`, `S31`)**: Unlocked Single-Attempt Level Advancement Exam Runner, 8-Week `fl_chart` Progress Analytics & Completion Certificates PDF Vault.

### C. Teacher Mobile Workspace (`S33`–`S40`)
- [ ] **`F49`, `F50` (`S33`, `S34`)**: Teacher Today Agenda, Default Zoom Link Retroactive Sync, and `<10s` Quick Attendance, Lesson Complete (`+50 XP`) & Post-Lesson Game Unlocker Sheet.
- [ ] **`F48` (`S35`)**: Teacher 45-Day Availability Slot Matrix (28 daily Israel-Time blocks, Batch Open, Copy Weekday, Clear Unbooked Day, Native Share Link).
- [ ] **`F52` (`S36`)**: Teacher My Students Roster, Progress Inspector & 1-Tap Level Exam Unlock.
- [ ] **`F51` (`S37`)**: Teacher Structured Notes Editor with docked `HebrewNikudKeyboardBar` & local Drift auto-save draft.
- [ ] **`F53` (`S38`)**: Teacher Central Homework Bank Catalog Assigner & Student Submission Grader.
- [ ] **`F54` (`S39`)**: Teacher Recorded Sessions Publisher & Category Manager.
- [ ] **`F55` (`S40`)**: Teacher Custom Interactive Game Builder (`FLASHCARD`, `MATCHING`, `QUIZ`) with live preview.

### D. Sales/CS Mobile CRM, Admin Command & Notifications (`S41`–`S51`)
- [ ] **`F56` (`S41`, `S42`, `S45`)**: Sales Pipeline, New Student/Child Onboarding & Native Camera WebP Payment Proof Submission.
- [ ] **`F57` (`S43`)**: Free Trials Mobile CRM, 1-Tap WhatsApp & Zoom Handoff, Trial Feedback & 1-Click Convert to Student.
- [ ] **`F58` (`S44`, `S45`)**: CS Low-Quota Student Directory, Bonus Lesson Grant, Assisted Booking/Rescheduling & Surveys Review.
- [ ] **`F59` (`S46`)**: Admin Executive Analytics KPIs, Monthly `fl_chart` Trends & Low-Balance Alerts.
- [ ] **`F60` (`S47`)**: Admin Pinch-to-Zoom WebP Payment Proof Approval & Rejection Queue.
- [ ] **`F61` (`S48`)**: Admin Paginated Users & Family Household CRM, Multi-Track Editor, Credit Grants & Password Reset.
- [ ] **`F62`, `F63`, `F64`, `F67`, `F68` (`S49`)**: Admin Placement Triage (`Allow Retake`/`Convert`), Bilingual Push Broadcasts & Manual Reminder Sweep, Coin Grants/Audit, and Quick Currency/Catalog Toggles.
- [ ] **`F65`, `F66` (`S49b`)**: System Health KPIs, Paginated Security/Error Log Inspector + Native CSV Share, and Safe Accordion Per-Role RBAC Inspector.
- [ ] **`F45`, `F46`, `F47` (`S50`, `S51`)**: Foreground `Dio` Bearer SSE Stream, Background FCM/APNs Push, Local Scheduled 24h/1h Lesson Reminders, Notification Center Inbox & Timing/Mute Preferences.

---

## 5. Security, Performance, QA & Store Release Gates (`Phases 12–18`)
- [ ] OWASP MASVS Checklist passed: Keychain/Keystore encryption, `allowBackup="false"`, cleartext disabled, `InAppWebView` origin allowlist, EXIF GPS stripped, financial app-switcher blur, `--obfuscate`, 0 secrets in binary scan.
- [ ] Impeller Performance Budget passed: `<1.2s` cold start, `<8.3ms` frame budget on 120Hz scroll/Shorts/Legendary frames, `<160 MB` peak memory over 50 Shorts swipes.
- [ ] Automated test suites green: `>=85%` unit/provider coverage, RTL/LTR × Light/Dark Golden matrix, 12 E2E `integration_test` journeys, and Web↔Mobile concurrent booking race test.
- [ ] Physical device sign-off on iPhone SE, iPhone 15/16 Pro, iPad, Pixel (Android 15), and Samsung OneUI (Hebrew/Arabic RTL & TTS).
- [ ] `apple-app-site-association` & `assetlinks.json` live on `engrew.com` & `placementtest.engrew.com`.
- [ ] `PrivacyInfo.xcprivacy`, `Info.plist` purpose strings, Google Play Data Safety, localized `en`/`he`/`ar` screenshots, and Guideline 3.1.3(d) Review Notes + Demo Accounts verified.
- [ ] Google Play `.aab` & Apple TestFlight / App Store `.ipa` submitted and approved.
