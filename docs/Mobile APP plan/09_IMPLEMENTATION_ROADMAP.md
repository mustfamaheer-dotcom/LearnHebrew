# 09 — COMPLETE 18-PHASE IMPLEMENTATION ROADMAP & DEPENDENCY GRAPH

> **Execution Philosophy:** Zero guesswork, zero breaking changes to the live web platform, and strict dependency ordering. Every task carries a priority (**`P0` Critical**, **`P1` High**, **`P2` Medium**, **`P3` Optional Polish**), explicit module/file targets, risk mitigations, and verifiable completion criteria.

---

## 1. Macro Execution Dependency Graph (Sequential vs. Parallel Tracks)

```mermaid
flowchart LR
    P1["Ph 1–2: Discovery &\nArchitecture Approval (DONE)"] --> P3["Ph 3: Backend Readiness\n(BE-01..BE-08 Non-Breaking)"]
    P1 --> P4["Ph 4: Flutter Foundation,\nDio, Drift & Flavors"]
    P4 --> P5["Ph 5: 2027 Design System\n(Liquid Glass + M3 + Cosmetics)"]
    P3 --> P6["Ph 6: Auth, Lockout,\nBiometrics & Family Switch"]
    P5 --> P6
    P6 --> P7["Ph 7: Role-Adaptive GoRouter\nShells & Deep Links"]

    P7 --> P8A["Ph 8A (Parallel): Student Home,\nWallet, Booking & Live Zoom"]
    P7 --> P8B["Ph 8B (Parallel): Homework Solver,\nNotes, Recordings & Shorts"]
    P7 --> P8C["Ph 8C (Parallel): 7 Games,\nStore, Leaderboard & Exams"]

    P8A --> P9A["Ph 9A (Parallel): Teacher\nWorkspace & Nikud Editor"]
    P8A --> P9B["Ph 9B (Parallel): Guest Explore,\nPlacement Test & Review Links"]
    P8A --> P9C["Ph 9C (Parallel): Sales/CS CRM\n& Admin Mobile Command"]

    P8B & P8C & P9A & P9B & P9C --> P10["Ph 10–11: Unified Notifications\n(FCM/APNs/SSE/Local) & Native Media/PDF"]
    P10 --> P12["Ph 12–13: OWASP Security\nHardening & 120Hz Profiling"]
    P12 --> P14["Ph 14–16: Automated Tests,\niOS & Android Device QA"]
    P14 --> P17["Ph 17–18: Prod Signing,\nTestFlight/Play & Store Submission"]
```

---

## 2. Phase-by-Phase Engineering Plan (18 Phases, 72 Actionable Tasks)

### Phase 1 — Existing Platform Discovery (`COMPLETED`)
- **Objective:** 100% source-verified audit of all 26 backend modules, 51 Prisma models, 212 API handlers, and React frontend workflows.
- **Deliverables:** `01_PLATFORM_DISCOVERY.md`, `02_FEATURE_INVENTORY.md`, `03_BACKEND_API_ANALYSIS.md`, `04_DATABASE_AND_DATA_FLOW.md`.

### Phase 2 — Architecture & UI/UX Blueprint Finalization (`COMPLETED — AWAITING USER APPROVAL`)
- **Objective:** Finalize Flutter Clean Architecture + Riverpod 3.x design, 2027 Liquid Glass / Material 3 Expressive design system, 52 screen specs, security, QA, and release plans.
- **Deliverables:** `05_MOBILE_ARCHITECTURE.md` through `14_AGENT_IMPLEMENTATION_GUIDE.md`.
- **Gate:** **STOP and obtain explicit user approval before executing Phase 3+.**

---

### Phase 3 — Non-Breaking Backend & API Readiness (`BE-01` through `BE-08`)
- **Objectives:** Close security/reliability gaps and add push-device & account-deletion endpoints with **zero breaking changes** to the React website.
- **Dependencies:** User approval of this plan. (Can run **in parallel** with Phase 4 & Phase 5!)
- **Tasks & Priorities:**
  - **`T01` (`P0`, `BE-01`)**: Strip fallback credentials from `backend/src/config/env.ts` & `render.yaml`; enforce startup Zod env check; rotate DB & JWT secrets in hosting vault.
  - **`T02` (`P0`, `BE-02`)**: Add `src/utils/asyncHandler.ts` and wrap all async handlers in the 7 unwrapped controllers (`level-exams`, `roles`, `review-links`, `levels`, `languages`, `session-types`, `point-rules`).
  - **`T03` (`P0`, `BE-03`)**: Update `switchFamilyProfile` (`backend/src/modules/users/users.service.ts`) to issue a 7-day `RefreshToken` for `targetUserId` and return `{ token, refreshToken, user }`.
  - **`T04` (`P1`, `BE-04`)**: Fix 60s concurrent refresh grace period in `backend/src/modules/auth/auth.service.ts` so a revoked `oldToken` is never returned as `refreshToken`.
  - **`T05` (`P1`, `BE-05`)**: Add ownership/role guards on `GET /users/:id`, `PUT /users/:id/notification-preferences`, `GET /users/:id/family`, `GET /students`, `PATCH /students/:id/level`; sanitize `correctAnswer` in `GET /level-exams` for `STUDENT`; seed the 13 missing RBAC permission codes in `backend/prisma/seed-granular-permissions.ts`.
  - **`T06` (`P1`, `BE-06`)**: Add Prisma `UserDeviceToken` migration; implement `POST /api/v1/notifications/devices` & `DELETE /api/v1/notifications/devices/:token`; integrate `firebase-admin` FCM HTTP v1 push inside `NotificationService.createNotification()`; route all 6 direct `prisma.notification.create` sites through `NotificationService`; add Vercel Cron entry for `/api/v1/notifications/reminders/trigger-check`.
  - **`T07` (`P1`, `BE-07`)**: Implement `DELETE /api/v1/auth/me` (password-verified self-service account deactivation/deletion audit flow).
  - **`T08` (`P2`, `BE-08`)**: Add optional backward-compatible `?page=&limit=&compactMedia=true` query support on `/users` and `/payments`.
- **Testing & Completion Criteria:** Existing web frontend regression check passes 100%; Jest/Supertest API suite verifies all 8 fixes.

---

### Phase 4 — Flutter Project Foundation & Core Infrastructure
- **Objectives:** Scaffold `/mobile` (`com.engrew.academy`) with flavors (`dev`, `staging`, `prod`), `Dio` networking, `SecureTokenStore`, `Drift` SQLite database, `Asia/Jerusalem` timezone engine, and trilingual localization (`en`, `he`, `ar`).
- **Dependencies:** Approval gate (runs **in parallel** with Phase 3).
- **Tasks & Priorities:**
  - **`T09` (`P0`)**: Create Flutter 3.29+ project in `mobile/`, configure iOS/Android flavors, bundle fonts (`Inter`, `Assistant`, `Rubik`, `Heebo`, `Cairo`), configure `l10n.yaml` + ARB dictionaries ported from web locale keys.
  - **`T10` (`P0`)**: Implement `SecureTokenStore` (with fresh-install Keychain cleanup), `PreferencesStore`, and `IsraelTime` (`timezone` `Asia/Jerusalem` helpers matching `frontend/src/lib/timeUtils.ts`).
  - **`T11` (`P0`)**: Implement `DioClient`, `ApiErrorParser` (`error ?? message`, `429` lockout metadata), `AuthQueuedInterceptor` serialized token refresh, and `ConnectivityMonitor`.
  - **`T12` (`P1`)**: Implement `Drift` SQLite database (`AppDatabase`) with tables for `CachedDashboards`, `CachedLessonsAndNotes`, `CachedGames`, `CachedHomework`, `LocalDrafts`, and `SyncOutbox`.
- **Completion Criteria:** `flutter analyze` 0 warnings; unit tests pass for `IsraelTime` DST transitions, `AuthQueuedInterceptor` concurrent 401 serialization, and Drift schema CRUD.

---

### Phase 5 — 2027 Design System & Cosmetics Engine Implementation
- **Objectives:** Build the reusable Dual-Platform Design System (iOS 26 Liquid Glass + Android Material 3 Expressive) and 100% of Store Cosmetics renderers before building feature screens.
- **Dependencies:** Phase 4.
- **Tasks & Priorities:**
  - **`T13` (`P0`)**: Implement `EngrewColors`, `EngrewTypography` (with Hebrew `w700` max-weight clamp & `+0.01em` tracking), light/dark `ThemeData`, and `HighContrast` / `ReduceTransparency` adaptive fallbacks.
  - **`T14` (`P0`)**: Build `LiquidGlassIsland`, `AdaptiveScaffoldShell`, `AdaptiveBottomSheet`, `AdaptiveDialog`, `EngrewButton`, `EngrewTextField`, `ShimmerSkeletons`, `EmptyStateCard`, and `ErrorRetryView`.
  - **`T15` (`P0`)**: Build `EngrewAdaptiveImage` (with SHA-1 LRU `Uint8List` cache for `data:image/webp;base64`, `/uploads/*` origin prefixing, and `CachedNetworkImage`).
  - **`T16` (`P1`)**: Build `AvatarWithFrame` (`CustomPainter` for all 15 CSS frame presets + studio tokens `ring:*`, `thick:*`, `glow:*`, `shape:*`, `ornament:*`) and `StyledNickname` (`ShaderMask` for all 13 nickname presets + studio tokens).
  - **`T17` (`P1`)**: Build `HebrewNikudKeyboardBar` (27 Hebrew letters + 14 Nikud diacritics with cursor-insertion & haptic ticks).
- **Completion Criteria:** Golden widget tests pass across Light/Dark × LTR(`en`)/RTL(`he`,`ar`) × iOS/Android target platforms.

---

### Phase 6 — Authentication, Security Gates, Family Switcher & Guest Onboarding
- **Objectives:** Deliver complete auth lifecycle, lockout timer, mandatory password change, biometrics, account deletion, family switching, and guest explore storefront.
- **Dependencies:** Phase 3 (`BE-03`, `BE-04`, `BE-07`) + Phase 5.
- **Tasks & Priorities:**
  - **`T18` (`P0`)**: Implement `AuthRepository` & `AuthSessionNotifier` + `S07` Login Screen with live `429` `MM:SS` lockout countdown & remaining attempts warning (`F05`, `F06`).
  - **`T19` (`P0`)**: Implement `S09` Mandatory First-Login Password Change screen (`F07`) and `S52` Profile Settings, Avatar WebP capture/crop (`<= 1.2MB`), instant Locale/Theme switcher, and Account Deletion flow (`F09`–`F11`).
  - **`T20` (`P0`)**: Implement `S10` `FamilyProfileSwitcherPill` & `SwitchFamilyAccountUseCase` (token swap, Drift user-scope switch, Riverpod invalidation) (`F12`).
  - **`T21` (`P2`)**: Implement `S08` Optional Biometric Quick Unlock (`local_auth`) (`F08`).
  - **`T22` (`P1`)**: Implement `S01` Welcome & Trilingual `flutter_tts` Soundboard and `S02` Public Packages, Coupon Validator & Teacher Video Reels (`F01`–`F04`, `F21`).
- **Completion Criteria:** Parent ↔ Child switching survives forced access-token expiration without identity reversion; `mustChangePw` accounts cannot bypass `S09`.

---

### Phase 7 — Role-Adaptive Core Navigation & Deep-Link Engine
- **Objectives:** Wire `GoRouter` `StatefulShellRoute.indexedStack` shells for all role groups plus Universal Links / App Links.
- **Dependencies:** Phase 6.
- **Tasks & Priorities:**
  - **`T23` (`P0`)**: Configure role-adaptive shells (`Student 5-tab`, `Teacher 5-tab`, `Sales/CS 4-tab`, `Admin 5-tab`) + dynamic `user.permissions` tab visibility (`usePermissions.tsx` parity).
  - **`T24` (`P1`)**: Configure `DeepLinkHandler` & `NotificationDeepLinkMapper` for `/placement-test`, `/review/:token`, and all notification `actionUrl` targets.
- **Completion Criteria:** Cold-start and warm-resume deep links route accurately across guest and authenticated states with proper Android predictive-back behavior.

---

### Phase 8 — Main Platform Modules: Complete Student Learning Experience
*(Sub-tracks 8A, 8B, and 8C can run **in parallel** once Phase 7 completes!)*
- **Track 8A — Home, Wallet, Booking & Live Classroom (`P0`):**
  - **`T25` (`P0`)**: `S11` Student Home Dashboard (`GET /students/:userId/dashboard`), Multi-Language Track Switcher (`F13`, `F14`), and `LiveLessonCountdownIsland` + native Zoom launch (`F15`).
  - **`T26` (`P0`)**: `S13` 3-Step Booking Wizard (`One-Time` + `4-Week Regular` with package-tier weekly slot caps, `Asia/Jerusalem` + local time toggle, `409` race handling) (`F17`, `F18`).
  - **`T27` (`P0`)**: `S12` My Lessons Timeline, `S14` Zero-Fee Reschedule Sheet, Cancel with `+1` Refund, and `S32` Post-Lesson Rating & 7-Day Teacher Survey (`F19`, `F20`, `F41`, `F42`).
  - **`T28` (`P1`)**: `S29` Session Wallet, Transaction Ledger & Vector PDF Receipt Generator (`ReceiptPdfBuilder` + `share_plus`) (`F22`, `F23`).
- **Track 8B — Notes, Recordings, Homework Solver & Shorts (`P0`/`P1`):**
  - **`T29` (`P0`)**: `S17` Homework Hub & `S18` Interactive Reading-Comprehension Homework Solver + Legacy Drive Attachment Homework Submission (`F26`, `F27`).
  - **`T30` (`P1`)**: `S16` Structured Lesson Notes Reader (`just_audio` clips + `flutter_tts` vocab + Drift offline cache) and `S15` Recorded Sessions Library (`EngrewAdaptiveVideoPlayer`) (`F24`, `F25`).
  - **`T31` (`P1`)**: `S19` Learn in Shorts 9:16 Vertical Video Theater with single-controller WebView/MP4 pool, optimistic Like/Save, and multi-track filter (`F28`).
- **Track 8C — 7 Interactive Games, Store, Leaderboard, Progress & Exams (`P1`):**
  - **`T32` (`P1`)**: `S20` Arcade Hub + `S21` 3D Flashcards & Pronunciation, `S22` Quiz (with Level A1 anti-leak mask), `S23` Matching Pairs (`F29`–`F31`).
  - **`T33` (`P1`)**: `S24` Sentence Builder, `S25` Word Scramble, `S26` 45s Speed Round Sprint + Drift Offline Outbox sync (`F32`–`F34`).
  - **`T34` (`P1`)**: `S27` Gamification Store (Live Preview, Redeem, Equip, Coin History) & `S28` Top-50 XP Leaderboard + Seasonal Badges (`F35`–`F37`).
  - **`T35` (`P1`)**: `S30` 8-Week `fl_chart` Progress Analytics, Certificates PDF Vault, and `S31` Unlocked Level Advancement Exam Runner (`F38`–`F40`).

---

### Phase 9 — Secondary & Staff Role Modules (Teacher, Public Placement, Sales/CS, Admin)
*(Sub-tracks 9A, 9B, and 9C can run **in parallel**!)*
- **Track 9A — Teacher Mobile Workspace (`P0`/`P1`):**
  - **`T36` (`P0`)**: `S33` Teacher Today Agenda, Default Zoom Link editor, and `S34` `<10s` Quick Attendance, Lesson Complete & Game Unlocker Sheet (`F49`, `F50`).
  - **`T37` (`P0`)**: `S35` Teacher 45-Day Availability Slot Matrix (`28` daily Israel-Time slots, Batch Open, Copy Weekday, Clear Unbooked, Share Link) (`F48`).
  - **`T38` (`P1`)**: `S36` My Students Roster & Level Exam Unlocker, `S37` Structured Notes Editor (with `HebrewNikudKeyboardBar`), `S38` Homework Catalog Assigner & Grader, `S39` Recordings Publisher, and `S40` Custom Game Builder (`F51`–`F55`).
- **Track 9B — Public Acquisition & Reviews (`P1`):**
  - **`T39` (`P1`)**: `S03`–`S05` Native Guest Adaptive Placement Assessment (20m timer, 4-mistake early stop, target-language text sanitizer, CEFR PDF Certificate, WhatsApp share) (`F44`).
  - **`T40` (`P2`)**: `S06` Tokenized Public Review Submission Screen (`/review/:token`) (`F43`).
- **Track 9C — Sales/CS Mobile CRM & Admin Command Center (`P1`/`P2`):**
  - **`T41` (`P1`)**: `S41`–`S45` Sales & CS Mobile CRM (Student/Family Onboarding + Camera WebP Payment Proof Upload, Free Trials CRM + 1-tap WhatsApp & Convert, CS Balance Lookup, Bonus Lesson & Assisted Booking) (`F56`–`F58`).
  - **`T42` (`P1`)**: `S46` Admin Executive KPIs, `S47` Pinch-to-Zoom Payment Approval Queue, and `S48` Users/Families/Credits Mobile CRM (`F59`–`F61`).
  - **`T43` (`P2`)**: `S49` & `S49b` Admin Operations (Placement Triage, Broadcasts & Manual Reminder Sweep, Coin Grants, Quick Currency/Config Toggles, Safe Accordion RBAC Inspector, Paginated System Logs & CSV Share) (`F62`–`F68`).

---

### Phase 10 — Unified Real-Time, Push & Local Notification System
- **Objectives:** Connect foreground `Dio` SSE, background FCM/APNs push, and offline-resilient `flutter_local_notifications` lesson alarms.
- **Dependencies:** Phase 3 (`BE-06`) + Phase 8A.
- **Tasks & Priorities:**
  - **`T44` (`P0`)**: Implement `SseClient` (`Authorization: Bearer` header, exponential reconnect on app resume, clean disconnect on background) + `just_audio` foreground chime (`F45`).
  - **`T45` (`P0`)**: Integrate `firebase_messaging` (iOS APNs + Android FCM), device token sync (`POST/DELETE /notifications/devices`), and `LocalReminderScheduler` (24h & 1h `Asia/Jerusalem` lesson alarms synced with `UserNotificationPreference`) (`F46`, `F47`).
  - **`T46` (`P1`)**: Build `S50` Notification Center Inbox & `S51` Notification Timing/Mute Preferences (`F45`, `F47`).

---

### Phase 11 — Native Device Integrations Polish
- **Objectives:** Finalize native OS calendar sync, Zoom/WhatsApp app-link handoffs, trilingual vector PDFs, and iOS Live Activity enhancement.
- **Tasks & Priorities:**
  - **`T47` (`P1`)**: Verify native `add_2_calendar` EventKit / Android Calendar insertion with Zoom links (`F16`) and `LSApplicationQueriesSchemes` / `<queries>` for Zoom & WhatsApp (`F15`, `F57`).
  - **`T48` (`P1`)**: Audit trilingual RTL/LTR rendering (`Inter`, `Heebo`, `Cairo`) inside all 3 generated vector PDFs (Payment Receipt, Course Certificate, Placement Certificate) (`F23`, `F40`, `F44`).
  - **`T49` (`P3` Optional Polish)**: iOS ActivityKit Live Activity / Dynamic Island 15-minute pre-lesson countdown widget & Android Ongoing Countdown Notification.

---

### Phase 12 — Security Hardening & OWASP MASVS Audit
- **Tasks & Priorities:**
  - **`T50` (`P0`)**: Enforce `InAppWebView` origin allowlist, Android `network_security_config.xml` (`cleartextTrafficPermitted="false"`), `allowBackup="false"`, and EXIF GPS stripping check on image uploads.
  - **`T51` (`P1`)**: Enable App-Switcher financial screen blur curtain, release `--obfuscate --split-debug-info`, strip debug logging, and verify zero secrets in compiled `.apk`/`.ipa` strings scan.

---

### Phase 13 — Performance Profiling & 120 FPS Optimization
- **Tasks & Priorities:**
  - **`T52` (`P1`)**: Profile on physical Android (mid-range 90/120Hz) and iPhone (ProMotion 120Hz) using Flutter DevTools Impeller frame chart: verify `< 8.3ms` raster/UI frame times across Shorts swipe, Leaderboard Base64 avatars, Liquid Glass island scroll, and Rotating Legendary Avatar Frames.
  - **`T53` (`P1`)**: Verify cold-start `< 1.2s` to interactive frame and Shorts peak memory `< 160 MB` over 50 consecutive swipes.

---

### Phase 14 — Automated Testing Suite (Unit, Widget, Golden, Integration)
- **Tasks & Priorities:**
  - **`T54` (`P0`)**: Unit & Riverpod Provider tests (`>= 85%` coverage on `core/`, repositories, `IsraelTime`, `AuthQueuedInterceptor`, `StructuredNotesCodec`, `AvatarFrameTokenParser`, and game scoring/anti-leak rules).
  - **`T55` (`P1`)**: Widget & RTL/LTR + Light/Dark Golden tests for all core components and role shells.
  - **`T56` (`P0`)**: End-to-end `integration_test` flows against staging (Guest Placement Test, Student Login → Book → Cancel Refund → Homework Solve → Game Play → Store Equip, Family Switch, Teacher Attendance & Notes, Sales Proof Upload → Admin Approve).

---

### Phase 15 & Phase 16 — Dedicated iOS & Android Physical Device QA
- **Phase 15 (iOS Testing — `T57` `P0`, `T58` `P1`)**: Physical iPhone SE (compact screen), iPhone 15/16 Pro (Dynamic Island, 120Hz Liquid Glass), and iPad Air/Pro (split-view tablet layout + iPad Store screenshot compliance); APNs background/terminated push delivery; Apple Universal Links (`apple-app-site-association`); VoiceOver + Dynamic Type `1.35x` + Reduce Transparency audit; Apple Guideline 3.1.3(d) & 5.1.1(v) pre-submission compliance walk-through.
- **Phase 16 (Android Testing — `T59` `P0`, `T60` `P1`)**: Physical Pixel (Android 15/16 predictive back, edge-to-edge system bars), Samsung OneUI (RTL Hebrew/Arabic keyboard & Samsung TTS `he-IL` check), and low-RAM (`4 GB`) Android 9/10 device; FCM background notification channels; Android App Links (`assetlinks.json`); TalkBack audit.

---

### Phase 17 & Phase 18 — Production Preparation & App Store / Google Play Submission
- **Phase 17 (Production Prep — `T61`–`T66` `P0`)**: Configure Play App Signing upload keystore & Apple Distribution certificate/profiles; deploy `/.well-known/apple-app-site-association` & `/.well-known/assetlinks.json` on `engrew.com` & `placementtest.engrew.com`; author `PrivacyInfo.xcprivacy` & Play Data Safety matrix; configure Firebase Crashlytics symbol upload; stage demo accounts for all review flows; generate localized EN/HE/AR store screenshots.
- **Phase 18 (Store Submission — `T67`–`T72` `P0`)**: Deploy non-breaking backend PR (`BE-01`..`BE-08`) to production & smoke-test live website; publish Android `.aab` to Google Play Internal → Closed → Production track; upload iOS `.ipa` to TestFlight → submit to App Store Connect with explicit **Guideline 3.1.3(d) Live 1-on-1 Human Tutoring** review notes and demo student/teacher credentials; monitor 72-hour post-launch Crashlytics & `SystemLog` telemetry.
