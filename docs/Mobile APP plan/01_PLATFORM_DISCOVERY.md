# 01 — COMPLETE EXISTING PLATFORM DISCOVERY

> **Platform:** Engrew — Certified Online Hebrew & English Language Learning Academy  
> **Legacy Repository Codename:** `LearnHebrew` (`learnhebrew-backend`, `learnhebrew-frontend`)  
> **Production Domains:** `https://engrew.com` (Main Platform), `https://placementtest.engrew.com` (Public Placement Assessment Subdomain), `https://backend-red-xi-76.vercel.app/api/v1` (Active Production Serverless API)  
> **Document Status:** Complete Source-Code Ground-Truth Audit (`VERIFIED`)  
> **Target Mobile Extension:** Native-quality Flutter Cross-Platform Application (Android & iOS)

---

## 1. Executive Summary & Architectural Ground Truth

Engrew is a full-scale, production-operational multilingual (**English `en`**, **Hebrew `he`**, **Arabic `ar`**) online language academy specializing in **1-on-1 live private Zoom tutoring** (`15m`, `25m`, `40m`, `55m` session durations), synchronized to **Israel Standard/Daylight Time (`Asia/Jerusalem`, 12-hour AM/PM)**. Beyond live tutoring, the platform integrates:

- **Multi-Duration Session Quotas & Double-Entry Ledgers** (`Package`, `PackageSessionItem`, `StudentPackage`, `StudentSessionBalance`, `SessionBalanceLedger`, `BalanceTransaction`).
- **Manual Proof-of-Payment Pipeline** with automated server-side **Sharp WebP** compression (`Payment`, `imageProcessor.ts`) and vector HTML/PDF tax-invoice & booking-voucher receipts (`receiptGenerator.ts`).
- **Unified Family / Parent–Child Multi-Profile Accounts** (`User.parentId`, `isParent`, `familyRole`, token-based instant profile switching) and **Multi-Language Learning Tracks** (`StudentLearningTrack`, e.g., simultaneously studying `EN: B1` and `HE: A2`).
- **Interactive Learning & Gamification Ecosystem**:
  - **CEFR Interactive Games Engine** (12 schema `GameType` values; 7 active interactive web renderers with anti-farming delta XP scoring and automatic milestone coin minting: `100 XP → 10 Coins`).
  - **Gamification Cosmetics Store** (`StoreItem`, `StudentStoreItem`, `CoinTransaction`) featuring 15 animated CSS/conic-gradient Avatar Frames and 13 glowing/shimmering Nickname styles (`store-frames.css`, `AvatarWithFrame.tsx`, `StyledNickname.tsx`).
  - **Learn in Shorts (`PracticeShort`)**: TikTok/Reels-style 9:16 vertical practice video feed backed by Google Drive / MP4 streams, track/level filtering, likes, bookmarks, and view telemetry.
  - **Central Homework Template Bank & Interactive Reading-Comprehension Solver** (`HomeworkTemplate`, `Homework`) alongside legacy attachment/note homework and teacher grading.
  - **Level Advancement Exams** (`LevelExam`, `StudentLevelExam`) with teacher-unlocked single-attempt enforcement and automated next-level promotion (`+100 XP`).
  - **Seasonal & All-Time XP Leaderboards**, **Badges**, and **Official Completion Certificates**.
- **Public Lead-Generation & CRM Pipelines**:
  - **Adaptive CEFR Placement Assessments** (`PlacementAssessment`, `PlacementTestQuestion`, `PlacementTestSubmission`) supporting multiple target languages (`en`, `he`, `ar`), countdown timers, early termination after `maxMistakes` (default 4), instant CEFR (`A1–C2`) certificate generation, and 1-click conversion into `Student` accounts.
  - **Free Trial Lessons CRM** (`FreeTrial`) shared across Sales, CS, Admin, and Teachers with conversion tracking and WhatsApp outreach (`whatsapp.ts`).
  - **Verified Multi-Use Review Invitation Links** (`ReviewLink`, `ReviewSubmission`) with external Trustpilot/Google redirect capability.
- **Enterprise Governance**:
  - **6 System Roles** (`SUPER_ADMIN`, `ADMIN`, `SALES`, `CS`, `TEACHER`, `STUDENT`) + **Dynamic Custom Roles & Granular Permission Matrix** (`RoleDefinition`, `Permission`, `RolePermission`).
  - **Real-Time Notification Engine** via Server-Sent Events (`GET /api/v1/notifications/stream`) synchronized across instances with **Redis Pub/Sub** (`engrew:notifications:bus`), plus an automated 24-hour & 1-hour pre-lesson reminder job (`reminderJob.ts`).
  - **Immutable Security Audit & Telemetry Logs** (`AuditLog`, `SystemLog`) with automated retention pruning.

---

## 2. Complete Repository Structure (`VERIFIED`)

```text
Engrew/
├── api/
│   └── index.ts                      # Root Vercel serverless proxy entry (forwards to backend)
├── backend/                          # Node.js + Express 4.21 + TypeScript + Prisma API
│   ├── api/
│   │   └── index.ts                  # Vercel serverless handler wrapping Express `app`
│   ├── prisma/
│   │   ├── schema.prisma             # 1,380 lines: 51 PostgreSQL models + 20 enums
│   │   ├── seed-full-platform.ts     # Master enterprise seed (languages, levels, 58 perms, users, packages)
│   │   ├── seed-granular-permissions.ts # 53 granular permission upserts
│   │   ├── seed-store.ts             # Store permissions + 15 Avatar Frames + 13 Nicknames
│   │   ├── seed_cefr_games.ts        # Multilingual CEFR A1–C2 & Native games dataset
│   │   ├── seed_family.ts            # Unified parent-child family test accounts
│   │   ├── seed_multilingual_questions.ts # Trilingual exam/homework questions
│   │   ├── seed_placement_questions.ts    # 36-question CEFR placement bank
│   │   └── seed.ts                   # Legacy baseline seed
│   ├── src/
│   │   ├── app.ts                    # Express middleware chain, Helmet, CORS, static /uploads, 26 routers
│   │   ├── index.ts                  # Stateful Node HTTP entrypoint + startReminderJob() + graceful shutdown
│   │   ├── config/
│   │   │   ├── database.ts           # Prisma singleton + Supabase/PgBouncer serverless URL optimizer
│   │   │   └── env.ts                # Zod environment schema (CONTAINS HARDCODED FALLBACKS — SEE SEC AUDIT)
│   │   ├── jobs/
│   │   │   └── reminderJob.ts        # 60s interval pre-lesson 24h/1h reminder sweep + non-expiring balance guard
│   │   ├── lib/
│   │   │   └── cache.ts              # Resilient ioredis client + in-memory Map fallback + Single-Flight defense
│   │   ├── middleware/
│   │   │   ├── auth.ts               # JWT Bearer / ?token / cookie auth + 30s user status cache + requireRoles
│   │   │   ├── errorHandler.ts       # ZodError (400), Prisma P2002 (409), RFC 6585 429 headers, SystemLog writer
│   │   │   ├── ownership.ts          # IDOR guard (`authorizeStudentAccess` for Student & assigned Teacher)
│   │   │   ├── permission.ts         # Dynamic RBAC `requirePermission(code)` with 5-min Redis/memory cache
│   │   │   ├── rateLimiter.ts        # ResilientRedisStore (50ms race timeout) + auth/api/placement limiters
│   │   │   ├── requestLogger.ts      # Request duration & status logger -> SystemLog
│   │   │   └── validateUuid.ts       # Strict UUID v4/v5 regex param guard
│   │   ├── modules/                  # 26 domain modules (router + controller + service):
│   │   │   ├── analytics/            # Executive KPIs, revenue MTD, utilization, low-balance alerts
│   │   │   ├── auth/                 # Login (5-attempt lockout), refresh rotation, logout, pw change, WebP avatar
│   │   │   ├── feedback/             # Post-lesson 3-axis ratings + 7-day-locked Teacher Surveys + NPS analytics
│   │   │   ├── free-trials/          # Free trial booking CRM, status pipeline, 1-click Student conversion
│   │   │   ├── games/                # CEFR games CRUD, teacher unlocks, anti-farming play scoring, leaderboards
│   │   │   ├── homework/             # Admin Template Bank, Teacher Catalog, Interactive Student Solver, legacy HW
│   │   │   ├── languages/            # Dynamic platform languages (`en`, `he`, `ar`, `fr`, `ru`, `es`, etc.)
│   │   │   ├── lessons/              # 1-time & 4-week regular bookings, reschedule, cancel+refund, attendance, Zoom
│   │   │   ├── level-exams/          # Level progression exams, single-attempt unlock, auto-grading & promotion
│   │   │   ├── levels/               # Dynamic proficiency levels (`BEGINNER`..`FLUENT` / `A1`..`C2`)
│   │   │   ├── notifications/        # SSE real-time stream, Redis Pub/Sub bus, user inbox, admin broadcasts
│   │   │   ├── packages/             # Multi-duration session bundles, credit grants, promotional coupons
│   │   │   ├── payments/             # Multer 10MB upload -> Sharp WebP proof, Admin approve/reject + wallet credit
│   │   │   ├── placement-test/       # Multi-assessment public test engine, live max-mistakes check, CRM conversion
│   │   │   ├── point-rules/          # Configurable XP reward rules per PointsEventType
│   │   │   ├── recorded-sessions/    # Categorized Google Drive / YouTube / MP4 class recording library
│   │   │   ├── review-links/         # Tokenized public review invitations & verified testimonial submissions
│   │   │   ├── roles/                # Dynamic RoleDefinition & Permission matrix CRUD
│   │   │   ├── session-types/        # Configurable session durations (15m, 25m, 40m, 55m)
│   │   │   ├── settings/             # Landing CMS JSON, session pricing, currency (USD/ILS), teacher intro videos
│   │   │   ├── shorts/               # Vertical 9:16 practice shorts feed, multi-track filter, like/save/view
│   │   │   ├── store/                # Cosmetics catalog, coin wallet, atomic item redemption & equip/unequip
│   │   │   ├── students/             # Student dashboard aggregator, progress charts, unified ledger, certificates, family switch
│   │   │   ├── system-logs/          # Telemetry stats, paginated logs, CSV export, retention purge, Vercel cron
│   │   │   ├── teachers/             # Public tutor directory, 45-day open slots, batch/copy day schedule, Zoom link
│   │   │   └── users/                # User CRM, parent-child family linking, multi-language tracks, gift bonus lessons
│   │   └── utils/                    # audit.ts, cache.ts, cacheHeaders.ts, imageProcessor.ts, jwt.ts, password.ts, systemLogger.ts
│   ├── package.json
│   └── vercel.json
├── frontend/                         # React 18 + Vite 5 + TypeScript + TailwindCSS SPA
│   ├── public/                       # Cropped logo.png (500x568), robots.txt, sitemap.xml, .htaccess
│   ├── src/
│   │   ├── App.tsx                   # Router, RTL/LTR & dark-mode sync, Cmd+K CommandPalette, ProfileSettingsModal
│   │   ├── index.css                 # Trilingual font stacks, Hebrew bold anti-blur rules, Liquid Glass CSS tokens
│   │   ├── styles/store-frames.css   # 15 Avatar Frame animations & 13 Styled Nickname CSS shaders
│   │   ├── lib/                      # api.ts (Axios + 401 refresh mutex), enterpriseApi.ts, driveUtils.ts, timeUtils.ts
│   │   ├── store/                    # Zustand: authStore, themeStore, sidebarStore, toastStore, confirmDialogStore
│   │   ├── hooks/                    # usePermissions.tsx, useStore.ts, useTranslation.ts
│   │   ├── locales/                  # translations.ts (en, he, ar dictionaries)
│   │   ├── types/                    # index.ts TypeScript domain contracts
│   │   ├── utils/                    # avatar, calendarSync, confetti, haptics, navigation, receiptGenerator, placementCertificateGenerator, securityGuard, sound, whatsapp
│   │   ├── components/               # admin/ (21 tabs/modals), common/ (18), games/ (7), lessons/ (3), notifications/ (2), receipts/ (1), student/ (7), teacher/ (3)
│   │   └── pages/                    # LandingPage, LoginPage, StudentDashboard, TeacherDashboard, SalesDashboard, CSDashboard, AdminDashboard, PlacementTestPage, ReviewRedirectPage
│   ├── tailwind.config.js
│   └── vite.config.ts
├── docs/                             # Existing manuals, screenshots (01..27), feature plans, & THIS Mobile APP plan/
├── scripts/                          # Puppeteer screenshot & PDF manual generators
├── Dockerfile                        # Multi-stage Node 20 Alpine backend container
├── docker-compose.yml                # Postgres 16 + Redis 7 + Backend + Nginx reverse proxy
├── ecosystem.config.js               # PM2 cluster configuration
├── nginx.conf                        # Gzip, 15MB body limit, /uploads & /api reverse proxy, SPA fallback
├── render.yaml                       # Render Frankfurt free-tier blueprint (CONTAINS HARDCODED DB URL — SEE SEC AUDIT)
└── vercel.json                       # Root Vercel rewrite to /backend/api/index
```

---

## 3. Technology Stack & External Dependencies (`VERIFIED`)

| Layer | Technology / Service | Version / Implementation | Mobile Migration Impact |
| :--- | :--- | :--- | :--- |
| **Backend Runtime** | Node.js + Express + TypeScript | Express `^4.21.1`, TS `^5.6.3` | Reused 100% via REST JSON `/api/v1/*` + SSE `/api/v1/notifications/stream`. |
| **ORM & Database** | Prisma + PostgreSQL (Supabase) | `@prisma/client ^5.22.0`, PgBouncer pooler | Single shared source of truth between Web and Flutter apps. |
| **Distributed Cache** | Redis (`ioredis`) + Memory Fallback | `ioredis ^6.0.0` (`backend/src/lib/cache.ts`) | Shared server-side cache (`15s`–`300s` TTLs) + Pub/Sub SSE bus. |
| **Authentication** | Custom JWT (`HS256`) + Bcrypt | `jsonwebtoken ^9.0.2`, `bcryptjs ^2.4.3` | Supports `Authorization: Bearer <token>` + JSON `{ refreshToken }` body natively! |
| **Image Processing** | Multer + Sharp WebP | `multer ^2.5.0`, `sharp ^0.35.5` | On Vercel Serverless, returns **inline `data:image/webp;base64,...`** strings in DB; on Docker/VPS writes `/uploads/...webp`. Flutter image loader MUST support both! |
| **Live Video Classes** | Zoom External Deep Links | Per-slot or teacher `defaultZoomLink` | Flutter launches native Zoom app (`zoomus://` / Universal Link via `url_launcher`). |
| **Recorded Media & Shorts** | Google Drive Embeds, YouTube, MP4 | `driveUtils.ts`, `shorts.service.ts` | Requires hybrid Flutter player: native `video_player` for MP4 + pooled `InAppWebView` for Google Drive `/preview` & YouTube. |
| **Speech & Audio** | Browser Web Speech API + Web Audio | `window.speechSynthesis` (`he-IL`), `AudioContext` | Browser-only! Must map to native `flutter_tts` (`he-IL`, `en-US`, `ar-SA`) and `just_audio`. |
| **Receipts & Certificates** | HTML/CSS Print Iframe & Blob | `receiptGenerator.ts`, `placementCertificateGenerator.ts` | Browser-only! Must map to native Dart `pdf` + `printing` + OS `share_plus`. |
| **Messaging / CRM** | WhatsApp `wa.me` Deep Links | `frontend/src/utils/whatsapp.ts` (`972506821213` fallback) | Direct native launch via `url_launcher` (`https://wa.me/...`) on iOS & Android. |
| **Calendar Sync** | Google Calendar URL + `.ics` Blob | `frontend/src/utils/calendarSync.ts` | Upgrade on mobile to native iOS EventKit / Android Calendar intent + `.ics` share. |
| **Push Notifications** | **None currently** (In-app SSE only) | `NotificationService` (SSE + DB `Notification`) | **Requires non-breaking backend addition** of FCM/APNs device token table & push dispatch + on-device local scheduled notifications. |

---

## 4. How Frontend, Backend, and Database Communicate (`VERIFIED`)

1. **API Base Resolution** ([api.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/lib/api.ts#L4-L16)):
   - When hosted on `*.engrew.com`, the web client hardcodes `https://backend-red-xi-76.vercel.app/api/v1`.
   - Otherwise uses `VITE_API_URL` or `http://{hostname}:5001/api/v1`.
   - **Mobile implication**: Notice `backend/src/app.ts` CORS allowlist (`allowedOrigins`) returns `true` whenever `!origin` (line 97: `if (!origin) return true;`). Native mobile HTTP clients (`Dio`) do not send a browser `Origin` header by default, so mobile requests pass CORS cleanly without backend CORS changes!
2. **Request Authentication & Language Header** ([api.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/lib/api.ts#L25-L37)):
   - Sends `Authorization: Bearer <accessToken>` and `Accept-Language: en|he|ar`.
   - On HTTP `401`, an Axios response interceptor queues concurrent failed requests behind a single `isRefreshing` mutex and calls `POST /api/v1/auth/refresh` with `{ refreshToken }` in the JSON body.
3. **Real-Time Notifications** ([NotificationBell.tsx](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/components/notifications/NotificationBell.tsx#L67-L116)):
   - Web opens `EventSource` to `/api/v1/notifications/stream?token=<accessToken>` AND polls `GET /api/v1/notifications?limit=30` every 60 seconds when the tab is visible.
4. **Timezone Anchor** ([timeUtils.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/lib/timeUtils.ts)):
   - Lesson timestamps (`Lesson.scheduledAt`, `FreeTrial.scheduledAt`) are stored in PostgreSQL as UTC `TIMESTAMP(3)` / ISO-8601, while Teacher recurring `TimeSlot.startTime` (`"08:00"`..`"21:30"`) and `dayOfWeek` (`0..6`) represent wall-clock times in `Asia/Jerusalem` formatted in 12-hour AM/PM (`9:00 AM – 9:25 AM (Israel Time (IST/IDT))`).
   - **Critical Edge Case (`VERIFIED`)**: In [StudentBookingFlow.tsx](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/components/student/StudentBookingFlow.tsx) and [lessons.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/lessons/lessons.service.ts#L438-L445), `new Date(now)` / `setHours(h, m, 0, 0)` executes in the host runtime's local timezone (UTC on Vercel Frankfurt/US, local OS timezone on client browser). The Flutter app MUST construct scheduled timestamps explicitly anchored to `Asia/Jerusalem` (`tz.getLocation('Asia/Jerusalem')`) so travelers/international students never book shifted hours!

---

## 5. User Roles, Workflows & Unified vs. Multi-App Decision

### 5.1 Complete User Roles Analysis (`VERIFIED`)

| Role (`Role` Enum) | Auth & Onboarding | Primary Dashboard & Capabilities | Data Visibility & Ownership |
| :--- | :--- | :--- | :--- |
| **`STUDENT`** (incl. **Parent** & **Child** family roles) | Email + password login (`POST /auth/login`). Accounts created by Admin/Sales or converted from Placement Test / Free Trial (`mustChangePw: true` on creation). Parents can switch between linked family members without re-entering passwords (`POST /students/family/switch/:targetUserId`). | **Student Dashboard (11 tabs)**: Overview & Live Countdown Island, 1-Time & 4-Week Regular Slot Booking, Upcoming/Past Lessons & Reschedule/Cancel, Categorized Cloud Recordings, Interactive & Legacy Homework, Vertical Practice Shorts, CEFR Games, Seasonal/Level Leaderboard, Cosmetics Store, Session Wallet & PDF Receipts, Progress Analytics & Certificates. | Strictly isolated to own `Student` record via `authorizeStudentAccess` ([ownership.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/middleware/ownership.ts)) + public packages, teachers, active games, shorts, store items, and top-50 leaderboard. |
| **`TEACHER`** | Email + password login; created by Admin (`Teacher` profile auto-created). Can upload custom WebP avatar & change password. | **Teacher Dashboard (7 tabs + Quick Floating Action)**: Weekly/45-Day Availability Slot Matrix (single, batch, copy-day, clear-day) & Default Zoom Link, Calendar Monitor, Scheduled Lessons (Zoom launch, complete lesson, structured Hebrew+Nikud notes, recording sync), My Students (progress, unlock level exam), Homework Catalog & Grading, Recorded Sessions CRUD, Custom Games Builder (`FLASHCARD`, `MATCHING`, `QUIZ`) + Quick Attendance & Unlock Game modal. | Sees own slots/calendar, own lessons, assigned free trials, and students who share at least 1 lesson/homework/recording/trial with them (`teachers.service.ts:392-399`, `ownership.ts:68-74`). |
| **`SALES`** | Email + password login; dynamic RBAC permissions (`RoleDefinition` `"SALES"`). | **Sales Dashboard (5 tabs)**: Sales Pipeline KPIs, Students Directory & New Student Onboarding (with optional initial package + payment proof), Free Trials CRM & 1-click conversion, Payment Proof WebP Submissions (`PENDING` → Admin review), Packages Catalog. | Views all students & packages; `GET /api/v1/payments` automatically filters `createdById = req.user.userId` for `SALES` ([payments.controller.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/payments/payments.controller.ts#L12-L14)). |
| **`CS`** (Customer Service) | Email + password login; dynamic RBAC permissions (`RoleDefinition` `"CS"`). | **CS Dashboard (6 tabs)**: Retention & Support KPIs (including `<7d` expiring balance alerts), Students & Balances lookup (+ gift bonus lesson if permitted), CS-Assisted Lesson Bookings, Free Trials CRM, Attendance & Cancellation Logs, Teacher Surveys & Reviews analytics. | Broad read/coordination access across students, lessons, teachers, free trials, and surveys; cannot approve payments or modify system settings/RBAC. |
| **`ADMIN`** | Email + password login; bypasses `requirePermission()` middleware (`permission.ts:18`) and has full operational access. | **Admin Dashboard (25 tabs)**: Executive KPIs, Users & Family CRM, Teachers & Calendar Monitor, Teacher Intro Videos, Packages & Coupons, Bookings, Free Trials, Placement Assessments & Submissions, Homework Bank, Shorts Management, Store Management & Coin Grants, Payments Approval/Rejection, Level Exams, Levels, Languages, Session Types, Point Rules, Review Links, Surveys/Feedback, Reminders & Broadcast Hub, Landing CMS, System Logs (when granted). | Platform-wide operational read/write across all entities. |
| **`SUPER_ADMIN`** (Platform Owner) | Email + password login; universal bypass in both `requireRoles()` (`auth.ts:73`) and `requirePermission()` (`permission.ts:18`). | Full **Admin Dashboard (all 25 tabs)** including **Dynamic Roles & Granular Permissions Matrix** (`/roles/matrix`) and **System & Security Logs / Retention Purge** (`/system-logs/*`). | Unrestricted universal platform governance. |
| **Anonymous / Prospective Learner** | Unauthenticated public visitor (`LandingPage`, `PlacementTestPage`, `ReviewRedirectPage`). | Interactive Hebrew/English/Arabic Soundboard, Packages & Pricing viewer, Teacher Video Intros, Full Timed CEFR Placement Assessment + Certificate + WhatsApp CTA, Verified Review Link submission (`/review/:token`). | Public read-only endpoints + rate-limited placement submission (`20 req / 15m`) & review link submission. |

### 5.2 Complete Dynamic RBAC Permission Matrix (`VERIFIED` + `GAP IDENTIFIED`)

Inspection of [seed-full-platform.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/seed-full-platform.ts#L317-L476), [seed-granular-permissions.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/seed-granular-permissions.ts), [seed-store.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/seed-store.ts), [permission.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/middleware/permission.ts), and all 26 routers revealed **74 total permission codes** across the codebase — including **13 router-enforced permission codes that are missing from the main seed scripts** (causing `403` for non-Admin roles unless manually added in DB!):

| Permission Group | Permission Codes | `SUPER_ADMIN` / `ADMIN` | `SALES` | `CS` | `TEACHER` | `STUDENT` | Seed vs Router Audit Status |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **Users** | `users:view`, `users:create` | ✅ | ✅ | `view` only | ❌ | ❌ | `VERIFIED` |
| **Users** | `users:edit`, `users:delete`, `users:reset_password`, `users:export_csv` | ✅ | ❌ (`edit` needed for family/profile routes!) | ❌ | ❌ | ❌ | `PARTIALLY VERIFIED` (`users.router.ts` allows `SALES` on `users:edit` routes, but `seed-full-platform.ts` doesn't grant `users:edit` to `SALES`!) |
| **Students** | `students:view_balance`, `students:view_progress` | ✅ | ✅ | ✅ | `view_progress` | Own only | `VERIFIED` |
| **Students** | `students:adjust_balance`, `students:set_level`, `students:edit_notes` | ✅ | ❌ (`bonus-lesson` route requires `adjust_balance`) | ❌ | `edit_notes` | ❌ | `VERIFIED` |
| **Teachers** | `teachers:view_all`, `teachers:manage_slots`, `teachers:assign_students`, `teachers:view_payouts` | ✅ | ❌ | ❌ | Self via JWT | Public list | `VERIFIED` |
| **Lessons** | `lessons:view_all`, `lessons:book`, `lessons:cancel`, `lessons:reschedule`, `lessons:mark_attendance`, `lessons:join_zoom`, `lessons:view_recordings` | ✅ | `view_all`, `book` | `view_all`, `book`, `cancel`, `reschedule` | `view_all`, `mark_attendance`, `join_zoom`, `view_recordings` | `book`, `cancel`, `join_zoom`, `view_recordings` | `VERIFIED` |
| **Packages** | `packages:view`, `packages:assign`, `packages:create`, `packages:edit`, `packages:delete` | ✅ | `view`, `assign` | ❌ | ❌ | Public `GET` | `VERIFIED` |
| **Payments** | `payments:view_all`, `payments:create`, `payments:approve`, `payments:reject`, `payments:refund`, `payments:export_receipts` | ✅ | `view_all` (own), `create` | ❌ | ❌ | ❌ | `VERIFIED` |
| **Curriculum & Exams** | `levels:view/create/edit/delete`, `exams:view/create/edit/open_for_student/reset_attempt/grade_manually` | ✅ | ❌ | ❌ | `exams:view`, `open_for_student`, `grade_manually` | Own exams | `VERIFIED` |
| **Games & Rewards** | `games:view/create/unlock_for_student`, `rewards:view_rules/edit_rules` (vs `points:manage_rules/manual_award`) | ✅ | ❌ | ❌ | `games:view`, `unlock_for_student` | Active games | `PARTIALLY VERIFIED` (Code mismatch between `seed-full-platform.ts` `rewards:*` and `seed-granular-permissions.ts` `points:*`) |
| **Store** | `store:view_items`, `store:redeem`, `store:manage_items`, `store:grant_coins`, `store:view_transactions` | ✅ (except `redeem`) | ❌ | `view_items`, `view_transactions` | `view_items` | `view_items`, `redeem` | `VERIFIED` (in `seed-store.ts`) |
| **Homework Bank** | `homework:view_bank`, `homework:manage_bank`, `homework:assign` | ✅ (via Admin bypass) | ❌ | ❌ | ⚠️ **Needs `view_bank` + `assign`!** | ❌ | **GAP (`VERIFIED`)**: Enforced in `homework.router.ts:26-34` but missing from seed files! |
| **Free Trials** | `free_trials:view`, `free_trials:create`, `free_trials:manage`, `free_trials:convert` | ✅ (via Admin bypass) | ⚠️ **Needs all 4!** | ⚠️ **Needs all 4!** | ⚠️ **Needs `view` + `manage`!** | ❌ | **GAP (`VERIFIED`)**: Enforced in `free-trials.router.ts:15-55` but missing from seed files! |
| **Placement Test** | `placement_test:view_submissions`, `placement_test:manage_assessments`, `placement_test:allow_retake`, `placement_test:convert_student` | ✅ (via Admin bypass) | ⚠️ **Needs `view` + `convert`!** | ⚠️ **Needs `view` + `allow_retake` + `convert`!** | ❌ | Public test | **GAP (`VERIFIED`)**: Enforced in `placement-test.router.ts:26-114` but missing from seed files! |
| **Practice Shorts** | `shorts:view`, `shorts:manage` | ✅ (via Admin bypass) | ❌ | ❌ | ✅ (`permission.ts:22` bypass) | ✅ (`permission.ts:22` bypass) | `VERIFIED` (hardcoded bypass in `permission.ts:22`) |
| **Reviews, Surveys, Notifications, Security** | `reviews:view/manage_links/publish/delete`, `surveys:create/view_analytics`, `notifications:send_manual`, `reminders:trigger_engine`, `roles:manage`, `settings:manage`, `audit:view_logs`, `languages:manage` | ✅ | `reviews:view` | `notifications:send_manual`, `reviews:view`, `surveys:view_analytics` | `reviews:view` | ❌ | `VERIFIED` |

### 5.3 Architectural Decision: Unified Mobile Application with Role-Adaptive Shells (`RECOMMENDED`)

Based on direct inspection of `auth.service.ts`, `roles.service.ts`, `users.service.ts` (family switching), and Apple App Store / Google Play guidelines, **Engrew MUST use ONE unified mobile application containing distinct, lazy-loaded role-adaptive workspace shells**:

1. **Dynamic RBAC Compatibility**: Because `SUPER_ADMIN` can define custom roles (`RoleDefinition`) and toggle any of the 74 permission codes live via `/api/v1/roles/:id/permissions`, a single permission-driven Flutter app adapts dynamically via `myPermissionsProvider` without shipping separate store binaries.
2. **Apple App Store Guideline 4.3 & Employee-App Policy**: Publishing separate "Engrew Teacher", "Engrew Sales", or "Engrew Admin" apps on the public iOS App Store risks rejection under Guideline 4.3 (Spam / split apps) or forced migration to unlisted Apple Business Manager distribution because staff/teachers cannot self-register. In a single unified app, public guests and students enjoy rich front-door discovery (Soundboard, Packages, Teacher Videos, Placement Test), while Teachers, Sales, CS, and Admins log in via the unified Sign-In screen into their tailored mobile workspaces.
3. **Zero Bloat for Students**: Using Dart deferred/lazy route modules and role-scoped Riverpod providers, Admin/Sales/CS/Teacher UI widgets are never instantiated in memory during a Student session.

---

## 6. Incomplete, Legacy, Duplicated, or Subtle Technical Issues Discovered (`VERIFIED`)

During exhaustive code inspection, 12 critical platform details and latent bugs were discovered that directly impact mobile integration:

1. **P0 Security — Hardcoded Fallback Credentials in Source Control (`VERIFIED`)**:
   - [backend/src/config/env.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/config/env.ts#L10-L14) and [render.yaml](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/render.yaml#L15-L16) contain fallback production database connection strings and default JWT signing keys. Secrets must be rotated immediately before mobile launch (zero impact on mobile client once rotated on server).
2. **P0 Bug — Express 4 Unhandled Async Rejections Hang HTTP Requests (`VERIFIED`)**:
   - Seven controllers (`level-exams.controller.ts`, `roles.controller.ts`, `review-links.controller.ts`, `levels.controller.ts`, `languages.controller.ts`, `session-types.controller.ts`, `point-rules.controller.ts`) use `async` handlers **without `try/catch -> next(err)`** under Express `4.21.1`. Any thrown `{ status: 404/400/410 }` error hangs until timeout!
3. **P0 Auth Bug — Family Profile Switch Does Not Issue a Target `refreshToken` (`VERIFIED`)**:
   - [users.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/users/users.service.ts#L699-L761) (`switchFamilyProfile`) returns `{ token, user }` for the child without a `refreshToken`. When `token` expires, `/auth/refresh` uses the **parent's** `refreshToken`, silently reverting the JWT identity to the parent while the UI still displays the child, causing `403` IDOR errors on `/students/:childId/*`!
4. **P1 Auth Bug — Refresh Token 60s Grace Window Returns Revoked `oldToken` (`VERIFIED`)**:
   - [auth.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/auth/auth.service.ts#L234-L253) returns `{ accessToken, refreshToken: oldToken }` when concurrent requests hit `/auth/refresh` within 60s. Because `oldToken` is already marked `revoked: true`, the next refresh after 60s fails with `401` and logs the user out! Mobile `Dio` `QueuedInterceptorsWrapper` prevents concurrent refresh calls client-side, and backend should omit overwriting `refreshToken` during grace hits.
5. **P1 Bug — Broken `/students/me/dashboard` Call in `StudentExamsAndWalletModal` (`VERIFIED`)**:
   - [StudentExamsAndWalletModal.tsx](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/components/student/StudentExamsAndWalletModal.tsx#L24) calls `GET /students/me/dashboard`, which is always rejected with HTTP `400` by `validateUuidParam('id')` ([validateUuid.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/middleware/validateUuid.ts)). Mobile must always pass `user.id` or `studentProfile.id` UUID.
6. **Hybrid Image Storage (Inline Base64 WebP on Vercel vs `/uploads/` on Docker) (`VERIFIED`)**:
   - [imageProcessor.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/utils/imageProcessor.ts#L22-L25) returns `data:image/webp;base64,...` on Vercel Serverless. List endpoints (`GET /users`, `GET /games/leaderboard`, `GET /payments`) embed these base64 strings directly in JSON. Flutter requires a custom `EngrewAdaptiveImage` widget with decoded `Uint8List` caching.
7. **Serverless vs Stateful Background Jobs & SSE (`VERIFIED`)**:
   - Production frontend points to Vercel Serverless (`backend-red-xi-76.vercel.app`), where [backend/api/index.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/api/index.ts) runs instead of [backend/src/index.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/index.ts). Thus `startReminderJob()` (`setInterval` 60s) does NOT run continuously on Vercel, and SSE connections terminate on serverless function timeouts. Mobile must combine foreground SSE + on-device `flutter_local_notifications` scheduled reminders + FCM/APNs push notifications.
8. **Direct `prisma.notification.create` Bypassing Real-Time SSE Bus (`VERIFIED`)**:
   - `reminderJob.ts`, `payments.service.ts` (`approvePayment`), `lessons.service.ts` (`markAttendance`), `level-exams.service.ts`, `free-trials.service.ts`, and `users.service.ts` (`addBonusLessonsToStudent`) call `prisma.notification.create` directly instead of `notificationService.createNotification()`, bypassing real-time push! Routing all 6 through `notificationService.createNotification()` will automatically power both SSE and mobile FCM/APNs push!
9. **Non-Expiring Session Balances vs Legacy "30-Day" UI Copy (`VERIFIED`)**:
   - Although older UI strings and `schema.prisma` comments mention "30-day validity", [packages.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/packages/packages.service.ts#L161-L164), [payments.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/payments/payments.service.ts#L99-L101), and [reminderJob.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/jobs/reminderJob.ts#L107-L115) explicitly enforce **non-expiring session balances (`3650 days`, `expiresAt: null`)** valid until all sessions are consumed. Mobile copy must reflect accurate business rules (only displaying an expiry badge when `expiresAt != null`, e.g., 365-day gift bonus lessons).
10. **Game Types Schema vs Active Renderers (`VERIFIED`)**:
    - `GameType` enum defines 12 values, of which **7** are actively rendered on web (`FLASHCARD`, `QUIZ`, `MATCHING`, `SENTENCE_BUILDER`, `WORD_SCRAMBLE`, `SPEED_ROUND`, plus `PRONUNCIATION` mapped to `FlashcardGame`), while **5** (`FILL_BLANK`, `LISTENING`, `DRAG_DROP`, `CROSSWORD`, `MEMORY_CARDS`) exist in the schema without web UI components.
11. **Dual Legacy vs Dynamic Level & Balance Fields (`VERIFIED`)**:
    - `Student` maintains both `level: HebrewLevel` (enum) and `levelId: String?` (`Level` model) plus `learningTracks: StudentLearningTrack[]`, and both `Student.balance: Decimal` (`BalanceTransaction`) and `StudentSessionBalance[]` (`SessionBalanceLedger`). Mobile models must gracefully read both (`levelModel?.code ?? level` and `sessionBalances` with fallback to `StudentPackage`).
12. **Missing Self-Service Account Deletion & Password Recovery Endpoints (`VERIFIED`)**:
    - No `POST /auth/forgot-password` (passwords are reset by Admin via `POST /users/:id/reset-password` or WhatsApp support) and no `DELETE /auth/me` account deletion request endpoint (required by Apple App Store Guideline 5.1.1(v) & Google Play User Data policy if account/lead creation paths are present).
