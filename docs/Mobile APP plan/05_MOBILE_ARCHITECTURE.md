# 05 — FLUTTER MOBILE APPLICATION ARCHITECTURE

> **Target Stack:** Flutter `3.29+` (Impeller rendering engine default on iOS & Android) • Dart `3.7+` • Feature-First Clean Architecture + MVVM Reactive Presentation with **Riverpod 3.x (`riverpod_annotation` 4.x codegen)**.
>
> **Architectural Mandate:** Zero business-rule duplication. All pricing, coupon math, quota deductions, anti-farming XP/Coin minting, level-exam grading, and RBAC enforcement remain authoritative in the existing Node.js/Express/Prisma backend. Flutter acts as a high-craft, 120 FPS native presentation, media, device-integration, and resilient offline-read client.

---

## 1. Architectural Pattern Evaluation & Decision

### 1.1 Why Feature-First Clean Architecture + MVVM (Riverpod `AsyncNotifier`)
Engrew spans **6 system roles**, **18 functional modules (26 backend modules)**, **68 features**, **212 API endpoints**, real-time notifications, 7 interactive games, trilingual RTL/LTR switching, family profile switching, and offline study capabilities.
- **Layer-First (`lib/models`, `lib/views`, `lib/controllers`) Rejected:** At 50+ screens and 22 feature domains, layer-first folders become monolithic 100-file directories with tangled cross-role imports.
- **Heavy Enterprise Clean Architecture (Mandatory UseCase class per trivial GET) Rejected:** Adds boilerplate indirection without value when business logic lives on the backend API.
- **Adopted Hybrid — Pragmatic Feature-First Clean Architecture + MVVM:**
  1. **Presentation Layer (`presentation/`)**: Stateless/Consumer Widgets + Platform-Adaptive Design System Components + **ViewModels (`@riverpod class ... extends _$...` `AsyncNotifier`)** exposing immutable UI state.
  2. **Domain Layer (`domain/`)**: Pure Dart `@freezed` entities, value objects, enums, failure types (`AppFailure`), repository interfaces, and multi-step client orchestrators (only where genuinely needed, e.g., `SwitchFamilyAccountUseCase` which coordinates token swap, push-token rebinding, SSE reconnect, and cache scope reset).
  3. **Data Layer (`data/`)**: `Dio` remote data sources, `@JsonSerializable` / `@freezed` DTOs (normalizing the backend's wrapped `{ lessons }` vs bare `Payment[]` envelopes), `Drift` SQLite local DAOs, and concrete Repository implementations.

### 1.2 State Management Evaluation: Riverpod 3.x (Codegen) vs. Bloc
| Criterion | **Riverpod 3.x + `riverpod_generator` 4.x (SELECTED)** | `flutter_bloc` 9.x |
| :--- | :--- | :--- |
| **Async API & Cache Ergonomics** | Native `AsyncValue<T>` (`AsyncData`, `AsyncLoading`, `AsyncError`) eliminates manual Loading/Loaded/Error state subclasses across 212 endpoints. | Requires 3–4 boilerplate `Event` and `State` classes per feature. |
| **Family Profile Switching** | Scoping providers or calling `ref.invalidate(sessionScopeProvider)` atomically resets every dependent student dashboard, wallet, homework, and game provider in 1 line! | Requires manual `MultiBlocProvider` subtree recreation or explicit reset events dispatched to 15+ Blocs. |
| **Granular 120 FPS Rebuild Control** | `ref.watch(provider.select((s) => s.coins))` rebuilds only the coin pill, never the whole scaffold. | `BlocSelector` works similarly but with significantly more ceremony. |
| **Compile-Time Safety & Auto-Dispose** | `@riverpod` defaults to `autoDispose`, reclaiming memory automatically when leaving heavy game or admin screens, with zero `BuildContext` dependency. | Manual `BlocProvider` placement in widget tree; easy to trigger `ProviderNotFoundException` across modal sheets and deep links. |

---

## 2. Unified Single-Application Strategy (Role-Adaptive Shells)

Based on direct inspection of [backend/src/middleware/auth.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/middleware/auth.ts) and [frontend/src/App.tsx](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/App.tsx):
- All roles authenticate via the single `POST /api/v1/auth/login` endpoint (`User.role` + dynamic `user.permissions: string[]`).
- Staff (`ADMIN`, `TEACHER`) frequently test or preview games, shorts, and placement assessments, and families switch dynamically between `PARENT` and `CHILD` `STUDENT` profiles.
- Maintaining separate Student, Teacher, and Staff binaries on Apple App Store and Google Play would triple CI/CD signing overhead and risk **Apple App Store Guideline 4.3 (Spam / Duplicate Brand Apps)** rejection or require Apple Business Manager unlisted distribution for staff roles.

**Decision (`VERIFIED` Best Fit):** Build **ONE unified cross-platform application (`com.engrew.academy`)** featuring **role-adaptive `GoRouter` `StatefulShellRoute` navigation shells** and deferred Dart module loading for staff-only dashboards:
1. **Guest / Unauthenticated Flow**: Welcome & Trilingual Soundboard Showcase → Packages Explorer → Native Adaptive **Placement Test** → Login / Tokenized Review (`/review/:token`).
2. **Student & Family Shell (5 Bottom Tabs)**: `Home` • `Book / Lessons` • `Shorts` • `Practice (Games & Homework)` • `More (Store, Wallet, Progress, Recordings, Profile)` + persistent top **Family Switcher Pill** when `hasFamily == true`.
3. **Teacher Shell (5 Bottom Tabs + Floating Quick-Action)**: `Today` • `Calendar & Slots` • `My Students` • `Homework & Content` • `Profile` + Quick Attendance/Game-Unlock Sheet.
4. **Sales & CS Mobile CRM Shell (4 Bottom Tabs)**: `Pipeline / Overview` • `Free Trials` • `Students & Booking` • `Payments / Feedback`.
5. **Admin & Super Admin Mobile Command Shell (5 Bottom Tabs)**: `Overview KPIs` • `Approvals (Payments)` • `Users & Families` • `Operations (Trials, Placement, Broadcasts)` • `System & Logs`.

---

## 3. Justified Package Inventory & Dependency Evaluation

Every proposed package has a clear mandate; zero redundant or "popular-only" packages are included:

| Package | Why Needed & What It Handles | Integration Requirements | Alternatives Considered | Potential Drawbacks & Mitigation |
| :--- | :--- | :--- | :--- | :--- |
| `flutter_riverpod` (`^3.0.0`) & `riverpod_annotation` (`^4.0.0`) | Compile-time safe DI, reactive `AsyncNotifier` ViewModels, `autoDispose` lifecycle, and 1-call family-switch state invalidation. | `build_runner` + `riverpod_generator` + `custom_lint` + `riverpod_lint`. | `flutter_bloc`, `signals`. | Codegen build step (~2–4s incremental with `build_runner watch`). |
| `dio` (`^5.8.0`) | Centralized HTTP client, multipart WebP receipt uploads (`FormData`), upload progress, `QueuedInterceptorsWrapper` serialized JWT refresh, and streaming `ResponseType.stream` for foreground SSE! | Base URL per flavor (`dev`/`staging`/`prod`), 15s connect/receive timeouts, custom error normalizer. | `http` (lacks interceptor queues & cancel tokens). | Must cancel active SSE `CancelToken` cleanly on background/logout. |
| `go_router` (`^14.8.0`) | Declarative deep-linkable routing (`engrew.com`, `placementtest.engrew.com`), auth/lockout/`mustChangePw`/role guards, and `StatefulShellRoute.indexedStack` per role. | Configure `redirect` listening to `authSessionListenable`. | `auto_route`. | Requires careful sub-route parameterization so deep links preserve back stack. |
| `freezed_annotation` & `json_annotation` | Immutable domain models, sealed `AppFailure` unions, `copyWith`, structural equality, and compile-time JSON parsing. | `freezed` + `json_serializable` dev dependencies. | `dart_mappable`, hand-written classes. | Generated `.freezed.dart` / `.g.dart` files (excluded from git diffs via `.gitattributes`). |
| `flutter_secure_storage` (`^9.2.4`) | Hardware-backed storage of `accessToken`, `refreshToken`, and parent/child switch context in **iOS Keychain** (`first_unlock_this_device`) and **Android EncryptedSharedPreferences / Keystore**. | Configure Android `encryptedSharedPreferences: true` & clear keychain on fresh install flag in `SharedPreferences`. | Plain `shared_preferences` (**FORBIDDEN** for tokens!). | iOS Keychain persists across app uninstall unless cleared on first launch via install marker. |
| `drift` (`^2.24.0`) & `drift_flutter` | Type-safe reactive SQLite database for offline caching of Lesson Structured Notes, Flashcard/Game decks, Homework reading passages, Wallet ledger, and Offline Mutation Outbox. | `sqlite3_flutter_libs` bundled natively. | `isar` (unmaintained/stalled), `sqflite` (untyped raw SQL), `hive` (weak relational queries). | Schema migrations must be versioned cleanly (`schemaVersion`). |
| `shared_preferences` (`^2.5.2`) | Fast synchronous startup reads for non-sensitive UI flags: `themeMode`, `languagePref` (`en`/`he`/`ar`), `onboardingSeen`, `firstInstallMarker`, `biometricLockEnabled`. | Pre-warmed in `main()` before `runApp`. | Drift settings table (adds async SQLite init to frame 0). | Never store tokens or PII here. |
| `firebase_core` & `firebase_messaging` | Cross-platform background push notifications via **FCM (Android)** and **APNs-bridged FCM (iOS)** integrated with additive backend `BE-06`. | `GoogleService-Info.plist`, `google-services.json`, Xcode Push Notification + Background Modes (`remote-notification`). | OneSignal (unnecessary paid 3rd-party SaaS — violates Rule 15). | Requires Firebase project creation (free tier — zero cost at any scale). |
| `flutter_local_notifications` (`^18.0.1`) | Foreground push banners + **offline-resilient local scheduled 24h & 1h lesson alarms** synced from upcoming `Lesson` records (compensating for Vercel Serverless cron gaps!). | `timezone` package (`Asia/Jerusalem`), Android 13+ `POST_NOTIFICATIONS` prompt, iOS `UNUserNotificationCenter`. | Server-only push (fails if student is offline or serverless cron lags). | Must cancel/reschedule local notification IDs whenever a lesson is cancelled or rescheduled. |
| `flutter_tts` (`^4.2.2`) | Native iOS `AVSpeechSynthesizer` & Android `TextToSpeech` for Hebrew (`he-IL`), English (`en-US`), and Arabic (`ar-SA`) in Flashcards, Pronunciation, Sentence Builder, Word Scramble, Notes Vocab, and Landing Soundboard (`F02`, `F24`, `F29`, `F32`, `F33`). | Configure iOS `AVAudioSessionCategoryPlayback` so TTS plays even if hardware mute switch is on during language study. | Cloud TTS API (adds latency + recurring cost). | Prompt user softly if `he-IL` voice pack isn't downloaded on older Android OEM ROMs. |
| `just_audio` (`^0.9.46`) | Low-latency playback of teacher-attached audio pronunciation clips inside `StructuredNotesViewer` and crystal notification chimes. | Audio session coordination via `audio_session`. | `audioplayers`. | Dispose player controllers on widget unmount. |
| `video_player` & `chewie` | Native hardware-accelerated playback of direct `.mp4` / HLS streams in Teacher Intro Videos (`F04`), Recorded Sessions (`F25`), and MP4 Practice Shorts (`F28`). | Network CLEARTEXT disabled (HTTPS only). | WebView for everything (wastes RAM & lacks 120 FPS swipe). | Google Drive `/file/d/{id}/preview` URLs are HTML embeds, not raw MP4s — handled by `EngrewAdaptiveVideoPlayer` below! |
| `flutter_inappwebview` (`^6.1.5`) | Sandboxed, origin-allowlisted embed viewer for Google Drive `/preview` recordings, Drive Shorts embeds, YouTube unlisted class recordings, and Drive PDF homework attachments (`driveUtils.ts` parity). | Strict `shouldOverrideUrlLoading` allowlist (`drive.google.com`, `docs.google.com`, `youtube.com`, `youtube-nocookie.com`). Single pooled controller in Shorts feed! | `webview_flutter` (fewer media fullscreen & fullscreen-iframe controls). | Never mount >1 active `InAppWebView` inside a scrolling list; swap URL into 1 active theater view while inactive pages render `EngrewAdaptiveImage` Drive thumbnails. |
| `cached_network_image` (`^3.4.1`) | Disk + memory image cache for HTTPS thumbnails, Drive thumbnails, and `/uploads/*` WebP images (wrapped inside `EngrewAdaptiveImage` alongside an LRU `Uint8List` cache for `data:image/webp;base64` strings). | Custom max disk cache & memory pixel dimensions (`memCacheWidth`). | Raw `Image.network` (re-downloads on every scroll). | Does not parse `data:image/*` URIs natively — `EngrewAdaptiveImage` branches cleanly on URI prefix. |
| `image_picker` & `flutter_image_compress` | Native Camera / Photo Library picker + client-side WebP compression (`<= 1200x1200`, quality `82`, EXIF GPS stripped) for Profile Avatars (`<= 2MB` JSON limit) and Sales Payment Proofs (`<= 10MB` multipart). | iOS `NSCameraUsageDescription` & PHPicker (zero full-library permission needed on iOS 14+ / Android Photo Picker!). | `file_picker` (less tailored for quick camera receipt capture). | Convert iOS `.heic` photos automatically to `.webp` before upload. |
| `pdf`, `printing` & `share_plus` | Native vector PDF generation, preview, print, and OS share sheet for Payment/Session Receipts (`F23`), Completion Certificates (`F40`), Placement Test Certificates (`F44`), and Teacher Profile links. | Bundle multilingual TTF fonts (`Inter`, `Heebo`/`Assistant`, `Cairo`) in assets so Hebrew/Arabic glyphs render crisply in PDFs! | Server-side Puppeteer PDF (heavy for Vercel serverless functions). | Must use `pw.Directionality(textDirection: pw.TextDirection.rtl)` for Hebrew/Arabic PDFs. |
| `url_launcher` & `add_2_calendar` | 1-tap Zoom app launch (`https://zoom.us/j/...`), WhatsApp deep-links (`https://wa.me/...`), and native iOS EventKit / Android Calendar intent insertion (`F15`, `F16`, `F57`). | Declare `LSApplicationQueriesSchemes` (`zoomus`, `whatsapp`) in iOS `Info.plist` and `<queries>` in `AndroidManifest.xml`. | Full Zoom Meeting SDK (adds ~180 MB binary bloat & SDK maintenance fragility — see Doc 12 ADR-03). | Gracefully falls back to browser Zoom launch if Zoom app isn't installed. |
| `local_auth` (`^2.3.0`) | Optional Face ID / Touch ID / Android BiometricPrompt quick app unlock (`F08`), particularly valuable for Staff (`ADMIN`, `SALES`, `CS`) handling financial/CRM records. | iOS `NSFaceIDUsageDescription`, Android `USE_BIOMETRIC` + `FlutterFragmentActivity`. | Custom PIN only. | Always allow password re-login fallback if biometric sensor fails. |
| `fl_chart` (`^0.70.2`) | Hardware-accelerated 120 FPS charts for Student 8-week Attendance/XP Progress (`F39`) and Admin Revenue/Duration Breakdown (`F59`). | Touch tooltips + RTL axis mirroring. | `syncfusion_flutter_charts` (proprietary commercial license — violates Rule 15). | Keep point animations <= 350ms. |
| `intl` & `timezone` | `flutter_localizations` ARB trilingual (`en`, `he`, `ar`) strings, currency formatting (`$` / `₪`), and `Asia/Jerusalem` IANA timezone math. | Initialize `tz.initializeTimeZones()` at boot. | Manual UTC offset `+2`/`+3` (**BUG-PRONE** across Israel DST transitions!). | Always use IANA `Asia/Jerusalem` zone rules. |

---

## 4. Complete Enterprise Flutter Project Folder Structure

The mobile codebase will reside in `/Users/moustafamaher/Data/Work/Freelancing/Engrew/mobile/` inside the monorepo (leaving `backend/` and `frontend/` untouched):

```text
mobile/
├── android/                          # Android Kotlin runner, Material 3 splash, Play signing, App Links
├── ios/                              # iOS Swift runner, PrivacyInfo.xcprivacy, Push/Associated Domains
├── assets/
│   ├── fonts/                        # Inter, Assistant, Heebo, Cairo (for UI + offline PDF generation)
│   ├── audio/                        # notification_chime.mp3, level_up.mp3, flip_tick.mp3
│   └── images/                       # Engrew logo vector SVGs, onboarding artwork, certificate seal SVG
├── l10n.yaml                         # Flutter gen-l10n configuration (en, he, ar)
├── pubspec.yaml
├── lib/
│   ├── main_dev.dart                 # Dev flavor entrypoint (localhost / dev tunnel)
│   ├── main_staging.dart             # Staging flavor entrypoint
│   ├── main_prod.dart                # Production entrypoint (https://backend-red-xi-76.vercel.app/api/v1)
│   ├── bootstrap.dart                # Tz init, SecureStorage install-check, Crash handler, ProviderScope
│   ├── app.dart                      # MaterialApp.router, dynamic Locale (RTL/LTR), Adaptive Theme
│   │
│   ├── l10n/                         # Trilingual ARB catalogs (parity with web locale dictionaries)
│   │   ├── app_en.arb
│   │   ├── app_he.arb
│   │   └── app_ar.arb
│   │
│   ├── core/                         # App-wide infrastructure (zero feature UI coupling)
│   │   ├── config/                   # AppEnvironment, FlavorConfig, FeatureFlags
│   │   ├── constants/                # ApiEndpoints, StorageKeys, PermissionCodes (all 74 codes)
│   │   ├── errors/                   # AppFailure (sealed Freezed union), ApiErrorParser
│   │   ├── network/
│   │   │   ├── dio_client.dart       # Singleton Dio factory + compression + timeouts
│   │   │   ├── auth_queued_interceptor.dart # Serialized 401 token refresh + logout on terminal 401
│   │   │   ├── connectivity_monitor.dart    # Network reachability stream + offline banner trigger
│   │   │   └── sse_client.dart       # Foreground SSE stream with Authorization: Bearer header
│   │   ├── storage/
│   │   │   ├── secure_token_store.dart      # Keychain / EncryptedSharedPreferences wrapper
│   │   │   ├── preferences_store.dart       # Locale, ThemeMode, Biometric toggle
│   │   │   └── database/             # Drift SQLite database (tables, DAOs, migrations, outbox)
│   │   ├── router/
│   │   │   ├── app_router.dart       # GoRouter + role-adaptive StatefulShellRoutes
│   │   │   ├── route_guards.dart     # Auth, Lockout, mustChangePw, Role & Permission guards
│   │   │   └── deep_link_handler.dart# Universal Links (/placement-test, /review/:token, notification URLs)
│   │   ├── theme/
│   │   │   ├── engrew_colors.dart    # Extracted Deep Teal (#0c4a60) & Golden Olive (#8ea53d) scales
│   │   │   ├── liquid_glass.dart     # iOS 26 translucent blur surfaces, specular borders & capsules
│   │   │   ├── material_expressive.dart # Android Material 3 Expressive ColorScheme & shapes
│   │   │   └── engrew_typography.dart# Locale-aware font families + Hebrew 700 max-weight clamp
│   │   ├── notifications/
│   │   │   ├── push_notification_service.dart  # FCM + APNs token sync with /notifications/devices
│   │   │   └── local_reminder_scheduler.dart   # 24h & 1h Asia/Jerusalem lesson alarms
│   │   └── utils/
│   │       ├── israel_time.dart      # Asia/Jerusalem formatters & dual-timezone converter
│   │       ├── drive_url_utils.dart  # Port of frontend/src/lib/driveUtils.ts
│   │       ├── haptics_and_sfx.dart  # Platform haptic patterns & optional UI audio
│   │       └── pdf_generators/       # Vector ReceiptPdfBuilder, CertificatePdfBuilder, PlacementPdfBuilder
│   │
│   ├── shared/                       # Reusable cross-feature design system widgets
│   │   ├── adaptive/                 # AdaptiveScaffoldShell, AdaptiveBottomSheet, AdaptiveDialog
│   │   ├── glass/                    # LiquidGlassIsland, LiquidGlassAppBar, SpecularCapsule
│   │   ├── media/
│   │   │   ├── engrew_adaptive_image.dart      # Handles data:image/* (LRU cache), /uploads/*, https://*
│   │   │   └── engrew_adaptive_video_player.dart # Native MP4 video_player + pooled Drive/YT InAppWebView
│   │   ├── cosmetics/
│   │   │   ├── avatar_with_frame.dart          # CustomPainter for all 15 presets + studio tokens
│   │   │   └── styled_nickname.dart            # ShaderMask shimmers/glows for all 13 presets + tokens
│   │   ├── inputs/
│   │   │   └── hebrew_nikud_keyboard_bar.dart  # Teacher 22-letter + 14-Nikud vowel accessory toolbar
│   │   └── feedback/                 # ShimmerSkeletons, EmptyStateCard, ErrorRetryView, ConfettiOverlay
│   │
│   └── features/                     # 18 Modular Feature Domains (matching M01–M18)
│       ├── explore/                  # M01: Welcome, Soundboard, Packages Catalog, Teacher Intro Reels
│       ├── auth/                     # M02: Login, Lockout Timer, ForceChangePw, Biometric Gate, Delete Account
│       ├── family/                   # M03: FamilyProfileSwitcherPill, SwitchFamilyAccountUseCase
│       ├── student_home/             # M04 & M08: Student Hub, Track Switcher, LiveLessonCountdownIsland
│       ├── wallet_and_packages/      # M05 & M06: Session Quota Rings, Coupons, Ledger, PDF Receipts
│       ├── booking/                  # M07 & M08: 1-Time & 4-Wk Regular Booking Wizard, Reschedule, Cancel
│       ├── notes_and_recordings/     # M09: StructuredNotesViewer/Editor, RecordedSessions Library
│       ├── teacher_workspace/        # M10: Teacher Today, 45-Day Slot Matrix, Batch/Copy Slots, My Students
│       ├── homework/                 # M11: Interactive Reading Solver, Teacher Catalog Assign & Review
│       ├── shorts/                   # M12: 9:16 Vertical Practice Shorts Feed
│       ├── games/                    # M13: 7 Native Interactive Game Engines + Teacher Game Builder
│       ├── store_and_leaderboard/    # M14: Cosmetics Store, Inventory, Coin History, Leaderboard, Badges
│       ├── progress_and_exams/       # M15: Level Exam Runner, 8-Wk Analytics Charts, Certificates
│       ├── placement_test/           # M16: Guest Adaptive Placement Test + Admin Submission Triage
│       ├── trials_and_feedback/      # M17: Free Trials CRM, Lesson Rating, Teacher Survey, Review Link
│       ├── notifications/            # M18a: Notification Center Inbox & Reminder Preferences
│       ├── sales_cs_crm/             # Sales Onboarding + Camera Proof Upload, CS Assisted Booking
│       └── admin_command/            # M18b: Executive KPIs, Payment Approval Queue, Users CRM, Broadcasts, Logs
```

Inside each feature (`lib/features/<feature>/`), sub-packages follow strict Clean Architecture boundaries:
```text
<feature>/
├── data/
│   ├── datasources/   # <feature>_remote_ds.dart, <feature>_local_ds.dart
│   ├── models/        # <feature>_dto.dart (.freezed.dart, .g.dart)
│   └── repositories/  # <feature>_repository_impl.dart
├── domain/
│   ├── entities/      # <feature>_entity.dart
│   ├── repositories/  # <feature>_repository.dart (abstract interface)
│   └── usecases/      # Optional multi-repository orchestrators
└── presentation/
    ├── providers/     # @riverpod AsyncNotifiers & derived selectors
    ├── screens/       # Route-level screen widgets
    └── widgets/       # Feature-scoped subcomponents
```

---

## 5. Critical Core Blueprints

### 5.1 Serialized JWT Refresh & Family-Switch Token Safety (`AuthQueuedInterceptor`)
`Dio`'s `QueuedInterceptorsWrapper` processes error interceptors **sequentially** across concurrent requests, eliminating client-side refresh stampedes and complementing backend fix `BE-04`:
1. Request interceptor attaches `Authorization: Bearer <accessToken>` from in-memory cached `SecureTokenStore`.
2. On `HTTP 401` (excluding `/auth/login`, `/auth/refresh`, and `/review-links/*`):
   - Checks if token was already rotated by a preceding queued request (compares failed request's `Bearer` token to current stored `accessToken`); if already rotated, immediately retries with the fresh token!
   - Otherwise calls `POST /api/v1/auth/refresh` with `{ refreshToken }` via a dedicated clean `Dio` instance.
   - Persists rotated `{ accessToken, refreshToken }` atomically to `SecureTokenStore` and retries the original request.
   - If `/auth/refresh` returns `401`/`403`, clears `SecureTokenStore`, disconnects SSE, unregisters device push token if reachable, and redirects `GoRouter` to `/login?reason=session_expired`.

### 5.2 Hybrid Base64 / `/uploads/` / Remote Image Renderer (`EngrewAdaptiveImage`)
Because [backend/src/utils/imageProcessor.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/utils/imageProcessor.ts) emits `data:image/webp;base64,...` on Vercel and `/uploads/...webp` on Docker/VPS:
- `EngrewAdaptiveImage(src, width, height)` inspects `src`:
  1. `null` or empty → Deterministic branded initials avatar matching `frontend/src/utils/avatar.ts`.
  2. Starts with `data:image/` → Looks up SHA-1 key in an in-memory **LRU `Uint8List` cache (capped at 100 decoded entries / 25 MB)** so `base64Decode` runs **at most once** instead of on every scroll frame, rendered via `Image.memory(..., cacheWidth: targetPx)`.
  3. Starts with `/uploads/` → Prepends configured API origin (`https://backend-red-xi-76.vercel.app`) and delegates to `CachedNetworkImage`.
  4. Starts with `http://` or `https://` → Transforms Google Drive share URLs via `DriveUrlUtils.toThumbnailUrl()` where appropriate and delegates to `CachedNetworkImage`.

### 5.3 Role-Adaptive Navigation & Deep-Link Architecture (`GoRouter`)
`appRouterProvider` watches `authSessionProvider` (`Unauthenticated`, `AuthenticatedMustChangePw`, `Authenticated(user)`):
- **`mustChangePw == true` Guard**: Forces redirect to `/auth/force-change-password` before permitting entry to any role shell (`F07`).
- **Role Home Resolution**:
  - `STUDENT` → `/student/home`
  - `TEACHER` → `/teacher/today`
  - `SALES` → `/crm/pipeline`
  - `CS` → `/crm/students`
  - `ADMIN` / `SUPER_ADMIN` → `/admin/overview`
- **Universal Links / Android App Links**:
  - `https://placementtest.engrew.com/*` or `https://engrew.com/placement-test*` → `/placement-test` (accessible whether logged in or guest).
  - `https://engrew.com/review/:token` → `/review/:token` (native `ReviewSubmissionScreen`).
  - Notification `actionUrl` payloads (e.g., `/student?tab=homework`, `/teacher?tab=schedule`, `/admin?tab=payments`) are translated by `NotificationDeepLinkMapper` into exact `GoRouter` mobile routes!
