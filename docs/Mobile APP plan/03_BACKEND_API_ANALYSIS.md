# 03 — BACKEND ARCHITECTURE & COMPLETE API ANALYSIS

> **Important Stack Clarification (`VERIFIED`):**  
> Section 5 of the Master Prompt conditionally asks: *"If the existing backend uses ASP.NET Core / C# / .NET, investigate..."*. Direct repository inspection confirms the existing production backend is **NOT** ASP.NET Core — it is a **Node.js 20 + Express 4.21.1 + TypeScript 5.6.3 + Prisma 5.22.0 + PostgreSQL (Supabase) + Redis (`ioredis` 6.0.0)** modular monolith. Every architectural concern listed in Section 5 (modular boundaries, controllers/routers, services, ORM/database context, JWT & refresh rotation, dynamic RBAC policies, middleware, Zod validation, error handling, caching, real-time SSE/PubSub, file storage, background jobs, logging, and `/api/v1` versioning) has been exhaustively audited below against actual source files.

---

## 1. Existing Backend Architecture (`VERIFIED`)

### 1.1 Modular Structure & Clean Boundaries
Located in [backend/src/](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/app.ts), the backend follows a **3-tier Domain-Module Architecture**:
1. **Transport / Routing Layer (`*.router.ts` + `middleware/*`)**: Express routers mounted under `/api/v1/<module>`, applying `authenticate`, `requireRoles(...)`, `requirePermission(...)`, `validateUuidParam(...)`, `authorizeStudentAccess`, and rate limiters (`authLimiter`, `apiLimiter`, `placementTestLimiter`).
2. **Controller & Validation Layer (`*.controller.ts`)**: Parses HTTP params/query/body using **Zod** schemas (in 19 modules; inline in 4 routers; unvalidated raw `req.body` in 5 admin config controllers — documented below) and formats JSON responses.
3. **Application & Domain Service Layer (`*.service.ts`)**: Encapsulates transactional business rules (`prisma.$transaction`), double-entry ledger accounting, XP/Coin calculations, Redis/memory cache invalidation, audit logging (`AuditLog`), and notification triggers (`NotificationService`).
4. **Data Access Layer (`config/database.ts` + `prisma/schema.prisma`)**: Singleton `PrismaClient` with automatic serverless PgBouncer optimization (`pgbouncer=true`, `connection_limit=2`, `pool_timeout=20`, `connect_timeout=20`).

### 1.2 Middleware Chain ([backend/src/app.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/app.ts))
1. `app.disable('x-powered-by')`
2. `helmet(...)` — CSP, `crossOriginResourcePolicy: 'cross-origin'`, `frameguard: 'sameorigin'`, HSTS (`31536000s` in prod).
3. `compression({ threshold: 1024 })` — Gzip compression for payloads >1 KB.
4. `cors(...)` — Allowlist (`localhost:3000/5173`, `*.engrew.com`, `FRONTEND_URL`), `credentials: true`. Crucially, line 97 (`if (!origin) return true;`) permits native iOS/Android `Dio` requests out-of-the-box.
5. `apiLimiter` on `/api/` — `600 requests / 15 min / IP` backed by `ResilientRedisStore` (50ms Redis race timeout falling back seamlessly to in-memory store).
6. `express.json({ limit: '2mb' })` & `express.urlencoded({ limit: '2mb' })` — Note: Base64 avatar uploads via `PATCH /api/v1/auth/profile` must stay under **2 MB JSON body** (~1.45 MB raw binary)! Multipart uploads on `/api/v1/payments` bypass `express.json` via Multer (`10 MB` limit).
7. `cookieParser()`
8. `sanitizePrototypePollution` — Recursively strips `__proto__`, `constructor`, `prototype` from `req.body`, `req.query`, `req.params`.
9. Vercel rewrite URL normalizer (`x-matched-path`, `/backend/api/index` stripping).
10. `express.static('uploads')` on `/uploads`.
11. `requestLogger` — Logs non-health API requests & latencies to `SystemLog`.
12. **26 `/api/v1/*` Module Routers**.
13. `errorHandler` — Formats `ZodError` (`400`), Prisma `P2002` (`409`), custom `{ status, message }` errors, RFC 6585 rate-limit headers (`Retry-After`, `X-RateLimit-Remaining`), masks `5xx` messages in production, and writes `WARN`/`CRITICAL` entries to `SystemLog`.

### 1.3 Authentication, JWT, Refresh Rotation & Dynamic RBAC
- **Token Extraction ([auth.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/middleware/auth.ts#L20-L28))**: Accepts `Authorization: Bearer <token>` (primary for Flutter!), `?token=<token>` query string (used only by browser `EventSource`), or `cookies.accessToken`.
- **User Status Cache**: `authenticate` caches `{ id, email, role, isActive, lockedUntil }` under `auth:user:${userId}` for `30s`, invalidated on user update/deactivation.
- **JWT Configuration ([jwt.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/utils/jwt.ts) & [env.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/config/env.ts))**: `HS256` signed `{ userId, email, role }`. (`env.ts` defaults `JWT_EXPIRES_IN='7d'`, `render.yaml` sets `'15m'`; `RefreshToken.expiresAt` in DB is `7d`).
- **Mobile-Ready Dual Transport ([auth.controller.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/auth/auth.controller.ts))**:
  - `POST /auth/login` returns `{ user, accessToken, refreshToken }` in JSON body (in addition to `httpOnly` cookie).
  - `POST /auth/refresh` reads `req.body?.refreshToken || req.cookies?.refreshToken` and returns rotated `{ accessToken, refreshToken }` in JSON body!
  - `POST /auth/logout` reads `req.cookies.refreshToken || req.body.refreshToken` and revokes the SHA-256 hash in `RefreshToken`.
  - **100% Reusable for Flutter without changing web cookie behavior!**

### 1.4 Caching, Real-Time SSE, File Storage & Background Jobs
- **Caching ([lib/cache.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/lib/cache.ts))**: `getCachedOrFetch(key, ttlSeconds, fetcher)` uses Redis (`REDIS_URL`, TLS-ready for Upstash `rediss://`) with automatic fallback to in-process `Map` + `inFlightPromises` Single-Flight stampede protection.
- **Real-Time Stream ([notifications.service.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/notifications/notifications.service.ts))**: Server-Sent Events (`GET /api/v1/notifications/stream`) with Redis Pub/Sub channel `engrew:notifications:bus` for multi-instance fan-out. No WebSockets / SignalR are used.
- **File Storage ([imageProcessor.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/utils/imageProcessor.ts))**: Resizes uploaded images to max `1200×1200` WebP via `sharp`. On Vercel Serverless (`process.env.VERCEL`), returns inline `data:image/webp;base64,...` stored directly in PostgreSQL `TEXT` columns (`User.avatarUrl`, `Payment.screenshotUrl`); on Docker/VPS, writes `/uploads/<subFolder>/<file>.webp`.
- **Background Processing ([reminderJob.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/jobs/reminderJob.ts) & [system-logs.router.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/modules/system-logs/system-logs.router.ts#L67))**:
  - `startReminderJob()` runs every 60s **only** in stateful deployments (`src/index.ts`), NOT on Vercel Serverless (`api/index.ts`), though manual sweep exists at `POST /api/v1/notifications/reminders/trigger-check`.
  - Daily DB log/token cleanup exists at `GET /api/v1/system-logs/cron-maintenance` (guarded by `Bearer <CRON_SECRET>`).
- **OpenAPI / Swagger Status (`NOT FOUND`)**: No Swagger/OpenAPI spec file exists anywhere in the repository. All 212 endpoints below were extracted directly from the TypeScript routers, controllers, Zod schemas, and Prisma services.

---

## 2. Complete API Inventory (All 212 Route Handlers Across 26 Modules + Root)

> **Conventions:** All module paths are prefixed with `/api/v1`.  
> **Standard Error Shape (`errorHandler.ts`):** `{ "error": "string", "message"?: "string", "details"?: [{ "path": "string", "message": "string" }], "retryAfterSeconds"?: number, "lockedUntil"?: "ISO", "remainingAttempts"?: number }`.  
> **Pagination Note:** Unless explicitly stated in the `Query / Pagination` column, list endpoints return unpaginated arrays (or fixed `take: 50..250` caps).

### 2.1 Root & Health (`backend/src/app.ts`)

| Method | Full Path | Auth / Rate Limit | Request | Response (`200`) | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/` | Public | — | `{ status: "ok", service, database, version: "2.5.0", timestamp }` | Connectivity probe |
| `GET` | `/health`, `/api/health`, `/api/v1/health` | Public (`apiLimiter` on `/api/*`) | — | `{ status: "ok", service: "LearnHebrew API", timestamp }` | Health check (`[1]`) |

### 2.2 Auth Module (`/api/v1/auth` — `modules/auth/*`)

| Method | Endpoint | Auth / Guard | Request Body / Params | Response Structure | Entities & Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `POST` | `/auth/login` | Public + `authLimiter` (`10/15m` failed) | `{ email: string(email), password: string }` | `200`: `{ user: UserWithProfiles & { permissions: string[] }, accessToken, refreshToken }` (+ cookie). `401`: `{ error, remainingAttempts }`. `403`: deactivated. `429`: `{ error, retryAfterSeconds, lockedUntil, remainingAttempts: 0 }` | `User`, `RefreshToken`, `AuditLog`, `SystemLog` (`[1]`) |
| `POST` | `/auth/refresh` | Public (Refresh JWT) | `{ refreshToken: string }` (or cookie) | `200`: `{ accessToken, refreshToken }`. `401`: `{ message }` | `RefreshToken` (`[2]` — fix 60s grace `oldToken`) |
| `POST` | `/auth/logout` | `authenticate` | `{ refreshToken?: string }` (or cookie) | `200`: `{ message: "Logged out successfully" }` | `RefreshToken`, `AuditLog` (`[1]`) |
| `POST` | `/auth/change-password` | `authenticate` | `{ oldPassword: string, newPassword: string(min 8) }` | `200`: `{ message }` (clears `mustChangePw = false`). `400`: wrong old password | `User`, `AuditLog` (`[1]`) |
| `PATCH` | `/auth/profile` | `authenticate` | `{ firstName?, lastName?, languagePref?: 'en'\|'he'\|'ar', avatarUrl?: string\|null }` (`avatarUrl` accepts `data:image/*;base64,...` ≤2MB JSON → Sharp WebP) | `200`: `{ user, message }` | `User`, `AuditLog` (`[1]`) |
| `GET` | `/auth/me` | `authenticate` | — | `200`: `{ user: UserWithProfilesAndActivePackages & { permissions: string[] } }` | `User`, `Student`, `Teacher` (`[1]`) |

### 2.3 Users & Family Management Module (`/api/v1/users` — `modules/users/*`)

| Method | Endpoint | Auth / Permissions | Query / Body | Response Structure | Entities & Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/users` | `ADMIN`, `SUPER_ADMIN`, `SALES`, `CS` + `users:view` | Query: `role?`, `search?`, `isActive?` (`take: 250`, no cursor/page!) | `200`: `{ users: UserCRMItem[] }` (includes parent, children, packages, balances, next lesson, tracks) | `User`, `Student`, `Teacher` (`[2]` — add pagination & optional `?excludeBase64Avatars=true`) |
| `POST` | `/users` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `users:create` | Body: `{ firstName, lastName, email?, phone?, parentId?, isParent?, familyRole?, password?, role?, roleDefinitionId?, languagePref?, nativeLanguageId?, learningLanguageId?, levelId?, level?, packageId?, paymentScreenshotUrl?, paymentScreenshotOriginalName?, paymentNotes?, bio?, specialties? }` | `201`: `{ user }` | `User`, `Student`/`Teacher`, `StudentPackage`, `Payment` (`[1]`) |
| `GET` | `/users/:id` | `authenticate` (**⚠️ Missing IDOR check — see Sec 3.5!**) | Param: `id` | `200`: `{ user }` | `User` (`[2]` — add self/admin ownership check!) |
| `PATCH` | `/users/:id` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `users:edit` | Body: partial user + student/teacher profile fields | `200`: `{ user }` | `User`, `Student`, `Teacher` (`[2]` — seed `users:edit` for `SALES` if intended) |
| `DELETE` | `/users/:id` | `ADMIN`, `SUPER_ADMIN` + `users:delete` | Param: `id` (Soft-deactivates `isActive = false`) | `200`: `{ message: "User deactivated successfully" }` | `User` (`[1]`) |
| `POST` | `/users/:id/reset-password` | `ADMIN`, `SUPER_ADMIN` + `users:reset_password` | Body: `{ newPassword?: string }` (defaults `'LearnHebrew@2026'`, sets `mustChangePw = true`) | `200`: `{ message, tempPassword }` | `User` (`[1]`) |
| `PUT` | `/users/:id/notification-preferences` | `authenticate` (`:id` supports `'me'` or UUID; **⚠️ validate self/admin on UUID!**) | Body: `{ reminder24hEnabled?, reminder1hEnabled?, reminder24hMinutes?, reminder1hMinutes?, mutedCategories?: string[] }` | `200`: `{ preferences }` | `UserNotificationPreference` (`[2]`) |
| `GET` | `/users/:id/family` | `authenticate` | Param: `id` | `200`: `{ hasFamily, parentId, parent, children, members }` | `User` (`[2]` — verify self/family/staff ownership) |
| `POST` | `/users/:id/children` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `users:create` | Param: `id` (parentId); Body: child `createUserSchema` | `201`: `{ user: child }` | `User`, `Student` (`[1]`) |
| `POST` | `/users/:id/link-family` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `users:edit` | Param: `id` (parentId); Body: `{ childUserId, familyRole? }` | `200`: `{ user, message }` | `User` (`[1]`) |
| `DELETE` | `/users/:id/unlink-family` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `users:edit` | Param: `id` (childUserId) | `200`: `{ user, message }` | `User` (`[1]`) |
| `PUT` | `/users/:id/profile` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `users:edit` | Body: `{ firstName?, lastName?, email?, phone?, nativeLanguageId?, learningTracks?: [{ languageId?, languageCode, levelId?, levelCode }], packageId?, notes? }` | `200`: `{ success: true, user }` | `User`, `Student`, `StudentLearningTrack`, `StudentPackage` (`[1]`) |
| `POST` | `/users/:id/bonus-lesson` | `ADMIN`, `SUPER_ADMIN`, `CS`, `SALES` + `students:adjust_balance` | Body: `{ sessionTypeId: string, quantity?: 1..50, reason?: string }` | `201`: `{ success: true, balance, addedQuantity, sessionType }` | `StudentSessionBalance`, `SessionBalanceLedger`, `Notification` (`[1]`) |

### 2.4 Students Module (`/api/v1/students` — `modules/students/*`)
*(Note: `:id` accepts EITHER `Student.id` OR `User.id`, validated as UUID via `validateUuidParam('id')` and guarded against IDOR via `authorizeStudentAccess`.)*

| Method | Endpoint | Auth / Guard | Params / Body | Response Structure | Entities & Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/students/family/profiles` | `authenticate` | — | `200`: `{ hasFamily, parentId, parent, children, members }` | `User`, `Student` (`[1]`) |
| `POST` | `/students/family/switch/:targetUserId` | `authenticate` (verifies same family) | Param: `targetUserId` | `200`: `{ token, user }` (**Missing `refreshToken`!**) | `User` (`[2]` — add `refreshToken` issuance!) |
| `GET` | `/students` | `authenticate` (**⚠️ Router comment says Admin/Teacher restricted in service, but `listStudentsHandler` has NO role check!**) | — | `200`: `{ students }` | `Student` (`[2]` — add `requireRoles(ADMIN, SUPER_ADMIN, SALES, CS, TEACHER)`!) |
| `GET` | `/students/:id` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` (UUID) | `200`: `{ student }` (includes user, packages, learningTracks, levelModel, equipped items) | `Student` (`[1]`) |
| `PATCH` | `/students/:id/level` | `authenticate` + UUID + `authorizeStudentAccess` (**⚠️ Should restrict to Teacher/Admin so Student cannot self-promote!**) | Body: `{ level: HebrewLevel }` | `200`: `{ student }` | `Student` (`[2]` — restrict role!) |
| `GET` | `/students/:id/dashboard` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` (`15s` cache) | `200`: `{ student, upcomingLessons(3), activePackage, recentHomework(10), pointsHistory(5), recentLessons(5), sessionBalances }` | Aggregated Student Hub (`[1]`) |
| `GET` | `/students/:id/progress` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` | `200`: `{ student, summary, weeklyAttendance(8 wks), gameAccuracy, progression }` | `Lesson`, `PointsLedger`, `StudentGameSession`, `Homework` (`[1]`) |
| `GET` | `/students/:id/certificates` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` | `200`: `{ certificates: Certificate[] }` | `Certificate` (`[1]`) |
| `POST` | `/students/:id/certificates` | `authenticate` + UUID + `authorizeStudentAccess` | Body: `{ packageId?, customTitle?, customTitleHe? }` | `200`: `{ certificate, message }` | `Certificate` (`[1]`) |
| `GET` | `/students/:id/lessons` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` | `200`: `{ lessons }` | `Lesson`, `LessonFeedback`, `TeacherSurvey` (`[1]`) |
| `GET` | `/students/:id/packages` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` | `200`: `{ packages: StudentPackage[] }` | `StudentPackage`, `Package` (`[1]`) |
| `GET` | `/students/:id/points` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` | `200`: `{ totalPoints, streakDays, ledger: PointsLedger[] }` | `Student`, `PointsLedger` (`[1]`) |
| `GET` | `/students/:id/homework` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` | `200`: `{ homework: Homework[] }` | `Homework`, `HomeworkTemplate` (`[1]`) |
| `GET` | `/students/:id/transactions` | `authenticate` + UUID + `authorizeStudentAccess` | Param: `id` (`20s` cache) | `200`: `{ studentId, currentBalance, summary: { totalDeposited, totalSpent, totalRefunded, transactionCount }, transactions: ReceiptData[] }` | `SessionBalanceLedger`, `BalanceTransaction`, `StudentPackage` (`[1]`) |

### 2.5 Teachers Module (`/api/v1/teachers` — `modules/teachers/*`)
*(Note: `:id` accepts `Teacher.id` OR `User.id`.)*

| Method | Endpoint | Auth / Guard | Params / Body | Response Structure | Entities & Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/teachers` | Public (`120s` cache + HTTP cache headers) | — | `200`: `{ teachers }` (includes user, available `timeSlots`, scheduled `lessons` from -24h, `_count.lessons`) | `Teacher`, `TimeSlot`, `Lesson` (`[1]`) |
| `GET` | `/teachers/:id` | Public | Param: `id` | `200`: `{ teacher }` | `Teacher`, `TimeSlot` (`[1]`) |
| `GET` | `/teachers/:id/slots` | Public (`15s` cache) | Param: `id` | `200`: `{ slots: TimeSlot[] }` | `TimeSlot` (`[1]`) |
| `GET` | `/teachers/:id/calendar` | `authenticate` (`15s` cache) | Param: `id` (lessons windowed to `-30d..future`) | `200`: `{ lessons, slots, defaultZoomLink }` | `Lesson`, `TimeSlot`, `Teacher` (`[1]`) |
| `PATCH` | `/teachers/:id/zoom-link` | `authenticate` (**⚠️ Verify self-teacher or Admin!**) | Body: `{ zoomLink: string(url) }` | `200`: `{ teacher, message }` | `Teacher`, `TimeSlot` (`[2]`) |
| `POST` | `/teachers/:id/slots` | `authenticate` | Body: `{ dayOfWeek: 0..6, date?, startTime: "HH:MM", endTime?, durationMinutes?, slotType?: 'REGULAR'\|'ONE_TIME', zoomLink?, saveAsDefault? }` (≤45d ahead) | `201`: `{ slot }` | `TimeSlot`, `Teacher` (`[1]`) |
| `POST` | `/teachers/:id/slots/batch` | `authenticate` | Body: `{ dayOfWeek?, daysOfWeek?: number[], slots: [{ startTime, endTime? }], slotType?, zoomLink? }` | `201`: `{ addedCount, daysCount }` | `TimeSlot` (`[1]`) |
| `POST` | `/teachers/:id/slots/copy-day` | `authenticate` | Body: `{ sourceDayOfWeek: 0..6, targetDaysOfWeek: number[] }` | `200`: `{ addedCount }` | `TimeSlot` (`[1]`) |
| `DELETE` | `/teachers/:id/slots/day/:dayOfWeek` | `authenticate` | Params: `id`, `dayOfWeek` (clears unbooked slots) | `200`: `{ deletedCount }` | `TimeSlot` (`[1]`) |
| `DELETE` | `/teachers/:id/slots/:slotId` | `authenticate` | Params: `id`, `slotId` | `200`: `{ message }` | `TimeSlot` (`[1]`) |
| `GET` | `/teachers/:id/students` | `authenticate` (`20s` cache) | Param: `id` | `200`: `{ students: TeacherStudentWithStats[] }` | `Student`, `Lesson`, `Homework`, `StudentLevelExam` (`[1]`) |

### 2.6 Packages & Coupons Module (`/api/v1/packages` — `modules/packages/*`)

| Method | Endpoint | Auth / Permissions | Body / Params | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/packages` | Public (`300s` cache) | — | `200`: `{ packages: PackageWithSessionItems[] }` | `[1]` |
| `POST` | `/packages/validate-coupon` | Public | `{ code: string, amount?: number }` | `200`: `{ valid: true, code, discountType, discountValue, discountAmount, finalAmount, description, descriptionHe }`. `400`: invalid/expired | `[1]` |
| `POST` | `/packages/grant-credits` | `ADMIN`, `SUPER_ADMIN` + `students:adjust_balance` | `{ studentId, credits: int>0, reason? }` | `201`: `{ studentPackage }` | `[1]` |
| `POST` | `/packages` | `ADMIN`, `SUPER_ADMIN` + `packages:create` | `{ name, nameHe, description?, descriptionHe?, price, originalPrice?, onSale?, isPopular?, currency: 'USD'\|'ILS', validityDays?, sessionItems?: [{ sessionTypeId, quantity }] }` | `201`: `{ package }` | `[1]` |
| `PATCH` | `/packages/:id` | `ADMIN`, `SUPER_ADMIN` + `packages:edit` | Partial package schema | `200`: `{ package }` | `[1]` |
| `DELETE` | `/packages/:id` | `ADMIN`, `SUPER_ADMIN` + `packages:delete` | Param: `id` | `200`: `{ message }` | `[1]` |
| `POST` | `/packages/:id/assign` | `ADMIN`, `SUPER_ADMIN`, `SALES` + `packages:assign` | `{ studentId, startDate?, customCredits? }` | `201`: `{ studentPackage }` | `[1]` |
| `GET` | `/packages/coupons/all` | `ADMIN`, `SUPER_ADMIN` + `packages:view` | — | `200`: `{ coupons }` | `[1]` |
| `POST` | `/packages/coupons` | `ADMIN`, `SUPER_ADMIN` + `packages:create` | `{ code, discountType?, discountValue, minSpend?, maxUses?, expiresAt?, description?, descriptionHe? }` | `201`: `{ coupon }` | `[1]` |
| `DELETE` | `/packages/coupons/:id` | `ADMIN`, `SUPER_ADMIN` + `packages:delete` | Param: `id` | `200`: `{ message }` | `[1]` |

### 2.7 Payments Module (`/api/v1/payments` — `modules/payments/*`)

| Method | Endpoint | Auth / Permissions | Request | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/payments` | `authenticate` + `payments:view_all` | Query: `status?`, `studentId?` (`SALES` auto-filtered to own `createdById`) | `200`: `Payment[]` (bare array!) | `[2]` — paginate & lazy-load Base64 `screenshotUrl` |
| `POST` | `/payments` | `SUPER_ADMIN`, `ADMIN`, `SALES` + `payments:create` | `multipart/form-data`: `screenshot` (file ≤10MB), `studentId`, `packageId`, `notes?` | `201`: `Payment` | `[1]` / `[5]` |
| `POST` | `/payments/upload` | `SUPER_ADMIN`, `ADMIN`, `SALES` | `multipart/form-data`: `screenshot` (file ≤10MB) | `200`: `{ screenshotUrl, originalName }` | `[1]` / `[5]` |
| `POST` | `/payments/:id/approve` | `SUPER_ADMIN`, `ADMIN` + `payments:approve` | Param: `id` | `200`: `{ payment, studentPackage }` | `[1]` |
| `POST` | `/payments/:id/reject` | `SUPER_ADMIN`, `ADMIN` + `payments:reject` | Param: `id`; Body: `{ reason?: string }` | `200`: `Payment` | `[1]` |

### 2.8 Lessons Module (`/api/v1/lessons` — `modules/lessons/*`)

| Method | Endpoint | Auth | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/lessons` | `authenticate` | Query: `studentId?`, `teacherId?`, `status?`, `from?`, `to?` (`take: 250`, auto-scoped for `STUDENT`/`TEACHER`) | `200`: `{ lessons: Lesson[] }` | `[1]` |
| `POST` | `/lessons` | `authenticate` | `{ studentId, teacherId, scheduledAt: ISO, durationMinutes?, timeSlotId?, lessonType?: 'REGULAR'\|'ONE_TIME', zoomLink? }` | `201`: `{ lesson }`. `400`: zero balance. `409`: teacher conflict | `[1]` |
| `POST` | `/lessons/regular` | `authenticate` | `{ studentId, teacherId, sessionTypeId?, durationMinutes?, recurringSlots: [{ dayOfWeek: 0..6, startTime: "HH:mm" }], zoomLink?, weeksCount?: 1..12 }` | `201`: `{ message, totalLessons, weeksCount, maxWeeklyAllowed, lessons }` | `[1]` |
| `GET` | `/lessons/:id` | `authenticate` | Param: `id` | `200`: `{ lesson }` | `[1]` |
| `PATCH` | `/lessons/:id` | `authenticate` | `{ teacherNotes?: string\|null, recordingUrl?: string\|null, zoomLink?: string\|null, status?: LessonStatus }` | `200`: `{ lesson }` | `[1]` |
| `DELETE` | `/lessons/:id` | `authenticate` | Body: `{ reason?: string }` (cancels & refunds +1 session if `SCHEDULED`) | `200`: `{ lesson, message }` | `[1]` |
| `POST` | `/lessons/:id/reschedule` | `authenticate` | `{ newTimeSlotId: uuid, newScheduledAt: ISO }` | `200`: `{ lesson, message }` | `[1]` |
| `POST` | `/lessons/:id/complete` | `authenticate` | Param: `id` (awards `LESSON_COMPLETED` XP + milestone coins) | `200`: `{ lesson, message }` | `[1]` |
| `POST` | `/lessons/:id/recording` | `authenticate` | `{ recordingUrl: string(url) }` | `200`: `{ lesson, message }` | `[1]` |
| `PUT` | `/lessons/:id/attendance` | `authenticate` | `{ status: 'ATTENDED'\|'ABSENT'\|'EXCUSED' }` | `200`: `{ lesson, message }` | `[1]` |

### 2.9 Homework & Template Bank Module (`/api/v1/homework` — `modules/homework/*`)

| Method | Endpoint | Auth / Permissions | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/homework/templates` | `SUPER_ADMIN`, `ADMIN` + `homework:view_bank` | Query: `level?`, `track?`, `search?`, `isActive?` | `200`: `{ templates }` | `[1]` |
| `POST` | `/homework/templates` | `SUPER_ADMIN`, `ADMIN` + `homework:manage_bank` | `createTemplateSchema` | `201`: `{ template, message }` | `[6]` (Desktop primary) |
| `GET` | `/homework/templates/:id` | `SUPER_ADMIN`, `ADMIN` + `homework:view_bank` | Param: `id` | `200`: `{ template }` | `[1]` |
| `PUT` | `/homework/templates/:id` | `SUPER_ADMIN`, `ADMIN` + `homework:manage_bank` | Partial template schema | `200`: `{ template, message }` | `[6]` |
| `DELETE` | `/homework/templates/:id` | `SUPER_ADMIN`, `ADMIN` + `homework:manage_bank` | Param: `id` | `200`: `{ success, message }` | `[1]` |
| `GET` | `/homework/catalog` | `SUPER_ADMIN`, `ADMIN`, `TEACHER` + `homework:view_bank` | Query: `level?`, `track?`, `search?` (`300s` cache) | `200`: `{ catalog }` | `[2]` (Seed `homework:view_bank` for `TEACHER`) |
| `POST` | `/homework/assign-template` | `SUPER_ADMIN`, `ADMIN`, `TEACHER` + `homework:assign` | `{ templateId: uuid, studentId, lessonId?, dueDate?, customNotes? }` | `201`: `{ homework, message }` | `[2]` (Seed `homework:assign` for `TEACHER`) |
| `GET` | `/homework/:id/solve` | `STUDENT`, `SUPER_ADMIN`, `ADMIN` | Param: `id` (sanitizes `correctAnswer` until submitted) | `200`: `{ homework, interactiveData }` | `[1]` |
| `POST` | `/homework/:id/submit-interactive` | `STUDENT` | `{ answers: Record<questionId, any> }` | `200`: `{ homework, score, maxScore, percentage, passed, breakdown, pointsAwarded, message }` | `[1]` |
| `GET` | `/homework` | `authenticate` | Query: `studentId?`, `teacherId?` (auto-scoped by role) | `200`: `{ homework }` | `[1]` |
| `POST` | `/homework` | `SUPER_ADMIN`, `ADMIN`, `TEACHER` | `{ studentId, teacherId, lessonId?, title, description?, attachmentUrl?, attachmentType?, dueDate? }` | `201`: `{ homework }` | `[1]` |
| `PATCH` | `/homework/:id/submit` | `authenticate` | `{ studentNote: string }` | `200`: `{ homework, message }` | `[1]` |
| `PATCH` | `/homework/:id/review` | `SUPER_ADMIN`, `ADMIN`, `TEACHER` | `{ teacherFeedback: string }` | `200`: `{ homework, message }` | `[1]` |

### 2.10 Games & Leaderboard Module (`/api/v1/games` — `modules/games/*`)

| Method | Endpoint | Auth / Roles | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/games` | `authenticate` | Query: `level?`, `gameType?`, `targetLanguage?`, `lessonId?`, `createdById?` (`60s` cache) | `200`: `{ games: Game[] }` | `[1]` |
| `GET` | `/games/leaderboard` | `authenticate` | Query: `period?: 'all_time'\|'weekly'\|'monthly'`, `level?` (`30s` cache, top 50) | `200`: `{ leaderboard: LeaderboardEntry[], period, level }` | `[2]` |
| `POST` | `/games/leaderboard/reset-season` | `ADMIN`, `SUPER_ADMIN` | `{ seasonKey?, seasonTitle?, seasonTitleHe? }` (awards Top-3 `Badge`s) | `200`: `{ message, badges }` | `[1]` |
| `GET` | `/games/:id` | `authenticate` | Param: `id` | `200`: `{ game }` | `[1]` |
| `GET` | `/games/:id/access` | `authenticate` | Param: `id` | `200`: `{ hasAccess, unlock? }` | `[1]` |
| `POST` | `/games/:id/unlock` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | `{ studentId, lessonId }` | `200`: `{ unlock, message }` | `[1]` |
| `POST` | `/games` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | `{ title, titleHe, description?, gameType, targetLanguage?, level, lessonId?, configJson, pointsReward? }` | `201`: `{ game }` | `[1]` |
| `PUT` & `PATCH` | `/games/:id` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | Partial game schema | `200`: `{ game }` | `[1]` |
| `DELETE` | `/games/:id` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | Param: `id` | `200`: `{ message }` | `[1]` |
| `POST` | `/games/:id/play` | `authenticate` (`STUDENT` checked in service) | `{ score: 0..100, completed?: boolean }` | `200`: `{ session, pointsEarned, potentialPoints, totalPointsAlreadyEarned, previousBestScore }` | `[1]` |

### 2.11 Gamification Store Module (`/api/v1/store` — `modules/store/*`)

| Method | Endpoint | Auth / Permissions | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/store/items` | `authenticate` | Query: `type?`, `rarity?`, `maxCost?`, `activeOnly?` | `200`: `StoreItem[]` (bare array) | `[1]` |
| `GET` | `/store/items/:id` | `authenticate` | Param: `id` | `200`: `StoreItem` | `[1]` |
| `GET` | `/store/my-coins` | `STUDENT` | — | `200`: `{ coins, transactions(20), totalEarned, totalSpent }` | `[1]` |
| `GET` | `/store/my-inventory` | `STUDENT` | — | `200`: `StudentStoreItemWithItem[]` | `[1]` |
| `POST` | `/store/redeem` | `STUDENT` | `{ storeItemId: uuid }` | `200`: `{ success: true, coinsAfter, item }`. `400`: insufficient coins. `409`: already owned | `[1]` |
| `POST` | `/store/equip` | `STUDENT` | `{ storeItemId: uuid, equip: boolean }` | `200`: `{ success: true, equippedAvatarFrame, equippedNickname }` | `[1]` |
| `POST` | `/store/items` | `store:manage_items` | `createItemSchema` | `201`: `StoreItem` | `[6]` |
| `PUT` | `/store/items/:id` | `store:manage_items` | Partial `createItemSchema` | `200`: `StoreItem` | `[1]` / `[6]` |
| `DELETE` | `/store/items/:id` | `store:manage_items` | Param: `id` (soft-deactivates `isActive = false`) | `200`: `StoreItem` | `[1]` |
| `POST` | `/store/grant-coins` | `store:grant_coins` | `{ studentId: uuid, amount: int!=0, reason: string }` | `200`: `{ coinsAfter, transaction }` | `[1]` |
| `GET` | `/store/transactions` | `store:view_transactions` | Query: `page?`, `limit?`, `studentId?`, `type?`, `search?`, `startDate?`, `endDate?` (Paginated!) | `200`: `{ transactions, total, page, limit, totalPages }` | `[1]` |
| `GET` | `/store/transactions/:studentId` | `store:view_transactions` | Param: `studentId` | `200`: `CoinTransaction[]` | `[1]` |

### 2.12 Practice Shorts Module (`/api/v1/shorts` — `modules/shorts/*`)

| Method | Endpoint | Auth / Permissions | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/shorts` | `authenticate` + `shorts:view` | Query: `levelCode?`, `languageTrack?`, `tracks?` (`take: 100`) | `200`: `{ success: true, shorts: PracticeShortItem[] }` | `[1]` / `[3]` |
| `POST` | `/shorts/:id/interact` | `authenticate` + `shorts:view` | `{ isLiked?: boolean, isSaved?: boolean, watchedSeconds?: number }` | `200`: `{ success: true, interaction }` | `[1]` |
| `POST` | `/shorts/:id/view` | `authenticate` + `shorts:view` | Param: `id` | `200`: `{ success: true }` | `[1]` |
| `GET` | `/shorts/admin/all` | `authenticate` + `shorts:manage` | — (`take: 200`) | `200`: `{ success: true, shorts }` | `[1]` |
| `POST` | `/shorts` | `authenticate` + `shorts:manage` | `createShortSchema` | `201`: `{ success: true, short }` | `[1]` |
| `PUT` | `/shorts/:id` | `authenticate` + `shorts:manage` | Partial `createShortSchema` | `200`: `{ success: true, short }` | `[1]` |
| `DELETE` | `/shorts/:id` | `authenticate` + `shorts:manage` | Param: `id` | `200`: `{ success: true, message }` | `[1]` |
| `POST` | `/shorts/admin/reorder` | `authenticate` + `shorts:manage` | `{ items: [{ id, sortOrder }] }` | `200`: `{ success: true, message }` | `[1]` |

### 2.13 Recorded Sessions Module (`/api/v1/recorded-sessions` — `modules/recorded-sessions/*`)

| Method | Endpoint | Auth / Roles | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/recorded-sessions` | `authenticate` | Query: `studentId?`, `teacherId?`, `category?` (`60s` cache) | `200`: `{ sessions: RecordedSession[] }` | `[1]` / `[3]` |
| `POST` | `/recorded-sessions` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | `{ studentId?, lessonId?, title, titleHe?, description?, category, sessionNumber?, videoUrl, durationMinutes? }` | `201`: `{ session, message }` | `[1]` |
| `PATCH` | `/recorded-sessions/:id` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | Partial session schema | `200`: `{ session, message }` | `[1]` |
| `DELETE` | `/recorded-sessions/:id` | `TEACHER`, `ADMIN`, `SUPER_ADMIN` | Param: `id` | `200`: `{ message }` | `[1]` |

### 2.14 Level Exams Module (`/api/v1/level-exams` — `modules/level-exams/*`)
*(⚠️ All 6 handlers in `level-exams.controller.ts` require `try/catch -> next(err)` wrapper!)*

| Method | Endpoint | Auth / Roles | Params / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/level-exams` | `authenticate` | — | `200`: `LevelExam[]` (⚠️ includes `questions` with `correctAnswer`! Restrict full questions to Admin/Teacher or strip for Student!) | `[2]` |
| `POST` | `/level-exams` | `SUPER_ADMIN`, `ADMIN` | `{ levelId, title, titleHe, description?, passingScore?, questions }` | `201`: `LevelExam` | `[6]` |
| `POST` | `/level-exams/:examId/open/:studentId` | `SUPER_ADMIN`, `ADMIN`, `TEACHER` | Params: `examId`, `studentId` | `200`: `StudentLevelExam` | `[2]` |
| `GET` | `/level-exams/my-exams` | `authenticate` | — | `200`: `StudentLevelExam[]` | `[2]` |
| `POST` | `/level-exams/:id/submit` | `authenticate` | Param: `id` (attemptId); Body: `{ answers: Record<qId, ans> }` | `200`: `StudentLevelExam` (auto-promotes `Student.levelId` & `+100 XP` on pass) | `[2]` |
| `POST` | `/level-exams/:id/reset` | `SUPER_ADMIN`, `ADMIN` | Param: `id` (attemptId) | `200`: `StudentLevelExam` | `[2]` |

### 2.15 Placement Test Module (`/api/v1/placement-test` — `modules/placement-test/*`)

| Method | Endpoint | Auth / Limiter | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/placement-test/assessments` | Public (`300s` cache) | — | `200`: `{ assessments: PublicAssessment[] }` | `[1]` |
| `GET` | `/placement-test/config` | Public (`300s` cache) | Query: `assessment?` (id or slug; omits `correctOption`) | `200`: `{ assessment, questions, total }` | `[1]` |
| `POST` | `/placement-test/check-eligibility` | Public + `placementTestLimiter` (`20/15m`) | `{ email, phone, assessmentId? }` | `200`: `{ eligible: boolean, submission? }` | `[1]` |
| `POST` | `/placement-test/check-answer` | Public (**⚠️ Add `placementTestLimiter` or separate quiz limiter!**) | `{ assessmentId?, questionId?, orderNumber?, selectedOption }` | `200`: `{ questionId, orderNumber, isCorrect, isDontKnow, isMistake, correctOption, explanation* }` | `[1]` |
| `POST` | `/placement-test/submit` | Public + `placementTestLimiter` (`20/15m`) | `submitSchema` (`firstName`, `lastName`, `email`, `phone`, `nativeLanguage`, `timeSpentSeconds?`, `answers[]`) | `201`: `{ submission, evaluatedLevel, score, totalQuestions, wrongCount, stoppedEarly }` | `[1]` |
| `GET` | `/placement-test/admin/assessments` | Staff + `placement_test:view_submissions` | — | `200`: `{ assessments }` | `[2]` (Seed perms) |
| `POST/PUT/DELETE` | `/placement-test/admin/assessments(/:id)` | `SUPER_ADMIN`, `ADMIN` + `placement_test:manage_assessments` | `assessmentSchema` | `201`/`200`: `{ success: true, assessment? }` | `[6]` |
| `GET` | `/placement-test/submissions` | Staff + `placement_test:view_submissions` | Query: `level?`, `search?`, `assessmentId?`, `page?`, `limit?` | `200`: `{ submissions, stats, pagination }` | `[2]` |
| `GET` | `/placement-test/submissions/:id` | Staff + `placement_test:view_submissions` | Param: `id` | `200`: `PlacementTestSubmission` | `[2]` |
| `POST` | `/placement-test/submissions/:id/allow-retake` | `SUPER_ADMIN`, `ADMIN`, `CS` + `placement_test:allow_retake` | Param: `id` | `200`: `{ success: true, submission }` | `[2]` |
| `POST` | `/placement-test/submissions/:id/convert-to-student` | Staff + `placement_test:convert_student` | Param: `id` | `200`: `{ success: true, user, tempPassword }` | `[2]` |
| `GET/POST/PUT/DELETE` | `/placement-test/questions(/:id)` | Staff / Admin + `placement_test:*` | Question payload | `200`: `{ questions }` / `{ success: true, question? }` | `[6]` |

### 2.16 Free Trials Module (`/api/v1/free-trials` — `modules/free-trials/*`)

| Method | Endpoint | Auth / Permissions | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/free-trials` | Staff & `TEACHER` + `free_trials:view` | Query: `status?`, `targetLanguage?`, `teacherId?`, `search?`, `from?`, `to?` (`take: 200`; `TEACHER` scoped to own) | `200`: `{ trials, stats: { total, scheduled, completed, converted, noShow, cancelled, conversionRate } }` | `[2]` (Seed perms) |
| `POST` | `/free-trials` | `SUPER_ADMIN`, `ADMIN`, `SALES`, `CS` + `free_trials:create` | `createSchema` | `201`: `{ success: true, trial }` | `[2]` |
| `PUT` | `/free-trials/:id` | `SUPER_ADMIN`, `ADMIN`, `SALES`, `CS` + `free_trials:manage` | `updateSchema` | `200`: `{ success: true, trial }` | `[2]` |
| `PATCH` | `/free-trials/:id/status` | Staff & `TEACHER` + `free_trials:manage` | `{ status: FreeTrialStatus, teacherFeedback? }` | `200`: `{ success: true, trial }` | `[2]` |
| `POST` | `/free-trials/:id/convert` | `SUPER_ADMIN`, `ADMIN`, `SALES`, `CS` + `free_trials:convert` | Param: `id` | `200`: `{ success: true, trial, user, tempPassword? }` | `[2]` |
| `DELETE` | `/free-trials/:id` | `SUPER_ADMIN`, `ADMIN`, `SALES`, `CS` + `free_trials:manage` | Param: `id` | `200`: `{ success: true }` | `[2]` |

### 2.17 Feedback, Surveys & Review Links (`/api/v1/feedback`, `/api/v1/review-links`)

| Method | Endpoint | Auth / Guard | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/feedback/lessons` | `authenticate` | Query: `teacherId?`, `studentId?`, `minRating?`, `maxRating?`, `search?` | `200`: `{ feedbacks }` | `[1]` |
| `POST` | `/feedback/lesson/:lessonId` | `authenticate` (`STUDENT`) | `{ qualityRating: 1..5, difficulty?: 1..5, paceRating?: 1..5, comments? }` | `201`: `{ feedback, message }` | `[1]` |
| `GET` | `/feedback/lesson/:lessonId` | `authenticate` | Param: `lessonId` | `200`: `{ feedback }` | `[1]` |
| `DELETE` | `/feedback/lesson/:id` | `ADMIN`, `SUPER_ADMIN` | Param: `id` | `200`: `{ message }` | `[1]` |
| `GET` | `/feedback/surveys` | `authenticate` | Query: `teacherId?`, `minRating?`, `search?` | `200`: `{ surveys }` | `[1]` |
| `POST` | `/feedback/survey/:teacherId` | `authenticate` (`STUDENT`) | `{ communication: 1..5, knowledge: 1..5, punctuality: 1..5, overallRating: 1..5, comments? }` (7-day edit lock) | `201`: `{ survey, message }`. `403`: locked after 7d | `[1]` |
| `DELETE` | `/feedback/survey/:id` | `ADMIN`, `SUPER_ADMIN` | Param: `id` | `200`: `{ message }` | `[1]` |
| `GET` | `/feedback/analytics` | `authenticate` | — | `200`: `{ analytics }` | `[1]` |
| `GET` | `/review-links/redeem/:token` | Public (⚠️ add `try/catch`!) | Param: `token` | `200`: `{ valid: true, token, label, targetUrl, usageCount, submissionsCount, recentSubmissions }` | `[2]` |
| `POST` | `/review-links/submit/:token` | Public (⚠️ add `try/catch`!) | `{ reviewerName?, reviewerEmail?, rating?, teachingRating?, platformRating?, title?, comment?, recommend?, allowPublicShare? }` | `200`: `{ success: true, message, submissionId, targetUrl }` | `[2]` |
| `GET/POST/DELETE` | `/review-links(/:id)` | `SUPER_ADMIN`, `ADMIN` | `{ targetUrl?, label? }` | `200`/`201`: `ReviewLink[]` / `ReviewLink` | `[2]` |

### 2.18 Notifications Module (`/api/v1/notifications` — `modules/notifications/*`)

| Method | Endpoint | Auth / Roles | Query / Body | Response Structure | Mobile Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `GET` | `/notifications/stream` | `authenticate` | SSE stream (`text/event-stream`) | `event: connected`, `event: notification` | `[2]` (Use `Bearer` header, never `?token=`) |
| `GET` | `/notifications` | `authenticate` | Query: `category?`, `unread?: 'true'`, `limit?: 1..100` | `200`: `{ notifications, unreadCount }` | `[1]` |
| `GET` | `/notifications/unread-count` | `authenticate` | — | `200`: `{ unreadCount }` | `[1]` |
| `PATCH` | `/notifications/:id/read` | `authenticate` | Param: `id` | `200`: `{ message }` | `[1]` |
| `PATCH` | `/notifications/read-all` | `authenticate` | — | `200`: `{ message }` | `[1]` |
| `DELETE` | `/notifications/clear/read` | `authenticate` | — | `200`: `{ message, count }` | `[1]` |
| `DELETE` | `/notifications/:id` | `authenticate` | Param: `id` | `200`: `{ message }` | `[1]` |
| `POST` | `/notifications/broadcast` | `ADMIN`, `SUPER_ADMIN` | `{ titleEn, titleHe, bodyEn, bodyHe, targetRole?, actionUrl? }` | `200`: `{ message, totalSent }` | `[1]` |
| `GET` | `/notifications/admin/stats` | `ADMIN`, `SUPER_ADMIN` | — | `200`: `{ stats }` | `[1]` |
| `POST` | `/notifications/reminders/trigger-check` | `ADMIN`, `SUPER_ADMIN` + `reminders:trigger_engine` | — | `200`: `{ message, scannedLessonsCount, dispatchedCount, timestamp }` | `[1]` |
| `GET` | `/notifications/admin/all` | `ADMIN`, `SUPER_ADMIN` | Query: `category?`, `search?`, `page?`, `limit?` (Paginated) | `200`: `{ notifications, totalCount, page, limit, totalPages }` | `[1]` |

### 2.19 Enterprise Configuration, Analytics & Governance (`/analytics`, `/settings`, `/levels`, `/languages`, `/session-types`, `/roles`, `/point-rules`, `/system-logs`)

| Module Prefix | Endpoints | Auth / Roles | Response Shape Consistency Note | Mobile Status |
| :--- | :--- | :--- | :--- | :--- |
| `/analytics` | `GET /overview` (`?force=true`) | `ADMIN`, `SUPER_ADMIN` | Wrapped object `{ kpis, durationBreakdown, lowBalanceStudents, recentBalanceTransactions, monthlyTrends, topStudents, topTeachers, alerts, recentActivity }` (`60s` cache) | `[1]` |
| `/settings` | `GET/PUT /landing-page`, `GET/PUT /session-pricing`, `GET/PUT /notification-config`, `GET/PUT /currency`, `GET/PUT/POST /teacher-videos`, `DELETE /teacher-videos/:id` | `GET`: Public (`300s` cache); `PUT/POST/DELETE`: `ADMIN`, `SUPER_ADMIN` | Wrapped objects `{ config }`, `{ pricing }`, `{ currency, symbol }`, `{ videos }` | `[1]` (`GET` + quick toggles); `[6]` (Full Landing CMS) |
| `/levels` | `GET /`, `POST /`, `PUT /:id`, `DELETE /:id` | `GET`: Public; Write: `SUPER_ADMIN`, `ADMIN` | Bare `Level[]` / `Level` (⚠️ add `try/catch` in controller!) | `[2]` |
| `/languages` | `GET /`, `POST /`, `PATCH /:id/toggle`, `PUT /:id`, `DELETE /:id` | `GET`: Public; Write: `SUPER_ADMIN`, `ADMIN` | Bare `Language[]` / `Language`, `204` on `DELETE` (⚠️ add `try/catch`!) | `[2]` |
| `/session-types` | `GET /`, `POST /`, `PUT /:id`, `DELETE /:id` | `GET`: Public; Write: `SUPER_ADMIN`, `ADMIN` | Bare `SessionType[]` / `SessionType` (⚠️ add `try/catch`!) | `[2]` |
| `/roles` | `GET /my-permissions`, `GET /matrix`, `POST /`, `PUT /:id/permissions`, `DELETE /:id` | `/my-permissions`: `authenticate`; Others: `SUPER_ADMIN`, `ADMIN` + `roles:manage` | `{ role, permissions }` / `{ roles, permissions }` (⚠️ add `try/catch`!) | `[2]` (`/my-permissions` `[1]`; Matrix `[6]`) |
| `/point-rules` | `GET /`, `PUT /:id` | `GET`: `authenticate`; `PUT`: `SUPER_ADMIN`, `ADMIN` | Bare `PointRule[]` / `PointRule` (⚠️ add `try/catch`!) | `[2]` |
| `/system-logs` | `GET /cron-maintenance` (`Bearer CRON_SECRET`), `GET /stats`, `GET /` (paginated), `GET /export` (`text/csv`), `GET /:id`, `DELETE /purge`, `POST /maintenance` | `SUPER_ADMIN`, `ADMIN` + `audit:view_logs` | `{ kpis, levelCounts, categoryCounts, recentCritical }`, `{ logs, pagination }` | `[1]` |

---

## 3. Identified API Inconsistencies, Weaknesses & Non-Breaking Mobile Readiness Improvements

### 3.1 Response Envelope Inconsistency (`VERIFIED` — Handle in Flutter DTO Layer, Do NOT Break Web!)
- **Wrapped Envelopes**: `/users` (`{ users }`), `/lessons` (`{ lessons }`), `/packages` (`{ packages }`), `/teachers` (`{ teachers }`), `/games` (`{ games }`), `/recorded-sessions` (`{ sessions }`), `/shorts` (`{ success, shorts }`).
- **Bare Arrays**: `/levels` (`Level[]`), `/languages` (`Language[]`), `/session-types` (`SessionType[]`), `/payments` (`Payment[]`), `/level-exams` (`LevelExam[]`), `/store/items` (`StoreItem[]`), `/store/my-inventory` (`StudentStoreItem[]`), `/point-rules` (`PointRule[]`), `/review-links` (`ReviewLink[]`).
- **Error Key Inconsistency**: Most errors return `{ error: "..." }`, whereas some controllers (`auth.controller.ts:76`, `notifications.router.ts:295`, `users.controller.ts:160`) return `{ message: "..." }`.
- **Rule 3 Compliance**: **Never change existing response shapes** (which would break the live React website). Instead, our Flutter `ApiResponseParser` normalizes error messages via `json['error'] ?? json['message']` and maps each repository method to its exact verified response contract!

### 3.2 Required Additive / Non-Breaking Backend Fixes Before Mobile Launch (8 Targeted Tasks)

| ID | Type | File(s) Affected | Non-Breaking Change | Why Required for Mobile |
| :--- | :--- | :--- | :--- | :--- |
| **BE-01** | **Security P0** | `backend/src/config/env.ts`, `render.yaml` | Remove hardcoded fallback `DATABASE_URL`, `JWT_SECRET`, `JWT_REFRESH_SECRET`; rotate credentials in hosting secret manager. | Eliminates exposed production DB & JWT signing secrets. |
| **BE-02** | **Reliability P0** | 7 `*.controller.ts` files (`level-exams`, `roles`, `review-links`, `levels`, `languages`, `session-types`, `point-rules`) | Wrap async handlers in `asyncHandler(fn)` forwarding rejections to `next(err)`. | Prevents hanging HTTP requests & 504 timeouts on validation/404/410 errors in Express 4. |
| **BE-03** | **Auth P0** | `backend/src/modules/users/users.service.ts` (`switchFamilyProfile`) | Mint & store a `RefreshToken` for `targetUserId` and return `{ token, refreshToken, user }`. | Prevents family child sessions from silently reverting to parent identity after access token expiry (web also benefits automatically!). |
| **BE-04** | **Auth P1** | `backend/src/modules/auth/auth.service.ts` (`refreshToken`) | During 60s concurrent grace window, return `recentActiveToken` (or omit rotating `refreshToken` field when returning grace `accessToken`) instead of revoked `oldToken`. | Prevents spurious mobile logouts after parallel cold-start requests. |
| **BE-05** | **RBAC Security P1** | `users.router.ts` (`GET /:id`, `PUT /:id/notification-preferences`, `GET /:id/family`), `students.router.ts` (`GET /`, `PATCH /:id/level`), `level-exams.service.ts` (`listExams` question answer stripping for `STUDENT`), `backend/prisma/seed-granular-permissions.ts` | Enforce self/staff ownership guards on those 5 routes, strip `correctAnswer` from `GET /level-exams` for `STUDENT`, and seed the 13 missing `homework:*`, `free_trials:*`, `placement_test:*`, `shorts:*` permission codes. | Closes IDOR/privilege-escalation gaps and ensures `TEACHER`/`SALES`/`CS` tabs work out-of-the-box without `403` errors. |
| **BE-06** | **Push Notifications P1 (`[4]`)** | `prisma/schema.prisma`, `modules/notifications/*`, + 6 direct `prisma.notification.create` call sites | Add `UserDeviceToken` model (`id`, `userId`, `token`, `platform: 'ios'\|'android'`, `deviceId`, `updatedAt`); add `POST /api/v1/notifications/devices` & `DELETE /api/v1/notifications/devices/:token`; dispatch FCM HTTP v1 inside `notificationService.createNotification()`; route all 6 direct `prisma.notification.create` calls through `notificationService.createNotification()`. | Enables real-time iOS APNs & Android FCM push notifications when app is backgrounded or terminated, plus Vercel Cron trigger for `/notifications/reminders/trigger-check`. |
| **BE-07** | **Store Compliance P1 (`[4]`)** | `modules/auth/auth.router.ts`, `auth.controller.ts`, `auth.service.ts` | Add `DELETE /api/v1/auth/me` (requires password confirmation; revokes all `RefreshToken`s, clears device push tokens, sets `isActive = false`, records `ACCOUNT_DELETION_REQUESTED` in `AuditLog` & anonymizes PII per retention policy). | Mandatory for Apple App Store Guideline 5.1.1(v) & Google Play Account Deletion compliance. |
| **BE-08** | **Mobile Network Opt P2** | `users.service.ts`, `payments.service.ts`, `lessons.service.ts` | Add optional `?page=&limit=` pagination (defaulting to current behavior when omitted so web is 100% untouched!) and optional `?compactMedia=true` (omitting multi-KB inline Base64 `screenshotUrl` in payment list until detail view, or serving via `GET /api/v1/payments/:id/screenshot`). | Cuts mobile cellular list payloads by 75–90% on 4G/5G networks without altering a single web API call! |
