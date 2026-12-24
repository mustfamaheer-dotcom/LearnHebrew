# 08 — SECURITY ARCHITECTURE, PERFORMANCE ENGINEERING, OFFLINE & NOTIFICATIONS

> **Standards Alignment:** OWASP Mobile Application Security Verification Standard (**MASVS v2.1** — `MASVS-STORAGE`, `MASVS-CRYPTO`, `MASVS-AUTH`, `MASVS-NETWORK`, `MASVS-PLATFORM`, `MASVS-CODE`, `MASVS-RESILIENCE`) + 60/120 FPS Flutter Impeller Performance Budget.

---

## 1. Mobile & Backend Security Architecture (OWASP MASVS)

### 1.1 Authentication, Token Storage & Refresh Lifecycle (`MASVS-AUTH` & `MASVS-STORAGE`)
- **Zero Plaintext Storage:** Passwords are NEVER stored locally under any circumstance. `accessToken`, `refreshToken`, and active family member metadata are stored exclusively in hardware-backed secure enclaves via `flutter_secure_storage`:
  - **iOS:** Keychain Services with `KeychainAccessibility.first_unlock_this_device` (prevents tokens from migrating across unencrypted iCloud/Finder backups to another device). A `firstLaunchCompleted` boolean in `SharedPreferences` triggers `secureStorage.deleteAll()` on fresh reinstall so orphaned Keychain tokens never auto-log in an uninstalled user.
  - **Android:** `EncryptedSharedPreferences` backed by Android Keystore AES-256-GCM master keys (`allowBackup="false"` and custom `data_extraction_rules.xml` excluding secure prefs and Drift DB from cloud/device-transfer backups).
- **Serialized Refresh Token Rotation:**
  - Backend hashes refresh tokens via SHA-256 (`RefreshToken.tokenHash`) with 7-day expiry ([auth.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/auth/auth.service.ts)).
  - Mobile `AuthQueuedInterceptor` serializes all `401` refresh calls so concurrent requests never race; backend fix **`BE-04`** eliminates the 60-second grace-window bug that returned an already-revoked `oldToken`.
- **Family Profile Switch Isolation (`BE-03`):**
  - Fixing `POST /api/v1/students/family/switch/:targetUserId` to mint a dedicated `{ token, refreshToken, user }` ensures child sessions maintain cryptographic continuity across token refreshes without reverting to parent identity.
- **Account Lockout & Mandatory Password Change:**
  - Mobile enforces server `HTTP 429` (`retryAfterSeconds`, 5 failed attempts → 15m lock) with a live countdown and enforces `user.mustChangePw == true` via a non-bypassable `GoRouter` guard (`S09`).
- **Logout & Revocation Cleanup:**
  - `Sign Out` executes an atomic 4-step teardown: (1) `DELETE /api/v1/notifications/devices/:fcmToken` (`BE-06`), (2) `POST /api/v1/auth/logout` with `{ refreshToken }`, (3) `SecureTokenStore.clear()` + Drift user-scoped tables wipe + `PaintingBinding.instance.imageCache.clear()`, and (4) `SseClient.disconnect()`.

### 1.2 API Authorization, Transport & Zero-Secret Binary (`MASVS-NETWORK` & `MASVS-CRYPTO`)
- **No Secrets in Client Binary:** Zero database URLs, JWT secrets, Firebase Admin keys, or `CRON_SECRET` values are ever compiled into Dart (`--dart-define` holds only public API base URLs and public Firebase client IDs). Backend **`BE-01`** removes hardcoded fallback secrets from `backend/src/config/env.ts` and `render.yaml`.
- **Elimination of SSE Query-String Token Leak:**
  - Browser `EventSource` forced the web app (`NotificationBell.tsx`) to pass `?token=<jwt>` in the URL, leaking JWTs into proxy/access logs. Flutter's `Dio` streaming client connects to `GET /api/v1/notifications/stream` using standard **`Authorization: Bearer <accessToken>` headers**!
- **TLS 1.2+ / Certificate Validation:**
  - Strict HTTPS-only transport (`NSAllowsArbitraryLoads = false` on iOS; `cleartextTrafficPermitted="false"` in Android `network_security_config.xml` for `staging`/`prod`).
  - Standard OS Trust Store validation is enforced by default (avoiding brittle leaf-cert pinning against Vercel's auto-rotating Let's Encrypt 60-day certificates, which could brick live apps; optional SPKI root CA pinning can be enabled once custom domain TLS lifecycle is fixed).
- **Backend RBAC & IDOR Hardening (`BE-05`):**
  - Client UI hides unauthorized tabs via `user.permissions`, **never** as a substitute for backend guards. `BE-05` closes the 5 identified backend IDOR/role gaps (`GET /users/:id`, `PUT /users/:id/notification-preferences`, `GET /users/:id/family`, `GET /students`, `PATCH /students/:id/level`) and strips `correctAnswer` from `GET /level-exams` for `STUDENT` callers.

### 1.3 WebView, File Upload, Deep-Link & Platform Protections (`MASVS-PLATFORM` & `MASVS-RESILIENCE`)
- **Hardened `InAppWebView` Sandbox (Drive & YouTube Recordings/Shorts):**
  - `javaScriptCanOpenWindowsAutomatically: false`, `allowFileAccessFromFileURLs: false`, `allowUniversalAccessFromFileURLs: false`, `isInspectable: kDebugMode`.
  - Strict navigation allowlist in `shouldOverrideUrlLoading`: permits only `https://drive.google.com`, `https://docs.google.com`, `https://*.googlevideo.com`, `https://www.youtube.com`, and `https://www.youtube-nocookie.com`; blocks and logs any unexpected third-party redirect.
- **Secure Image & Receipt File Handling:**
  - Camera/Photo uploads validate magic bytes, downscale to `<= 1200×1200` WebP via `flutter_image_compress` (which **strips EXIF GPS location metadata** before leaving the device!), enforce `<= 1.2 MB` for profile avatars and `<= 8 MB` for payment proofs, and write temporary files only to `getTemporaryDirectory()` with immediate post-upload deletion.
  - Note: Mobile never uploads raw PDFs to `POST /api/v1/payments` (avoiding Sharp Alpine PDF crash in `payments.controller.ts:36`), prompting image capture/photo selection instead.
- **Deep-Link Validation:**
  - `GoRouter` validates UUID path parameters (`RegExp` v4 UUID) and review tokens before dispatching API calls, preventing path-traversal or open-redirect injection from crafted Universal Links.
- **Biometrics, App-Switcher Privacy & Anti-Tampering:**
  - Optional `local_auth` biometric lock (`Face ID` / `Touch ID` / `BiometricPrompt`) with automatic re-lock after 5 minutes in background for `ADMIN`, `SUPER_ADMIN`, `SALES`, and `CS` roles.
  - iOS/Android App-Switcher Snapshot Masking blurs financial screens (`Payment Approval Queue`, `Student Wallet Receipts`, `Users CRM`) when backgrounded.
  - Release builds compile with `--obfuscate --split-debug-info=build/symbols`, strip all `debugPrint`/`Logger` statements via `kReleaseMode` guards, and monitor dependency CVEs via `osv-scanner` / GitHub Dependabot.
  - *Root/Jailbreak Stance*: Do **not** block rooted/jailbroken learners (language-learning apps that hard-block custom Android ROMs suffer 1-star reviews and false positives); instead rely on strict server-side RBAC, rate-limiting, and anti-farming ledger math.

---

## 2. 60/120 FPS Performance Engineering Plan

| Subsystem | Bottleneck Risk Identified in Codebase | Mobile Optimization Strategy |
| :--- | :--- | :--- |
| **Base64 WebP Avatars & Proofs** | Vercel backend returns inline `data:image/webp;base64,...` strings on `/users`, `/payments`, and `/games/leaderboard`. Decoding Base64 on every `ListView` scroll frame drops frames below 30 FPS. | 1. **`EngrewAdaptiveImage` LRU Decoded Cache**: Hashes data URI → caches decoded `Uint8List` in RAM + sets `cacheWidth: (logicalWidth * devicePixelRatio).round()`.<br>2. **Backend `BE-08`**: Optional `?page=&limit=&compactMedia=true` strips heavy Base64 `screenshotUrl` blobs from payment list endpoints until opened in detail inspector. |
| **iOS 26 Liquid Glass Blur (`BackdropFilter`)** | Stacking multiple live `BackdropFilter` layers causes GPU overdraw on mid-range devices. | **Max 2 active `BackdropFilter` layers per viewport** (Top App Bar + Floating Bottom Tab Island), each wrapped in `RepaintBoundary`. List cards use opaque/tinted gradient fills (`0` blur passes), automatically disabling blur if FPS dips or OS Reduce Transparency is active. |
| **Shorts 9:16 Vertical Video Feed (`S19`)** | Mounting 10 `InAppWebView` instances for Google Drive `/preview` shorts crashes iOS WebKit Jetsam memory limits (~150 MB/WebView). | **Single-Controller Theater Pool**: Only the **currently settled page (`index == currentPage`)** mounts the active `video_player` or `InAppWebView`; `index - 1` and `index + 1` pre-render lightweight cached Drive thumbnails (`sz=w1000`), delivering instant 120 FPS vertical swipes under 140 MB total RAM! |
| **Riverpod Widget Rebuilds** | Large dashboard objects (`GET /students/:id/dashboard`) triggering full-screen rebuilds on timer ticks. | `LiveLessonCountdownIsland` isolates its 1-second `Timer.periodic` inside a leaf `ConsumerStatefulWidget`; sibling widgets subscribe via `ref.watch(dashboardProvider.select((d) => d.sessionBalances))`. |
| **Large Lists (CRM, Leaderboard, Logs)** | `GET /users` returns up to 250 nested user graphs. | Virtualized `SliverList.builder` with fixed `itemExtent` where uniform + 300ms debounced search + paginated `?page=&limit=30` (`BE-08`). |
| **Cold Startup (`< 1.2s` Target)** | Blocking `main()` on Firebase, Drift SQLite, or network calls. | Frame-0 renders branded splash → cached dashboard shell immediately while `SharedPreferences` & `timezone` init synchronously (<25ms); Drift SQLite, FCM token sync, and `/auth/me` refresh run non-blocking after first frame. |

---

## 3. Offline & Connectivity Strategy

### 3.1 Feature Offline Classification Matrix
> **Golden Rule:** Never allow offline mutations on shared financial balances or live teacher time slots (`TimeSlot` / `Lesson`), where concurrent web bookings would cause double-booking conflicts!

| Classification | Platform Features Included | Technical Behavior |
| :--- | :--- | :--- |
| **1. Online-Only (Strict Transactional)** | Login/Refresh (`F05–F07`), Family Switch (`F12`), Lesson Booking/Reschedule/Cancel (`F17–F20`), Coupon & Store Redemption (`F21`, `F36`), Formal Level Exams & Placement Test (`F38`, `F44`), Teacher Slot Matrix Edits (`F48`), Payment Uploads & Approvals (`F56`, `F60`), Admin CRM Mutations (`F61–F65`). | Requires live API reachability; displays clear glass offline pill & disables submit button with instant auto-enable when `ConnectivityMonitor` detects recovery. |
| **2. Offline-Readable (Drift SQLite + Disk Cache)** | Student Home & Upcoming Schedule + Zoom Links (`F14`, `F15`), **Structured Lesson Notes & Vocab (`F24`)**, Homework Reading Passages (`F26`), **Flashcard & Game Decks (`F29–F34`)**, Session Wallet Ledger & Cached PDF Receipts/Certificates (`F22`, `F23`, `F40`), Teacher Today Schedule (`F33`), Explore Soundboard (`F02` via OS offline `flutter_tts`). | `Stale-While-Revalidate` repository pattern: serves Drift SQLite snapshot immediately (`0ms`), fetches fresh API data in background, and updates UI seamlessly if changed. |
| **3. Offline-Editable (Local Draft Persistence)** | Homework in-progress answers (`S18`), Teacher `StructuredNotes` drafts (`S37`), Teacher Custom Game Builder drafts (`S40`), Post-Lesson Rating draft (`S32`). | Auto-saved every 2 seconds to Drift `local_drafts` table keyed by `(activeUserId, entityId)` so zero work is lost on subway/elevator drops or OS process death. |
| **4. Background Sync Outbox (Safe Idempotent Queue)** | Completed Practice Game play results (`POST /games/:id/play`), Short like/bookmark toggles (`POST /shorts/:id/interact`), Notification `markRead` (`PATCH /notifications/:id/read`). | Queued in Drift `sync_outbox` with client timestamp & exponential backoff (`2s, 5s, 15s, 60s`); flushed FIFO on reconnect. Because backend `games.service.ts` uses delta XP math (`max(0, potential - priorEarned)`), replaying an outbox game session is naturally idempotent against XP farming! |

### 3.2 Cache Invalidation & Conflict Resolution
- **Cache Scopes & TTLs:** All Drift tables include `ownerUserId` (active family learner ID) and `cachedAt`. Dashboard/Wallet caches soft-expire after `60s`, Games/Notes catalogs after `24h`, and are hard-purged on `Sign Out` or `Account Deletion`.
- **Conflict Resolution:** **Server Wins** for all authoritative entities (`Lesson`, `StudentSessionBalance`, `Homework.status`). If a local Teacher Notes draft conflicts with a newer `Lesson.updatedAt` edited on the website, the editor prompts: *"Updated on Web at HH:MM — Keep Mobile Draft or Load Web Version?"*.

---

## 4. Native Mobile Capabilities Assessment (Phase 6 — Section 17)

Every hardware capability is strictly justified; zero superfluous OS permissions are requested:

| Native Capability | Verdict | Features Powered | Permission & Privacy Implementation |
| :--- | :---: | :--- | :--- |
| **Push Notifications (FCM / APNs)** | **REQUIRED** | Lesson bookings, cancellations, payment approvals, homework, broadcasts (`F46`) | Runtime opt-in (`UNUserNotificationCenter` / Android 13 `POST_NOTIFICATIONS`) prompted contextually after first login, not cold launch. |
| **Local Scheduled Notifications** | **REQUIRED** | Offline-resilient 24h & 1h pre-lesson reminders (`F46`, `F47`) | Same notification permission; uses non-restricted `inexactAllowWhileIdle` / standard calendar triggers (avoids Google Play restricted `USE_EXACT_ALARM` rejection!). |
| **Text-to-Speech (`AVSpeechSynthesizer` / Android TTS)** | **REQUIRED** | Hebrew/English/Arabic pronunciation in Flashcards, Games, Notes & Soundboard (`F02`, `F24`, `F29`, `F32`, `F33`) | **Zero OS permission required.** |
| **Camera** | **REQUIRED** | Avatar photo capture (`F11`) & Sales wire-transfer receipt capture (`F56`) | `NSCameraUsageDescription` / Android camera intent; requested only when user taps *"Take Photo"*. |
| **Photo Library Picker** | **REQUIRED** | Picking existing avatar or bank-transfer screenshot (`F11`, `F56`) | Uses **iOS `PHPickerViewController` & Android System Photo Picker** — **zero broad `READ_MEDIA_IMAGES` permission required on Android 13+!** |
| **Audio & Video Playback** | **REQUIRED** | Shorts (`F28`), Recorded Sessions (`F25`), Teacher Intro Reels (`F04`), Notes Audio Clips (`F24`) | **Zero OS permission required** (`AVAudioSessionCategoryPlayback`). |
| **Native Share Sheet & PDF Export** | **REQUIRED** | Sharing PDF Receipts (`F23`), Certificates (`F40`, `F44`), Shorts (`F28`), Teacher Links (`F48`) | **Zero OS permission required** (`UIActivityViewController` / Android `ACTION_SEND`). |
| **Universal Links & Android App Links** | **REQUIRED** | Opening `/placement-test`, `/review/:token`, and notification deep links natively (`F43`, `F44`, `F46`) | Associated Domains (`applinks:engrew.com`, `applinks:placementtest.engrew.com`) & `assetlinks.json`. |
| **Native Calendar Integration** | **REQUIRED** | 1-tap adding booked lessons + Zoom link to Apple/Google Calendar (`F16`) | Uses system Calendar add-event sheet (`add_2_calendar` / `NSCalendarsWriteOnlyAccessUsageDescription` on iOS 17+ — zero read access to user's private calendar!). |
| **Haptics & Clipboard** | **REQUIRED** | Game feedback, booking confirmation, copying vocab phrases (`F24`, `F29–F34`) | **Zero OS permission required** (`UIImpactFeedbackGenerator` / Android `HapticFeedbackConstants`). |
| **Biometric Authentication** | **OPTIONAL** | Quick Face ID / Touch ID / Fingerprint unlock (`F08`) | `NSFaceIDUsageDescription` / `USE_BIOMETRIC`, opt-in toggle in Profile Settings. |
| **File Picker (Documents)** | **OPTIONAL** | Optional fallback if a student/sales rep picks an image saved in Files/iCloud Drive | System `UIDocumentPickerViewController` / Android SAF (**zero storage permission**). |
| **Microphone (Speech Recognition)** | **UNNECESSARY (v1)** | Verified `FlashcardGame.tsx` uses TTS listening + self-grade (`PRONUNCIATION`), not server ASR | **Omitted** — avoids `NSMicrophoneUsageDescription` / `RECORD_AUDIO` privacy friction. (Can be revisited in v2 AI Pronunciation Coach). |
| **GPS / Location Services** | **UNNECESSARY** | All scheduling uses `Asia/Jerusalem` IANA timezone (`timeUtils.ts`), never GPS | **Strictly prohibited** — zero location permissions in manifests. |
| **Background Fetch / WorkManager** | **OPTIONAL (Minimal)** | Flushing Drift `sync_outbox` typically completes on foreground resume / FCM wakeup | Avoid battery-draining background services unless outbox items remain pending. |

---

## 5. Unified Notification Architecture (Phase 6 — Section 18)

### 5.1 Investigation of Existing Infrastructure (`VERIFIED`)
1. `backend/src/modules/notifications/notifications.service.ts` persists `Notification` rows (`category`: `LESSON`, `REMINDER`, `HOMEWORK`, `RECORDING`, `GAMIFICATION`, `SYSTEM`; `priority`: `LOW..URGENT`; bilingual `titleEn`/`titleHe`, `bodyEn`/`bodyHe`, `actionUrl`) and broadcasts over Redis Pub/Sub (`engrew:notifications:bus`) to active SSE connections (`GET /api/v1/notifications/stream`).
2. **Two Verified Gaps Addressed by `BE-06`:**
   - **No Mobile Push Transport Exists Yet:** SSE disconnects when iOS/Android suspends the app. Adding **Firebase Cloud Messaging (`firebase-admin` HTTP v1)** inside `notificationService.createNotification()` delivers native **Android FCM** and **iOS APNs** pushes at **$0 cost**.
   - **6 Direct Prisma Bypass Sites + Serverless Cron Gap:** Six service calls (e.g., `payments.service.ts`, `users.service.ts` bonus lesson) currently call `prisma.notification.create` directly instead of `notificationService.createNotification()`, bypassing real-time fan-out, and Vercel Serverless (`api/index.ts`) does not run `startReminderJob()`. Routing those 6 sites through `notificationService`, configuring a Vercel Cron / GitHub Action every 10m to hit `/api/v1/notifications/reminders/trigger-check`, AND scheduling on-device `flutter_local_notifications` alarms guarantees 100% reminder reliability!

### 5.2 End-to-End Lifecycle & Routing
```mermaid
flowchart TD
    Event["Backend Event\n(Booking, Approval, HW, Broadcast, Reminder)"] --> NSvc["NotificationService.createNotification()"]
    NSvc --> CheckPref{"Check UserNotificationPreference\n(inAppEnabled & !mutedCategories.contains(cat))"}
    CheckPref -- "Muted" --> Skip["Skip Dispatch"]
    CheckPref -- "Allowed" --> Persist["1. Save Notification in PostgreSQL"]
    Persist --> RedisBus["2. Publish to Redis engrew:notifications:bus\n-> Active Foreground Dio SSE Stream"]
    Persist --> FCM["3. Dispatch FCM HTTP v1 to UserDeviceTokens\n-> Android FCM & iOS APNs (Background / Terminated)"]

    RedisBus --> FG["App in Foreground:\nIn-App Liquid Glass Toast + Crystal Chime\n+ Badge Increment (No duplicate OS banner)"]
    FCM --> BG["App Background / Terminated:\nOS Push Banner -> Tap -> DeepLinkMapper -> GoRouter Screen"]
```

- **Device Token Registration & Refresh:** On login, family profile switch (`BE-03`), and `FirebaseMessaging.instance.onTokenRefresh`, Flutter calls `POST /api/v1/notifications/devices` `{ token, platform: 'ios'|'android', deviceId, locale: user.languagePref }` (so backend selects `titleHe`/`bodyHe` for `he` users and `titleEn`/`bodyEn` otherwise).
- **Deep-Link Mapping (`actionUrl` → Mobile Route):**
  - `LESSON` / `REMINDER` → `/student/lessons` or `/teacher/today`
  - `HOMEWORK` → `/student/practice/homework` or `/teacher/homework`
  - `RECORDING` → `/student/recordings`
  - `GAMIFICATION` → `/student/store` or `/student/leaderboard`
  - Admin `Payment` alert → `/admin/payments`
- **Logout Cleanup:** `DELETE /api/v1/notifications/devices/:token` + `flutterLocalNotificationsPlugin.cancelAll()` ensures a logged-out device never receives another family member's or staff member's notifications!
