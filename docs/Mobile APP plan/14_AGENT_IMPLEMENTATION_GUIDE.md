# 14 — CODING AGENT IMPLEMENTATION GUIDE & OPERATING PROTOCOL

> **Target Audience:** The senior Flutter & Full-Stack AI Coding Agent (or engineering team) executing the approved Engrew Mobile Application Plan.
>
> **STOP RULE:** Do **NOT** execute any step in this guide until the project owner explicitly approves the 14-document plan in `/Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile APP plan/`.

---

## 1. Golden Non-Regression Rules (Read Before Writing a Single Line of Code)

1. **Protect the Live Web Platform (`frontend/` & `backend/`):**
   - Never modify any file in `frontend/` (except adding static `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` in Phase 17).
   - In `backend/`, implement **only** the 8 approved, strictly additive/non-breaking tasks (`BE-01` through `BE-08` in [03_BACKEND_API_ANALYSIS.md](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile%20APP%20plan/03_BACKEND_API_ANALYSIS.md)).
   - **Never alter existing JSON response envelopes** (keep wrapped `{ lessons }`, `{ users }`, `{ packages }` and bare `Level[]`, `Payment[]`, `StoreItem[]` shapes 100% intact; adapt to them in Flutter's `data/models/*_dto.dart`!).
2. **Isolate All Mobile Source Code in `/mobile`:**
   - Create the Flutter project at `/Users/moustafamaher/Data/Work/Freelancing/Engrew/mobile/`.
   - Add `/mobile/build/`, `/mobile/.dart_tool/`, and platform build artifacts to `.gitignore`.
3. **Zero Credential Exposure:**
   - Never read, echo, commit, or embed secrets from `Private/`, `.env*`, Firebase Admin keys, or upload keystores. Pass public flavor URLs via `--dart-define-from-file=config/prod.json` (containing only non-secret public endpoints).

---

## 2. Mandatory Technical Invariants (Prevent Subtle Platform Bugs)

Every feature PR/slice MUST adhere to these **8 Engrew Platform Invariants**:

1. **Timezone Invariant (`Asia/Jerusalem`):**
   - Never format or construct `TimeSlot` or `Lesson` times using `DateTime.now()` device-local timezone! Always convert through `IsraelTime` (`tz.getLocation('Asia/Jerusalem')`) in 12-hour `hh:mm a` format, matching [frontend/src/lib/timeUtils.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/lib/timeUtils.ts).
2. **UUID Student Parameter Invariant (Never Pass `'me'` to `/students/:id/*`):**
   - `backend/src/modules/students/students.router.ts` applies `validateUuidParam('id')`. Always pass `currentUser.id` (or `currentUser.studentProfile.id`), **never** the literal string `'me'` (note: `/users/me/notification-preferences` DOES accept `'me'`, whereas `/students/:id/*` requires a v4 UUID).
3. **Hebrew Typography Optical Invariant:**
   - Whenever `Localizations.localeOf(context).languageCode == 'he'` (or rendering Hebrew script strings), clamp font weight to **`<= FontWeight.w700`** and apply `letterSpacing: 0.15`, `height: 1.45` so Nikud diacritics and internal Hebrew glyph counters never collapse ([frontend/src/index.css](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/index.css#L30-L77)).
4. **Hybrid Image Invariant (`EngrewAdaptiveImage`):**
   - Never pass `user.avatarUrl` or `payment.screenshotUrl` directly into `Image.network` or `CachedNetworkImage`! Always render through `EngrewAdaptiveImage`, because Vercel returns `data:image/webp;base64,...` while VPS returns `/uploads/...webp`.
5. **Upload Size & Format Invariant:**
   - `PATCH /api/v1/auth/profile` runs behind `express.json({ limit: '2mb' })` → compress Base64 WebP avatars to **`<= 800×800`, quality `80` (`< 900 KB` JSON)**.
   - `POST /api/v1/payments` uses Multer `multipart/form-data` (`screenshot` field) piped into `sharp()` → always compress camera/gallery photos (including iOS `.heic`) to **WebP/JPEG `<= 1200×1200`** (`< 2 MB`) and never send raw `.pdf` buffers to `sharp()`.
6. **Single-WebView Pool Invariant:**
   - Never instantiate multiple `InAppWebView` widgets inside a `ListView` or `PageView` (`Shorts` / `RecordedSessions`). Mount at most **1** active `InAppWebView` on the settled item and pre-render cached thumbnails on neighboring items.
7. **SSE Header Auth Invariant:**
   - Connect to `GET /api/v1/notifications/stream` using `Dio` (`ResponseType.stream`) with `Authorization: Bearer <accessToken>` header — never append `?token=` in query parameters.
8. **Store Policy Invariant:**
   - Keep Gamification Coins 100% free-earned (`100 XP → 10 Coins`), label session packages clearly as **1-on-1 Live Private Tutoring via Zoom** (Guideline 3.1.3(d)), and never embed external web payment links or pricing claims like `"Free"` in store metadata.

---

## 3. Incremental Slice-by-Slice Execution Loop

Execute the roadmap in [09_IMPLEMENTATION_ROADMAP.md](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile%20APP%20plan/09_IMPLEMENTATION_ROADMAP.md) one vertical slice at a time using this exact verification loop:

### Step A — Before Coding a Slice
1. Re-read the target module's endpoint contract in [03_BACKEND_API_ANALYSIS.md](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile%20APP%20plan/03_BACKEND_API_ANALYSIS.md), Prisma model fields in [04_DATABASE_AND_DATA_FLOW.md](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile%20APP%20plan/04_DATABASE_AND_DATA_FLOW.md), and UI/UX screen spec in [07_SCREEN_SPECIFICATIONS.md](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile%20APP%20plan/07_SCREEN_SPECIFICATIONS.md).
2. Inspect the corresponding backend `*.controller.ts` / `*.service.ts` file if any field nullability is uncertain — **never guess JSON field names**.

### Step B — Build the Slice (Bottom-Up inside `lib/features/<feature>/`)
1. **DTO & Domain Entity (`@freezed`)** → Run codegen:
   ```bash
   cd mobile && dart run build_runner build --delete-conflicting-outputs
   ```
2. **Remote & Drift Local DataSource + Repository Implementation** (with unit test against real captured JSON fixture).
3. **Riverpod `@riverpod` `AsyncNotifier` ViewModel** (using `autoDispose` and granular `.select()` helpers).
4. **Adaptive Presentation Screen & Widgets** (verifying `en` LTR + `he`/`ar` RTL + Light/Dark + iOS Liquid Glass / Android M3 + Loading/Empty/Error states).

### Step C — Mandatory Verification Gate After Every Slice
Run all checks chained in a single shell command before marking any checklist item `[x]` in [13_MASTER_IMPLEMENTATION_CHECKLIST.md](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/docs/Mobile%20APP%20plan/13_MASTER_IMPLEMENTATION_CHECKLIST.md):

```bash
# 1. If Phase 3 backend files were touched: verify TypeScript compile & frontend build remain 100% intact
cd /Users/moustafamaher/Data/Work/Freelancing/Engrew/backend && npm run build && \
cd /Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend && npm run build

# 2. For every Flutter mobile slice: format, static analysis (0 warnings), and test suite
cd /Users/moustafamaher/Data/Work/Freelancing/Engrew/mobile && \
dart format --output=none --set-exit-if-changed lib test && \
flutter analyze --fatal-infos --fatal-warnings && \
flutter test
```

*(Also leverage the workspace's **`flutter_dart-mcp-server`** `analyze_files`, `get_runtime_errors`, `widget_inspector`, and `hot_reload` tools plus **`flutter_a11y_agent`** accessibility audits during active widget development!)*

---

## 4. Recommended Milestone Commit Cadence

| Milestone | Roadmap Phases | Verification Deliverable |
| :--- | :---: | :--- |
| **M1: Backend Mobile-Ready** | Phase 3 (`BE-01`..`BE-08`) | Backend + Web build green; Supertest suite passes for family refresh, async errors, RBAC seeds, device tokens & account deletion. |
| **M2: Core & 2027 Design System** | Phases 4 & 5 | `/mobile` foundation, `IsraelTime`, `Dio` serialized auth, `Drift`, iOS Liquid Glass + Android M3 components, 15+13 Store Cosmetics & Nikud keyboard passing golden tests. |
| **M3: Auth, Family & Guest Placement** | Phases 6, 7 & 9B | Login, Lockout timer, ForceChangePw, Biometrics, Family Switch, Role Shells, Soundboard & full Guest Placement Test + PDF certificate. |
| **M4: Complete Student Super-App** | Phase 8 (`8A` + `8B` + `8C`) | Booking (`One-Time` + `Regular`), Live Zoom Countdown, Wallet/Receipts PDF, Notes/Recordings, Homework Solver, Shorts Theater, 7 Games, Store, Leaderboard & Level Exams. |
| **M5: Teacher, Sales/CS & Admin Mobile** | Phase 9 (`9A` + `9C`) + Phase 10–11 | Teacher 45-Day Slots, Quick Attendance, Nikud Notes Editor, Game Builder; Sales Camera Proof & Free Trials; Admin KPIs & Payment Approvals; FCM/APNs/SSE/Local Reminders. |
| **M6: Hardening, QA & Store Release** | Phases 12–18 | OWASP MASVS sign-off, 120Hz Impeller sign-off, physical iOS/Android matrix green, `.aab` & `.ipa` uploaded to Play Console & TestFlight. |
