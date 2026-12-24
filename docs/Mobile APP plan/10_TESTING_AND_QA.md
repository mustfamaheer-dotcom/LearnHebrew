# 10 — COMPLETE TESTING, QUALITY ASSURANCE & COMPATIBILITY STRATEGY

> **QA Mandate:** Guarantee functional accuracy across all 68 features and 6 roles, zero regressions or data corruption on the shared PostgreSQL production database used simultaneously by the React website, 60/120 FPS responsiveness, and full trilingual (`en`, `he`, `ar`) accessibility.

---

## 1. Multi-Layer Testing Pyramid

| Test Layer | Tooling | Target Coverage / Gate | Scope |
| :--- | :--- | :---: | :--- |
| **1. Unit & Domain Logic** | `flutter_test`, `mocktail` | **>= 90%** | `IsraelTime` (`Asia/Jerusalem` DST math), `ApiErrorParser`, `StructuredNotesCodec` (JSON vs legacy plain text), `DriveUrlUtils`, `AvatarFrameTokenParser`, `CleanTargetText` anti-leak regex, `NotificationDeepLinkMapper`. |
| **2. Riverpod Provider & Repository** | `ProviderContainer`, `http_mock_adapter` (`Dio`), in-memory `Drift` (`NativeDatabase.memory()`) | **>= 85%** | All 18 feature repositories (verifying exact wrapped `{ lessons }` vs bare `Payment[]` JSON parsing!), `AuthQueuedInterceptor` concurrent 401 refresh serialization, `SwitchFamilyAccountUseCase`, offline `SyncOutbox` retry & idempotency. |
| **3. Widget & Golden Visual Matrix** | `flutter_test`, `alchemist` / golden assertions | **100% of Shared Components + Top 20 Screens** | Matrix of **`[Light, Dark]` × `[en (LTR), he (RTL), ar (RTL)]` × `[iOS Liquid Glass, Android M3]`** + `textScaler: 1.35` overflow verification. |
| **4. API Contract & Non-Breaking Backend Tests** | Backend `jest` + `supertest` against staging DB | **100% of `BE-01`..`BE-08` + Critical Mutations** | Validates that every backend enhancement keeps existing web response shapes byte-compatible while closing IDOR, Express 4 async error, and family refresh-token gaps. |
| **5. End-to-End Integration (`E2E`)** | `integration_test` on iOS Simulator & Android Emulator | **12 Critical Role Workflows** | Full UI-to-Staging-API journeys across Guest, Student, Parent/Child, Teacher, Sales, CS, and Admin. |
| **6. Manual Physical Device, Accessibility & Chaos QA** | Physical iPhone/iPad/Pixel/Samsung + DevTools + Charles/Proxyman | **Mandatory Pre-Release Sign-Off** | Airplane-mode mid-submission, 3G throttling, Zoom/WhatsApp/Calendar app handoffs, APNs/FCM terminated push tap, VoiceOver/TalkBack, and Web↔Mobile simultaneous race testing. |

---

## 2. Feature-by-Feature Critical Test Scenarios & Acceptance Criteria

### 2.1 Authentication, Lockout, Family Switching & Authorization
1. **Brute-Force Lockout (`F05`)**: Enter wrong password 5 times → Verify attempts `1..4` show exact `remainingAttempts`; attempt `5` returns `HTTP 429` and displays live `15:00` countdown disabling submit; verify web and mobile reflect the exact same `lockedUntil` state.
2. **Mandatory Password Change (`F07`)**: Log in as newly converted trial/placement student (`mustChangePw: true`) → Verify `GoRouter` blocks deep-linking to `/student/home` and forces `S09`; change password → verify immediate unlock into dashboard.
3. **Concurrent 401 Refresh Storm (`F06` & `BE-04`)**: Force expired `accessToken` while firing 6 parallel dashboard requests (`/dashboard`, `/my-exams`, `/shorts`, `/notifications`, `/my-coins`, `/family/profiles`) → Verify `AuthQueuedInterceptor` sends **exactly 1** `POST /auth/refresh` request and all 6 calls succeed `200` without logging the user out.
4. **Parent → Child Family Switch Continuity (`F12` & `BE-03`)**: Log in as Parent → Switch to Child A → Force `accessToken` expiry → Pull to refresh → Verify `/auth/refresh` rotates Child A's `refreshToken` and `GET /auth/me` remains **Child A** (never reverting to Parent!). Verify Drift cached homework/notes belong strictly to Child A.
5. **Authorization & IDOR Prevention (`BE-05`)**: Using Student A's bearer token, attempt `GET /students/<StudentB_UUID>/dashboard`, `GET /users/<Admin_UUID>`, `PATCH /students/<StudentA_UUID>/level`, and inspect `GET /level-exams` raw JSON → Verify `403 Forbidden` on unauthorized routes and zero `correctAnswer` fields in exam list payload.

### 2.2 Booking, Timezone Coherency, Rescheduling & Shared Web↔Mobile Consistency
6. **`Asia/Jerusalem` Cross-Timezone Accuracy (`F17`)**: Set device OS timezone to `America/New_York` (`UTC-5`) or `Europe/London` → Book a teacher's `18:00` Israel Time slot → Verify `POST /lessons` sends the exact UTC ISO timestamp matching `18:00 Asia/Jerusalem`, and both the React Website and Flutter App display `06:00 PM (Israel Time)` identically!
7. **Web ↔ Mobile Double-Booking Race (`F17`)**: Open the exact same available slot on React Web (Student A) and Flutter Mobile (Student B) → Tap `Confirm Booking` simultaneously → Verify one succeeds (`201`) with `-1` balance deduction and the second receives `409 Conflict` with **zero** balance deduction and automatic slot-grid refresh.
8. **4-Week Regular Weekly Cap (`F18`)**: Verify students on `<8`, `8–11`, `12–15`, and `>=16` lesson packages are capped at `1`, `2`, `3`, and `4` weekly regular slots respectively (`4`, `8`, `12`, `16` total lessons booked).
9. **Cancellation Atomic Refund (`F20`)**: Cancel a `SCHEDULED` 40-minute lesson on mobile → Verify `StudentSessionBalance(40m)` increments `+1`, `SessionBalanceLedger` records `LESSON_REFUND`, `TimeSlot` reopens on web immediately, and local scheduled 24h/1h notifications for that lesson ID are cancelled.

### 2.3 Classroom, Notes, Homework, Shorts, Games & Store Cosmetics
10. **Web ↔ Mobile Structured Notes Round-Trip (`F24`, `F51`)**: Author notes on Mobile using `HebrewNikudKeyboardBar` (with Nikud vowels, vocab rows, highlights, and audio URL) → Open on React Website `StructuredNotesViewer` → Verify 100% identical rendering; edit on Web → pull-to-refresh on Mobile → verify clean update & offline availability in Airplane Mode.
11. **Interactive Reading Homework Auto-Grading (`F26`)**: Open `PENDING` template homework → Verify network response contains zero `correctAnswer` values → Submit answers → Verify instant score ring, `+XP` award, teacher notification, and answer explanation reveal.
12. **Level A1 Quiz Anti-Leak & Anti-Farming XP/Coins (`F29`–`F34`)**:
    - Switch app UI locale to **Hebrew (`he`)** and open an `A1` Hebrew Quiz for an Arabic-native student → Verify question prompts stay in Arabic/English so the Hebrew answer is never leaked.
    - Play game #1 scoring `60%` (earns e.g. `6 XP`), replay same game scoring `55%` (earns **`0 XP`**), replay scoring `100%` (earns only the remaining delta + `25` perfection bonus), and cross a `100 XP` boundary → Verify `+10 Coins` minting notification.
13. **Store Cosmetics Parity (`F36`, `F37`)**: Equip `frame-rainbow-legendary` and `nick-golden-shimmer` (plus a custom Studio-token item) on Mobile → Verify live rendering on Mobile Navbar/Leaderboard AND on React Website `Navbar`/`Leaderboard`.

### 2.4 Staff Workflows, Offline Resilience, Security & Accessibility
14. **Sales Camera Proof → Admin Mobile Approval → Student PDF Receipt (`F56`, `F60`, `F23`)**: Capture receipt photo on Android Sales device (verify EXIF GPS stripped & `.heic`/`.jpg` compressed to WebP) → Approve on iOS Admin device → Verify Student receives push notification, updated session quota ring, and generates a crisp Hebrew/Arabic/English vector PDF receipt.
15. **Network Interruption & Offline Sync**: Turn on Airplane Mode mid-game → Complete game → Verify saved to Drift `SyncOutbox` with offline toast → Disable Airplane Mode → Verify automatic background sync credits XP once without duplicate replay.
16. **Accessibility (`WCAG 2.1 AA` / `flutter_a11y_agent` Standards)**:
    - Screen readers (**iOS VoiceOver** & **Android TalkBack**) announce semantic labels on all icon-only buttons, slot states (`"09:00 AM, Available, double-tap to select"`), Flashcard flip states, and custom-painted `AvatarWithFrame` / `fl_chart` summaries.
    - Font scaling up to **`1.35x–2.0x`** produces zero `RenderFlex overflowed` warnings; OS **Reduce Motion** & **Reduce Transparency** disable conic ring rotations, confetti bursts, and glass blurs cleanly.

---

## 3. Device, Display & OS Compatibility Matrix

### 3.1 Minimum & Target OS Versions
| Platform | Minimum Supported OS | Target SDK / Deployment | Technical Justification |
| :--- | :---: | :---: | :--- |
| **iOS / iPadOS** | **iOS 16.0+** | **iOS 18 / 26 SDK** (Xcode 16+) | Covers **>97%** of active iPhones/iPads; required for first-class Flutter **Impeller Metal** performance, modern `PHPicker`, Lock Screen / Live Activity APIs, and smooth `BackdropFilter` Liquid Glass shaders. |
| **Android** | **Android 8.0 (API 26)+** | **`compileSdk 35` / `targetSdk 35`** (Android 15+) | Covers **>98.5%** of active Google Play devices; required for hardware-backed Keystore AES-GCM, Notification Channels, adaptive icons, andImpeller Vulkan/OpenGLES rendering while satisfying Google Play's mandatory API 35+ target requirement. |

### 3.2 Viewport, Safe Area & Hardware Adaptation Standards
- **Notches, Dynamic Island & Edge-to-Edge System Bars:**
  - Android calls `SystemChrome.setEnabledSystemUiMode(SystemUiMode.edgeToEdge)` with transparent status/navigation bars (`SystemUiOverlayStyle`).
  - Floating iOS Liquid Glass Tab Island & sticky bottom CTAs pad dynamically by `MediaQuery.viewPaddingOf(context).bottom + 12`.
  - Top headers and Shorts video overlays clear `MediaQuery.paddingOf(context).top` so Dynamic Island and camera cutouts never occlude timers, close buttons, or track pills.
- **Keyboard Resizing & Hebrew Nikud Accessory Bar:**
  - Forms and `StructuredNotesEditor` use `SingleChildScrollView` / `CustomScrollView` with `resizeToAvoidBottomInset: true` and dock `HebrewNikudKeyboardBar` flush above `MediaQuery.viewInsetsOf(context).bottom` without covering the active cursor line.
- **Orientation Policy:**
  - **Portrait-Primary** on compact phones (`< 600dp`) for consistent 1-handed ergonomics and 9:16 Shorts theater, **dynamically unlocking Landscape** whenever fullscreen video playback (`RecordedSession` / `Teacher Intro Video`) is entered!
  - **All Orientations (`Portrait` + `Landscape`) unlocked** on iPads and Android Tablets (`>= 600dp`) to satisfy Apple iPad multitasking guidelines and enable split-pane Reading Passage / Teacher Calendar layouts.
