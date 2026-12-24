# 12 — ARCHITECTURAL DECISIONS, TRADE-OFFS, RISK REGISTER & OPEN QUESTIONS

> **Purpose:** Records every major engineering trade-off (ADRs), documents identified platform risks with concrete mitigations, and isolates the exact stakeholder questions marked **`REQUIRES CONFIRMATION`** prior to store submission.

---

## 1. Architecture Decision Records (ADRs)

### ADR-01: Unified Single Binary (`com.engrew.academy`) vs. Separate Student / Teacher / Staff Apps
- **Decision:** **One unified Flutter application** with role-adaptive `GoRouter` `StatefulShellRoute` navigation shells and deferred Dart loading for staff CRM/Admin modules.
- **Alternatives Considered:** Separate `Engrew Student`, `Engrew Teacher`, and `Engrew Staff` apps.
- **Trade-offs & Justification:**
  - *Pros:* Reuses 100% of auth, notifications, media players, cosmetics, and RTL/theme engines; eliminates **Apple Guideline 4.3 (Spam / Duplicate Apps)** and unlisted Apple Business Manager friction for Teacher/Staff apps; keeps CI/CD signing and version rollouts atomic.
  - *Cons:* Slightly larger Dart code bundle (~2–3 MB compressed for staff screens), mitigated via clean feature isolation and deferred imports.

### ADR-02: Riverpod 3.x (`riverpod_annotation` 4.x Codegen) vs. `flutter_bloc`
- **Decision:** **Riverpod 3.x with `AsyncNotifierProvider` & code generation**.
- **Trade-offs & Justification:** Native `AsyncValue<T>` eliminates hundreds of repetitive `Loading/Loaded/Error` classes across 212 endpoints; `ref.invalidate(sessionScopeProvider)` resets active student state cleanly on **1-tap Family Profile Switch (`F12`)**; `ref.watch(p.select(...))` sustains 120 FPS UI updates.

### ADR-03: Native Zoom App Launch (`url_launcher`) vs. Embedded Zoom Meeting SDK
- **Decision:** **Launch native Zoom app / web fallback via `url_launcher`** (matching existing `Lesson.zoomLink` & `Teacher.defaultZoomLink` architecture).
- **Alternatives Considered:** Embedding `flutter_zoom_videosdk` / Zoom Meeting SDK inside Flutter.
- **Trade-offs & Justification:**
  - *Pros:* Zero `180+ MB` native binary bloat, zero camera/microphone/screen-share SDK crash surface across Android OEM OS upgrades, preserves teachers' familiar Zoom whiteboard, breakout, and cloud-recording workflows (`RecordedSession`), and requires zero backend Zoom JWT SDK server changes.
  - *Cons:* Brief app-switch to the Zoom mobile app during live class (standard industry UX used by Preply, Cambly, and iTalki mobile apps).

### ADR-04: Hybrid Video Architecture (`video_player` + Single-Pooled `InAppWebView`) for Google Drive & Shorts
- **Decision:** **`EngrewAdaptiveVideoPlayer`** uses native `video_player`/`chewie` for direct `.mp4`/HLS URLs and a **single pooled, sandboxed `InAppWebView`** for Google Drive `/file/d/{id}/preview` and YouTube unlisted embeds.
- **Alternatives Considered:** (a) WebView per card in `PageView` (crashes iOS RAM); (b) Proxying Google Drive files through the Vercel backend (violates Vercel 4.5 MB serverless response payload / execution timeout limits!).
- **Trade-offs & Justification:** Mounting at most **1** active `InAppWebView` on the settled Short page while adjacent pages render lightweight cached Drive thumbnails (`https://drive.google.com/thumbnail?id={id}&sz=w1000`) delivers 120 FPS vertical swiping without touching backend hosting or violating Vercel serverless limits.

### ADR-05: Apple Guideline 3.1.3(d) Live 1-on-1 Tutoring Exemption vs. In-App Purchase (IAP)
- **Decision:** Classify and present all paid packages strictly under **Apple Guideline 3.1.3(d) (Person-to-Person Live 1-on-1 Tutoring)** & Google Play Live 1:1 Tutoring Exemption, keeping Gamification Coins 100% free-earned (`100 XP → 10 Coins`) and omitting external web payment links.
- **Trade-offs & Justification:** Preserves 100% of Engrew's existing manual proof-of-payment / academic-advisor financial model and avoids a 15–30% Apple/Google commission cut on live human teacher wages, provided no self-paced digital content or virtual coins are ever sold for money in-app.

### ADR-06: Stale-While-Revalidate Offline Read + Scoped Outbox vs. Full Offline-First Database Sync
- **Decision:** **Drift SQLite offline read cache** (Notes, Vocab, Homework Passages, Flashcards/Games, Wallet Receipts) + **local draft auto-save** + **idempotent Outbox** (completed game scores, Short likes, notification reads), while keeping **Slot Booking, Payments, and Store Redemptions strictly online-transactional**.
- **Trade-offs & Justification:** Prevents catastrophic double-booking of live teacher time slots and negative balance race conditions between Website and Mobile users sharing the same PostgreSQL database.

### ADR-07: Dual-Layer Notifications (FCM/APNs + Foreground SSE + Local Scheduled Alarms)
- **Decision:** Combine additive **Firebase Cloud Messaging (`BE-06`)** + **Foreground `Dio` SSE** + **On-Device `flutter_local_notifications` 24h/1h lesson alarms**.
- **Trade-offs & Justification:** Because production runs on **Vercel Serverless** (`backend/api/index.ts`), where `startReminderJob()` (`src/index.ts`) does not stay resident in memory, combining a Vercel Cron trigger on `/notifications/reminders/trigger-check` with on-device local scheduled notifications guarantees students and teachers NEVER miss a class reminder even if offline on an airplane or subway!

---

## 2. Comprehensive Technical & Product Risk Register

| Risk ID | Severity | Risk Description | Verified Root Cause | Concrete Mitigation |
| :--- | :---: | :--- | :--- | :--- |
| **R-01** | **CRITICAL** | Family Child session silently reverts to Parent identity after 15m/7d access token expires. | `users.service.ts:699` (`switchFamilyProfile`) returns `{ token, user }` without a child `refreshToken`. | Implement **`BE-03`** before Phase 6; unit-test forced 401 refresh while switched into child profile. |
| **R-02** | **CRITICAL** | Production DB & JWT signing compromise via hardcoded fallback strings in source config. | `backend/src/config/env.ts:10-14` & `render.yaml:15-16`. | Implement **`BE-01`** immediately: strip fallbacks, rotate secrets in Vercel/Supabase vault. |
| **R-03** | **HIGH** | Express 4 requests hang until 504 gateway timeout when validation/404 errors throw in 7 controllers. | Express 4.21.1 does not catch rejected promises in `async` handlers without `try/catch -> next(err)`. | Implement **`BE-02`** (`asyncHandler` wrapper across all 7 controllers). |
| **R-04** | **HIGH** | `TEACHER`, `SALES`, or `CS` users hit `403 Forbidden` on Homework Bank, Free Trials, Placement Triage, or Shorts. | 13 router-checked permission codes are missing from `seed-granular-permissions.ts` (`ADMIN` bypassed `requirePermission`, masking the gap on web). | Implement **`BE-05`** permission seed migration & run on staging/prod DB. |
| **R-05** | **HIGH** | Apple App Store Reviewer rejects app under Guideline `3.1.1` (IAP) or `5.1.1(v)` (Account Deletion). | Reviewers occasionally misclassify education apps as self-paced courses if copy isn't explicit, or reject missing Delete Account button. | Headline *"1-on-1 Live Human Tutoring via Zoom"* on packages, keep Coins 100% free-earned, ship **`BE-07` (`DELETE /auth/me`)** in Profile Settings, and include explicit 3.1.3(d) Review Notes. |
| **R-06** | **MEDIUM** | Scroll jank & high cellular data usage from inline `data:image/webp;base64,...` strings returned by Vercel backend. | `imageProcessor.ts` stores Base64 WebP in `User.avatarUrl` & `Payment.screenshotUrl` on Vercel. | `EngrewAdaptiveImage` SHA-1 LRU `Uint8List` decoded cache + **`BE-08`** `?page=&limit=&compactMedia=true`. |
| **R-07** | **MEDIUM** | Sharp crash (`500`) if a mobile user uploads a `.pdf` receipt to `POST /api/v1/payments` on Vercel/Alpine. | `payments.controller.ts:36` pipes `file.buffer` directly into `sharp()`, which lacks PDF `libvips` on standard serverless builds. | Restrict mobile receipt picker to Camera/Photo images (`JPEG`/`PNG`/`WebP`/`HEIC` converted client-side to WebP), or guard `file.mimetype === 'application/pdf'` in backend. |
| **R-08** | **MEDIUM** | Missing Hebrew (`he-IL`) or Arabic (`ar-SA`) TTS voice pack on budget Chinese/Android OEM devices. | Some stripped Android ROMs ship without offline `he-IL` speech synthesis data. | Check `flutterTts.isLanguageAvailable("he-IL")` at game startup; if missing, show non-blocking 1-tap *"Install Hebrew Voice Pack in Android TTS Settings"* helper intent while keeping visual gameplay functional. |
| **R-09** | **MEDIUM** | Student traveling abroad books wrong lesson hour due to local OS timezone confusion. | All `TimeSlot` strings (`"09:00"`) are anchored to `Asia/Jerusalem` (`IST`/`IDT`). | Compute all slot dates via `tz.getLocation('Asia/Jerusalem')` AND display an unmistakable dual-time banner whenever device timezone != `Asia/Jerusalem`. |

---

## 3. Unresolved Questions & Stakeholder Confirmations (`REQUIRES CONFIRMATION`)

None of these items block architecture approval or Phase 3–8 development, but explicit confirmation from the product owner is requested before Phase 17 production release:

1. **`Q01` — Production Custom API Domain vs. Vercel URL (`REQUIRES CONFIRMATION`)**:
   - [frontend/src/lib/api.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/lib/api.ts) currently points to `https://backend-red-xi-76.vercel.app/api/v1` (while `nginx.conf` references `api.engrew.com`). Should the production mobile binary target a permanent custom subdomain (`https://api.engrew.com/api/v1`) so backend hosting can migrate in the future without forcing an app update? *(Recommended: Yes — alias `api.engrew.com` to the active backend.)*
2. **`Q02` — Apple Developer Team ID & Google Play Developer Account (`REQUIRES CONFIRMATION`)**:
   - Confirm final Bundle ID / Application ID (`com.engrew.academy` proposed) and whether Apple Developer Program & Google Play Console organization accounts are already active for provisioning APNs `.p8` keys and Associated Domains.
3. **`Q03` — Firebase Project Provisioning for Free FCM/APNs Push & Crashlytics (`REQUIRES CONFIRMATION`)**:
   - Confirm creation of a free-tier Firebase project (`engrew-mobile`) to generate `google-services.json`, `GoogleService-Info.plist`, and the Firebase Admin service account JSON for `BE-06` push dispatch.
4. **`Q04` — 12-Hour Lesson Cancellation Policy Enforcement (`REQUIRES CONFIRMATION`)**:
   - Web receipt copy (`receiptGenerator.ts`) mentions a **12-hour cancellation notice policy**, whereas backend `cancelLesson` (`lessons.service.ts:668`) currently refunds `+1` credit on **any** `SCHEDULED` lesson up until start time (`VERIFIED`). Should mobile preserve current 100% refund behavior to stay identical with web, or should backend enforce a 12h cutoff across both platforms? *(Default assumption: Preserve existing backend behavior without breaking changes.)*
5. **`Q05` — Self-Service "Forgot Password" Email Reset (`REQUIRES CONFIRMATION` / `PROPOSED IMPROVEMENT`)**:
   - Currently, password resets are performed by `ADMIN`/`SUPER_ADMIN` (`POST /api/v1/users/:id/reset-password`) or via WhatsApp support (`NOT FOUND`: no SMTP/Resend forgot-password endpoint exists in `backend/`). For v1 mobile, should `"Forgot Password?"` open a pre-filled WhatsApp Academic Support link (zero new paid email service, matching Rule 15), or would you like an SMTP/Supabase email OTP reset endpoint added?
6. **`Q06` — 5 Schema-Only `GameType` Enum Values (`REQUIRES CONFIRMATION`)**:
   - `schema.prisma` defines 12 `GameType` values, of which **7** (`FLASHCARD`, `PRONUNCIATION`, `QUIZ`, `MATCHING`, `SENTENCE_BUILDER`, `WORD_SCRAMBLE`, `SPEED_ROUND`) are implemented on web. Should the remaining 5 unused enum values (`FILL_BLANK`, `LISTENING`, `DRAG_DROP`, `CROSSWORD`, `MEMORY_CARDS`) remain deferred to Phase 2 post-launch so v1 focuses 100% on parity with the 7 live games? *(Default assumption: Defer those 5 unseeded modes to v1.1.)*
