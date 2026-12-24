# 04 — DATABASE ARCHITECTURE, ENTITY MODELING & SHARED DATA FLOW

> **Source of Truth (`VERIFIED`):** All database schema facts in this document are verified firsthand against [backend/prisma/schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma) (1,380 lines), [backend/src/config/database.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/config/database.ts), [backend/src/lib/cache.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/lib/cache.ts), and the 26 service implementations under `backend/src/modules/*`.
>
> **Critical Principle:** The existing PostgreSQL database (hosted on Supabase with PgBouncer transaction pooling) is the **single shared source of truth** for both the React Website and the Flutter Android/iOS Mobile Application. The mobile application never connects directly to PostgreSQL — all reads and mutations flow strictly through the Express `/api/v1` service layer.

---

## 1. Database Infrastructure & Connection Topology (`VERIFIED`)

| Attribute | Verified Configuration | Source File |
| :--- | :--- | :--- |
| **Database Engine** | PostgreSQL (Supabase Managed Postgres + PgBouncer Pooler) | [schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma#L6-L9) |
| **ORM** | Prisma Client `^5.22.0` (`binaryTargets: ["native", "rhel-openssl-3.0.x", "rhel-openssl-1.0.x"]`) | [schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma#L1-L4) |
| **Serverless Pooling** | Auto-appends `pgbouncer=true`, `connection_limit=2`, `pool_timeout=20`, `connect_timeout=20` when running on Vercel or `pooler.supabase.com` | [database.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/src/config/database.ts#L5-L34) |
| **Total Models** | **51 Existing Prisma Models** (+ 1 additive `UserDeviceToken` proposed in `BE-06`) | [schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma) |
| **Total Enums** | **20 Prisma Enums** | [schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma#L11-L163) |
| **Primary Keys** | UUID v4 (`String @id @default(uuid())`) on 50 models; composite PK `@@id([roleId, permissionId])` on `RolePermission` | [schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma#L198) |
| **Custom Table `@@map`s** | 6 snake_case mapped tables: `store_items`, `student_store_items`, `coin_transactions`, `practice_shorts`, `short_interactions`, `free_trials`, `student_learning_tracks` (7 mapped tables; remaining 44 use PascalCase model names) | [schema.prisma](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/backend/prisma/schema.prisma#L1217-L1378) |

---

## 2. Complete Prisma Enum Inventory (All 20 Enums — `VERIFIED`)

Flutter domain models (`freezed` enums with `@JsonEnum()`) MUST match these exact string literals to guarantee 100% serialization parity with the database and web frontend:

| # | Enum Name | Exact Values | Primary Usage |
| :-: | :--- | :--- | :--- |
| 1 | `Role` | `SUPER_ADMIN`, `ADMIN`, `SALES`, `CS`, `TEACHER`, `STUDENT` | `User.role` base authorization tier |
| 2 | `LanguagePref` | `en`, `he`, `ar` | `User.languagePref` UI locale & RTL/LTR direction |
| 3 | `HebrewLevel` | `BEGINNER`, `ELEMENTARY`, `INTERMEDIATE`, `UPPER_INTERMEDIATE`, `ADVANCED`, `FLUENT` | Legacy enum kept synced alongside dynamic `Level` (`A1`–`C2`) |
| 4 | `PackageStatus` | `ACTIVE`, `EXPIRED`, `CANCELLED`, `COMPLETED` | `StudentPackage.status` |
| 5 | `SlotType` | `REGULAR`, `ONE_TIME` | `TimeSlot.slotType`, `Lesson.lessonType` |
| 6 | `LessonStatus` | `SCHEDULED`, `COMPLETED`, `CANCELLED`, `NO_SHOW` | `Lesson.status` |
| 7 | `AttendanceStatus` | `ATTENDED`, `ABSENT`, `EXCUSED` | `Lesson.attendanceStatus` |
| 8 | `HomeworkStatus` | `PENDING`, `SUBMITTED`, `REVIEWED` | `Homework.status` |
| 9 | `GameType` | `FLASHCARD`, `QUIZ`, `MATCHING`, `FILL_BLANK`, `PRONUNCIATION`, `WORD_SCRAMBLE`, `SENTENCE_BUILDER`, `LISTENING`, `DRAG_DROP`, `CROSSWORD`, `SPEED_ROUND`, `MEMORY_CARDS` | `Game.gameType` (7 active web/mobile engines; 5 schema-reserved) |
| 10 | `PointsEventType` | `LESSON_COMPLETED`, `GAME_PLAYED`, `HOMEWORK_SUBMITTED`, `STREAK_BONUS`, `MANUAL`, `COIN_EARNED`, `ITEM_REDEEMED` | `PointRule.eventType`, `PointsLedger.eventType` |
| 11 | `StoreItemType` | `AVATAR_FRAME`, `NICKNAME` | `StoreItem.type` |
| 12 | `StoreItemRarity` | `COMMON`, `RARE`, `EPIC`, `LEGENDARY` | `StoreItem.rarity` |
| 13 | `CoinTransactionType` | `EARNED_FROM_POINTS`, `REDEEMED_ITEM`, `ADMIN_GRANT`, `ADMIN_DEDUCT` | `CoinTransaction.type` |
| 14 | `NotificationCategory` | `LESSON`, `REMINDER`, `HOMEWORK`, `RECORDING`, `GAMIFICATION`, `SYSTEM` | `Notification.category` & muted category filters |
| 15 | `NotificationPriority` | `LOW`, `NORMAL`, `HIGH`, `URGENT` | `Notification.priority` |
| 16 | `PaymentStatus` | `PENDING`, `APPROVED`, `REJECTED` | `Payment.status` |
| 17 | `ExamStatus` | `PENDING`, `IN_PROGRESS`, `SUBMITTED`, `GRADED`, `RESET` | `StudentLevelExam.status` |
| 18 | `FreeTrialStatus` | `SCHEDULED`, `COMPLETED`, `CONVERTED`, `NO_SHOW`, `CANCELLED` | `FreeTrial.status` |
| 19 | `LogLevel` | `DEBUG`, `INFO`, `WARN`, `ERROR`, `CRITICAL` | `SystemLog.level` |
| 20 | `LogCategory` | `AUTH`, `API`, `LESSON`, `BALANCE`, `NOTIFICATION`, `JOB`, `SYSTEM`, `SECURITY` | `SystemLog.category` |

---

## 3. Complete Entity & Relationship Inventory (All 51 Models — `VERIFIED`)

### 3.1 Domain A — Identity, Family Graph, Auth & Dynamic RBAC (7 Models)

| # | Model | PK / Unique Constraints | Foreign Keys & Cascade Rules | Critical Fields & Ownership | Soft-Delete / Lifecycle |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | `User` | `id` (UUID), `email` (`@unique`) | `roleDefinitionId → RoleDefinition` (`SetNull`), `nativeLanguageId → Language` (`SetNull`), `learningLanguageId → Language` (`SetNull`), `parentId → User` (`SetNull`), `createdById → User` | `role`, `languagePref`, `avatarUrl` (WebP URL or Base64), `phone`, `isParent`, `familyRole` (`PARENT`/`CHILD`/`SPOUSE`), `mustChangePw`, `failedLogins`, `lockedUntil` | `isActive: Boolean` (soft deactivation via `DELETE /users/:id`) |
| 2 | `RefreshToken` | `id` (UUID), `tokenHash` (`@unique` SHA-256) | `userId → User` (`Cascade`) | `expiresAt` (7d), `revoked`, `ipAddress`, `userAgent` | `revoked: true` on rotation/logout; purged by `cron-maintenance` |
| 3 | `UserNotificationPreference` | `id` (UUID), `userId` (`@unique`) | `userId → User` (`Cascade`) | `reminder24hEnabled`, `reminder1hEnabled`, `reminder24hMinutes` (`1440`), `reminder1hMinutes` (`60`), `inAppEnabled`, `emailEnabled`, `mutedCategories` (`String[]`) | 1:1 owned by `User` |
| 4 | `Permission` | `id` (UUID), `code` (`@unique`) | — | `code` (e.g. `lessons:book`), `group`, `description` | Seeded catalog (74 codes total after `BE-05`) |
| 5 | `RoleDefinition` | `id` (UUID), `name` (`@unique`) | — | `labelEn`, `labelHe`, `isSystem` (protects 6 core roles from deletion) | `isActive: Boolean` |
| 6 | `RolePermission` | `@@id([roleId, permissionId])` | `roleId → RoleDefinition` (`Cascade`), `permissionId → Permission` (`Cascade`) | `granted: Boolean` | Hard delete / upsert on matrix save |
| — | *`UserDeviceToken`* (`PROPOSED BE-06`) | `id` (UUID), `token` (`@unique`) | `userId → User` (`Cascade`) | `platform` (`ios`/`android`), `deviceId`, `appVersion`, `lastSeenAt` | Deleted on `POST /auth/logout` & invalid FCM token response |

### 3.2 Domain B — Curriculum Taxonomy, Languages & Student/Teacher Profiles (6 Models)

| # | Model | PK / Unique Constraints | Foreign Keys & Cascade Rules | Critical Fields & Ownership | Soft-Delete / Lifecycle |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 7 | `Level` | `id` (UUID), `code` (`@unique`), `sortOrder` (`@unique`) | — | `code` (`A1`..`C2`), `labelEn`, `labelHe`, `color`, `sortOrder` (drives exam auto-promotion `sortOrder + 1`) | `isActive: Boolean` |
| 8 | `Language` | `id` (UUID), `code` (`@unique`) | — | `code` (`en`, `he`, `ar`, etc.), `labelEn`, `labelNative`, `flagEmoji` | `isActive: Boolean` |
| 9 | `SessionType` | `id` (UUID), `name` (`@unique`) | — | `name` (`25min`, `40min`, `55min`), `durationMinutes`, `labelEn`, `labelHe`, `sortOrder` | `isActive: Boolean` |
| 10 | `Student` | `id` (UUID), `userId` (`@unique`) | `userId → User` (`Cascade`), `levelId → Level` (`SetNull`), `equippedAvatarFrameId → StoreItem` (`SetNull`), `equippedNicknameId → StoreItem` (`SetNull`) | `level` (legacy `HebrewLevel`), `totalPoints`, `streakDays`, `balance` (`Decimal(10,2)` legacy monetary ledger), `coins` (`Int`), `lastLessonAt`, `notes` | Follows `User.isActive`; guarded by `authorizeStudentAccess` (self, parent `parentId`, or staff) |
| 11 | `StudentLearningTrack` (`@@map("student_learning_tracks")`) | `id` (UUID), `@@unique([studentId, languageCode])` | `studentId → Student` (`Cascade`), `languageId → Language` (`SetNull`), `levelId → Level` (`SetNull`) | `languageCode` (`en`, `he`, `ar`), `levelCode` (`A1`..`C2`). Index 0 syncs `Student.levelId` | Replaced transactionally via `PUT /users/:id/profile` |
| 12 | `Teacher` | `id` (UUID), `userId` (`@unique`) | `userId → User` (`Cascade`) | `bio`, `specialties` (`String[]`), `ratingAvg`, `ratingCount`, `defaultZoomLink` | Follows `User.isActive` |

### 3.3 Domain C — Packages, Multi-Duration Wallets, Coupons & Payments (8 Models)

| # | Model | PK / Unique Constraints | Foreign Keys & Cascade Rules | Critical Fields & Ownership | Soft-Delete / Lifecycle |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 13 | `Package` | `id` (UUID) | — | `name`, `nameHe`, `totalLessons`, `validityDays`, `price`, `originalPrice`, `onSale`, `isPopular`, `currency` (`USD`/`ILS`) | `isActive: Boolean` (`DELETE /packages/:id` sets `isActive: false`) |
| 14 | `PackageSessionItem` | `id` (UUID), `@@unique([packageId, sessionTypeId])` | `packageId → Package` (`Cascade`), `sessionTypeId → SessionType` (`Cascade`) | `quantity: Int` (per-duration quota inside a bundle) | Cascade replaced on package edit |
| 15 | `StudentPackage` | `id` (UUID), `paymentId` (`@unique`) | `studentId → Student` (`Cascade`), `packageId → Package` (`SetNull`), `assignedById → User`, `paymentId → Payment` (`SetNull`) | `lessonsTotal`, `lessonsUsed`, `startDate`, `endDate`, `status` (`PackageStatus`) | Lifecycle status (`ACTIVE` → `COMPLETED` / `EXPIRED` / `CANCELLED`) |
| 16 | `StudentSessionBalance` | `id` (UUID), `@@unique([studentId, sessionTypeId])` | `studentId → Student` (`Cascade`), `sessionTypeId → SessionType` (`Cascade`) | `balance: Int` (**primary booking wallet per duration**), `expiresAt` (`null` for purchased packages) | Atomic increment/decrement inside `prisma.$transaction` |
| 17 | `SessionBalanceLedger` | `id` (UUID) | `studentId → Student` (`Cascade`), `sessionTypeId → SessionType` (`Cascade`) | `delta` (`+N` / `-1`), `balanceAfter`, `reason` (`PACKAGE_ACTIVATION`, `LESSON_BOOKING`, `LESSON_REFUND`, `ADMIN_ADJUST`, `BONUS_LESSON`), `referenceId`, `createdById` | **Immutable append-only financial audit ledger** |
| 18 | `BalanceTransaction` | `id` (UUID) | `studentId → Student` (`Cascade`) | `amount` (`Decimal`), `balanceAfter`, `type`, `description`, `createdById` | **Immutable append-only monetary ledger** (merged with `SessionBalanceLedger` in `/students/:id/transactions`) |
| 19 | `Payment` | `id` (UUID) | `studentId → Student` (`Cascade`), `packageId → Package` (`SetNull`), `createdById → User`, `approvedById → User` (`SetNull`) | `screenshotUrl` (WebP path or Base64), `screenshotOriginalName`, `notes`, `status` (`PENDING`/`APPROVED`/`REJECTED`), `approvedAt`, `rejectedReason` | Immutable workflow state machine (`PENDING → APPROVED | REJECTED`). `SALES` restricted to `createdById == req.user.id` |
| 20 | `Coupon` | `id` (UUID), `code` (`@unique`) | — | `discountType` (`PERCENT`/`FIXED`), `discountValue`, `minSpend`, `maxUses`, `usedCount`, `expiresAt` | `isActive: Boolean` |

### 3.4 Domain D — Scheduling, Live Lessons, Recordings & Homework (5 Models)

| # | Model | PK / Unique Constraints | Foreign Keys & Cascade Rules | Critical Fields & Ownership | Soft-Delete / Lifecycle |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 21 | `TimeSlot` | `id` (UUID) | `teacherId → Teacher` (`Cascade`) | `date` (`@db.Date`, ≤45d ahead), `dayOfWeek` (`0..6`), `startTime` (`HH:mm` Israel Time), `endTime`, `slotType`, `isAvailable`, `isBooked`, `zoomLink` | Unbooked slots hard-deleted by teacher; booked slots protected (`isBooked: true`) |
| 22 | `Lesson` | `id` (UUID) | `studentId → Student` (`Cascade`), `teacherId → Teacher` (`Cascade`), `timeSlotId → TimeSlot` (`SetNull`), `studentPackageId → StudentPackage` (`SetNull`), `sessionTypeId → SessionType` (`SetNull`), `cancelledById → User`, `rescheduledFromId → Lesson` | `scheduledAt` (UTC instant representing Israel Time slot), `durationMinutes`, `status`, `attendanceStatus`, `zoomLink`, `recordingUrl`, `teacherNotes` (JSON `StructuredNotesData` or string), `reminder24hSentAt`, `reminder1hSentAt` | Never hard-deleted — transitions to `CANCELLED` (with `cancelledAt`, `cancelReason`, and quota refund) or `COMPLETED`/`NO_SHOW` |
| 23 | `RecordedSession` | `id` (UUID) | `teacherId → Teacher` (`Cascade`), `studentId → Student` (`Cascade`, nullable!), `lessonId → Lesson` (`SetNull`) | `title`, `titleHe`, `category`, `sessionNumber`, `videoUrl` (Drive/YouTube/MP4), `durationMinutes`, `isPublished`. When `studentId == null`, visible to all students of that track/category | `isPublished: Boolean` + `DELETE /recorded-sessions/:id` |
| 24 | `HomeworkTemplate` | `id` (UUID) | `levelId → Level` (`SetNull`), `createdById → User` | `title`, `titleAr`, `titleHe`, `readingPassageTitle`, `readingPassage` (`@db.Text`), `levelCode`, `levelCodes` (`String[]`), `targetTrack`, `targetTracks` (`String[]`), `questions` (`Json`), `totalPoints`, `passingPercentage` | `isActive: Boolean` |
| 25 | `Homework` | `id` (UUID) | `templateId → HomeworkTemplate` (`SetNull`), `lessonId → Lesson` (`SetNull`), `studentId → Student` (`Cascade`), `teacherId → Teacher` (`Cascade`) | `title`, `attachmentUrl`, `dueDate`, `status` (`PENDING`/`SUBMITTED`/`REVIEWED`), `submittedAnswers` (`Json`), `score`, `maxScore`, `percentage`, `studentNote`, `teacherFeedback` | State transitions `PENDING → SUBMITTED → REVIEWED` |

### 3.5 Domain E — Games, XP, Coins, Cosmetics Store, Exams, Badges & Certificates (12 Models)

| # | Model | PK / Unique Constraints | Foreign Keys & Cascade Rules | Critical Fields & Ownership | Soft-Delete / Lifecycle |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 26 | `Game` | `id` (UUID) | `levelId → Level` (`SetNull`), `lessonId → Lesson` (`SetNull`), `createdById → User` (`SetNull`) | `title`, `titleHe`, `gameType` (`GameType`), `targetLanguage` (`he`/`en`/`ar`), `difficulty`, `configJson` (`Json`), `pointsReward` | `isActive: Boolean` |
| 27 | `StudentGameUnlock` | `id` (UUID), `@@unique([studentId, gameId, lessonId])` | `studentId → Student` (`Cascade`), `gameId → Game` (`Cascade`), `lessonId → Lesson` (`Cascade`) | `unlockedById`, `unlockedAt`, `expiresAt`, `isPlayed` | Per-lesson teacher unlock record |
| 28 | `StudentGameSession` | `id` (UUID) | `studentId → Student` (`Cascade`), `gameId → Game` (`Cascade`) | `score` (`0..100`), `pointsEarned` (anti-farming delta), `completed`, `playedAt` | Append-only play telemetry (queried to prevent XP farming) |
| 29 | `PointRule` | `id` (UUID), `eventType` (`@unique`) | — | `eventType` (`PointsEventType`), `points`, `description`, `updatedById` | `isActive: Boolean` |
| 30 | `PointsLedger` | `id` (UUID) | `studentId → Student` (`Cascade`) | `eventType`, `points`, `referenceId`, `description`, `createdAt` | **Immutable append-only XP ledger** (drives weekly/monthly leaderboard sums) |
| 31 | `StoreItem` (`@@map("store_items")`) | `id` (UUID) | `createdById → User` (`SetNull`) | `type` (`AVATAR_FRAME`/`NICKNAME`), `rarity`, `coinCost`, `nameEn/He/Ar`, `frameCssClass`, `frameAnimated`, `frameBorderColor`, `nicknameCssClass`, `nicknameColor`, `nicknameGlow`, `nicknameBadgeIcon` | `isActive: Boolean` |
| 32 | `StudentStoreItem` (`@@map("student_store_items")`) | `id` (UUID), `@@unique([studentId, storeItemId])` | `studentId → Student` (`Cascade`), `storeItemId → StoreItem` (`Cascade`) | `redeemedAt`, `isEquipped` | Permanent ownership once redeemed with Coins |
| 33 | `CoinTransaction` (`@@map("coin_transactions")`) | `id` (UUID) | `studentId → Student` (`Cascade`), `referenceId → StoreItem` (`SetNull`) | `amount` (`+10` / `-cost`), `coinsAfter`, `type` (`CoinTransactionType`), `description` | **Immutable append-only Coin ledger** |
| 34 | `Badge` | `id` (UUID) | `studentId → Student` (`Cascade`) | `code`, `title`, `titleHe`, `icon`, `seasonKey`, `rankAwarded`, `awardedAt` | Permanent seasonal/milestone trophy |
| 35 | `Certificate` | `id` (UUID), `certificateNumber` (`@unique`) | `studentId → Student` (`Cascade`) | `packageName`, `studentName`, `levelAchieved`, `completionDate`, `verificationCode` | Permanent verifiable credential |
| 36 | `LevelExam` | `id` (UUID) | `levelId → Level` (`Cascade`) | `title`, `titleHe`, `questions` (`Json`), `passingScore` (`70`) | `isActive: Boolean` |
| 37 | `StudentLevelExam` | `id` (UUID), `@@unique([studentId, examId])` | `studentId → Student` (`Cascade`), `examId → LevelExam` (`Cascade`) | `openedById`, `expiresAt`, `answers`, `score`, `passed`, `newLevelId`, `adminResetCount`, `status` (`ExamStatus`) | Single-attempt state machine (`PENDING → SUBMITTED/GRADED`; `RESET` via Admin) |

### 3.6 Domain F — Practice Shorts, Acquisition (Placement & Free Trials), Reviews & System Ops (14 Models)

| # | Model | PK / Unique Constraints | Foreign Keys & Cascade Rules | Critical Fields & Ownership | Soft-Delete / Lifecycle |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 38 | `PracticeShort` (`@@map("practice_shorts")`) | `id` (UUID) | `levelId → Level` (`SetNull`), `createdById → User` (`SetNull`) | `title`, `titleHe`, `titleAr`, `videoUrl`, `googleDriveId`, `thumbnailUrl`, `levelCode`, `levelCodes`, `languageTrack`, `sortOrder`, `viewCount`, `likeCount`, `tags` | `isActive: Boolean` |
| 39 | `ShortInteraction` (`@@map("short_interactions")`) | `id` (UUID), `@@unique([shortId, userId])` | `shortId → PracticeShort` (`Cascade`), `userId → User` (`Cascade`) | `isLiked`, `isSaved`, `watchedAt`, `watchTime` | Upserted per user interaction |
| 40 | `PlacementAssessment` | `id` (UUID), `slug` (`@unique`) | — | `title`, `titleHe`, `titleAr`, `targetLanguage`, `durationMinutes` (`20`), `maxMistakes` (`4`), `isDefault` | `isActive: Boolean` |
| 41 | `PlacementTestQuestion` | `id` (UUID) | `assessmentId → PlacementAssessment` (`Cascade`) | `orderNumber`, `questionText` (+He/Ar), `optionA..D` (+He/Ar), `correctOption`, `level` (`A1`..`C2`), `explanation` | `isActive: Boolean` |
| 42 | `PlacementTestSubmission` | `id` (UUID) | `assessmentId → PlacementAssessment` (`SetNull`) | `firstName`, `lastName`, `email`, `phone`, `nativeLanguage`, `targetLanguage`, `score`, `wrongCount`, `stoppedEarly`, `evaluatedLevel`, `answers`, `status` (`COMPLETED`/`RETAKE_ALLOWED`), `convertedToStudent`, `convertedStudentId` | Permanent CRM lead & conversion audit record |
| 43 | `FreeTrial` (`@@map("free_trials")`) | `id` (UUID) | `studentId → Student` (`SetNull`), `teacherId → Teacher` (`SetNull`), `createdById → User` (`SetNull`) | `studentName`, `studentEmail`, `studentPhone`, `nativeLanguage`, `targetLanguage`, `levelEstimate`, `scheduledAt`, `meetingLink`, `status` (`FreeTrialStatus`), `source`, `convertedUserId` | Workflow status (`SCHEDULED` → `COMPLETED` / `CONVERTED` / `NO_SHOW` / `CANCELLED`) |
| 44 | `LessonFeedback` | `id` (UUID), `lessonId` (`@unique`) | `lessonId → Lesson` (`Cascade`), `studentId → Student` (`Cascade`) | `qualityRating` (`1..5`), `difficulty`, `paceRating`, `comments` | 1:1 per completed `Lesson` |
| 45 | `TeacherSurvey` | `id` (UUID), `@@unique([studentId, teacherId])` | `studentId → Student` (`Cascade`), `teacherId → Teacher` (`Cascade`) | `communication`, `knowledge`, `punctuality`, `overallRating`, `comments`, `submittedAt`, `editLockedAt` (`submittedAt + 7d`) | Editable for 7 days, then locked (`403`) |
| 46 | `ReviewLink` | `id` (UUID), `token` (`@unique`) | `createdById → User` (`Cascade`) | `targetUrl`, `label`, `isUsed`, `usageCount`, `expiresAt` | Tokenized invitation link |
| 47 | `ReviewSubmission` | `id` (UUID) | `reviewLinkId → ReviewLink` (`Cascade`) | `reviewerName`, `rating`, `teachingRating`, `platformRating`, `comment`, `recommend`, `allowPublicShare` | Append-only verified testimonial |
| 48 | `Notification` | `id` (UUID) | `userId → User` (`Cascade`) | `category`, `priority`, `type`, `title/En/He`, `body/En/He`, `actionUrl`, `isRead`, `readAt`, `metaJson` | User inbox (`DELETE` or `cron-maintenance` >30d read cleanup) |
| 49 | `AuditLog` | `id` (UUID) | `userId → User` (`SetNull`) | `action`, `entityType`, `entityId`, `metaJson`, `ipAddress`, `userAgent` | **Immutable security & admin audit log** |
| 50 | `SystemLog` | `id` (UUID) | `userId → User` (`SetNull`) | `level`, `category`, `message`, `statusCode`, `method`, `path`, `durationMs`, `errorClass`, `stack`, `metaJson` | Operational telemetry (purged >30–90d via maintenance) |
| 51 | `SystemSetting` | `id` (UUID), `key` (`@unique`) | — | `key` (`landing_page_config`, `platform_currency`, `session_pricing`, `notification_config`, `teacher_videos`), `valueJson` | Key-value JSON config store |

---

## 4. Core Entity-Relationship Diagram (Mermaid)

```mermaid
erDiagram
    User ||--o{ User : "parentId (FamilyMembers)"
    User ||--o| Student : "studentProfile"
    User ||--o| Teacher : "teacherProfile"
    User }o--o| RoleDefinition : "roleDefinitionId"
    RoleDefinition ||--o{ RolePermission : "permissions"
    Permission ||--o{ RolePermission : "rolePermissions"
    User ||--o{ RefreshToken : "refreshTokens"
    User ||--o| UserNotificationPreference : "notificationPreference"
    User ||--o{ Notification : "notifications"

    Student }o--o| Level : "levelId"
    Student ||--o{ StudentLearningTrack : "learningTracks"
    Language ||--o{ StudentLearningTrack : "tracks"
    Level ||--o{ StudentLearningTrack : "tracks"

    Package ||--o{ PackageSessionItem : "sessionItems"
    SessionType ||--o{ PackageSessionItem : "packageItems"
    Student ||--o{ StudentPackage : "packages"
    Student ||--o{ StudentSessionBalance : "sessionBalances"
    SessionType ||--o{ StudentSessionBalance : "balances"
    Student ||--o{ SessionBalanceLedger : "sessionLedgers"
    Student ||--o{ Payment : "payments"
    Payment ||--o| StudentPackage : "activates"

    Teacher ||--o{ TimeSlot : "timeSlots"
    Student ||--o{ Lesson : "lessons"
    Teacher ||--o{ Lesson : "lessons"
    TimeSlot ||--o{ Lesson : "bookedIn"
    Lesson ||--o| LessonFeedback : "feedback"
    Lesson ||--o{ RecordedSession : "recordings"
    Lesson ||--o{ Homework : "homework"
    HomeworkTemplate ||--o{ Homework : "assignments"

    Student ||--o{ StudentGameSession : "gameSessions"
    Game ||--o{ StudentGameSession : "sessions"
    Student ||--o{ PointsLedger : "pointsLedger"
    Student ||--o{ CoinTransaction : "coinTransactions"
    Student ||--o{ StudentStoreItem : "storeInventory"
    StoreItem ||--o{ StudentStoreItem : "redemptions"
    Student }o--o| StoreItem : "equippedAvatarFrame / Nickname"
    Student ||--o{ StudentLevelExam : "examAttempts"
    LevelExam ||--o{ StudentLevelExam : "attempts"
```

---

## 5. End-to-End Shared Data Flow Diagrams

### 5.1 Lesson Booking & Atomic Multi-Duration Quota Deduction
```mermaid
sequenceDiagram
    autonumber
    actor S as Student (Flutter App)
    participant App as Flutter Riverpod + TimeUtils (Asia/Jerusalem)
    participant API as Express /api/v1/lessons
    participant Svc as LessonsService ($transaction)
    participant DB as PostgreSQL (Supabase)
    participant Cache as Redis / Single-Flight Cache
    participant Push as SSE + FCM/APNs + Local Alarm

    S->>App: Pick Duration (40m) + Israel Time Slot + Teacher
    App->>API: POST /api/v1/lessons { teacherId, scheduledAt (UTC ISO), durationMinutes: 40 }
    API->>Svc: bookOneTimeLesson(studentUserId, dto)
    Svc->>DB: BEGIN TRANSACTION
    Svc->>DB: Check overlapping Teacher & Student lessons [scheduledAt, +40m]
    alt Slot already booked (Race condition between Web & Mobile)
        DB-->>Svc: Overlap detected
        Svc-->>App: HTTP 409 Conflict ("Slot no longer available")
        App-->>S: Haptic warning + auto-refresh open slots
    else Slot free & StudentSessionBalance(40m) >= 1
        Svc->>DB: Decrement StudentSessionBalance.balance (-1)
        Svc->>DB: Insert SessionBalanceLedger (delta: -1, reason: LESSON_BOOKING)
        Svc->>DB: Increment StudentPackage.lessonsUsed (+1)
        Svc->>DB: Mark TimeSlot.isBooked = true
        Svc->>DB: Insert Lesson (status: SCHEDULED, zoomLink)
        Svc->>DB: COMMIT
        Svc->>Cache: invalidateCache(students:dashboard, teachers:slots, teachers:calendar)
        Svc->>Push: Dispatch Notification to Teacher & Student (SSE + FCM)
        Svc-->>App: HTTP 201 { lesson }
        App->>Push: Schedule local 24h & 1h flutter_local_notifications alarms
        App-->>S: Confetti + "Add to Apple/Google Calendar" prompt
    end
```

### 5.2 Sales Camera Payment Proof → Admin Approval → Real-Time Student Wallet Sync
```mermaid
sequenceDiagram
    autonumber
    actor Sales as Sales Rep (Mobile)
    participant SApp as Flutter Sales Shell
    participant API as Express /api/v1/payments
    participant Sharp as imageProcessor (Sharp WebP)
    participant DB as PostgreSQL
    actor Admin as Admin (Mobile or Web)
    actor Student as Student (Mobile & Web)

    Sales->>SApp: Capture Wire Receipt Photo (Camera/Gallery)
    SApp->>SApp: Compress & strip EXIF GPS (flutter_image_compress <= 1200px)
    SApp->>API: POST /api/v1/payments (multipart/form-data: screenshot, studentId, packageId)
    API->>Sharp: Resize <=1200x1200 WebP (Base64 data URI on Vercel / /uploads on VPS)
    API->>DB: Insert Payment (status: PENDING, createdById: salesId)
    API-->>SApp: HTTP 201 { payment }

    Admin->>API: POST /api/v1/payments/:id/approve
    API->>DB: $transaction: Payment(APPROVED) + StudentPackage(ACTIVE) + Upsert StudentSessionBalance per PackageSessionItem + SessionBalanceLedger(PACKAGE_ACTIVATION)
    API->>Student: NotificationService -> SSE (Web) + FCM/APNs Push (Mobile)
    Student->>API: Tap Push -> GET /api/v1/students/:userId/dashboard
    API-->>Student: Updated sessionBalances & Receipt PDF available immediately
```

### 5.3 Anti-Farming Game Completion → XP Delta → Automatic Coin Minting
```mermaid
flowchart LR
    A["Student Completes Game on Flutter\n(score: 92%, completed: true)"] --> B["POST /api/v1/games/:id/play"]
    B --> C{"score >= 50?"}
    C -- No --> D["Record StudentGameSession\n(pointsEarned: 0)"]
    C -- Yes --> E["Query SUM(pointsEarned)\nfrom prior StudentGameSessions\nfor (studentId, gameId)"]
    E --> F["potential = round(reward * score/100)\n+ (score==100 ? 25 : 0)\ndeltaXP = max(0, potential - priorEarned)"]
    F --> G["Prisma $transaction:\n1. StudentGameSession(deltaXP)\n2. PointsLedger(GAME_PLAYED, +deltaXP)\n3. Student.totalPoints += deltaXP"]
    G --> H{"Crossed new 100-XP\nmilestone(s)?"}
    H -- Yes --> I["Mint +10 Coins per 100 XP:\n1. Student.coins += minted\n2. CoinTransaction(EARNED_FROM_POINTS)\n3. Notification(GAMIFICATION)"]
    H -- No --> J["Return { session, pointsEarned, totalPoints, coinsEarned }"]
    I --> J
```

---

## 6. Shared-Data Consistency Audit (Website ↔ Mobile Coexistence)

To guarantee that simultaneous usage of the React Website and Flutter Mobile App never corrupts data or shows divergent state, the following **7 Shared-Data Invariants** are enforced:

1. **Canonical Timezone Invariant (`Asia/Jerusalem`)**:
   - `TimeSlot.startTime` (`"09:00"`) and `TimeSlot.date` represent **Israel Time (`Asia/Jerusalem`, UTC+2 IST / UTC+3 IDT)**, and `Lesson.scheduledAt` is stored in PostgreSQL as a UTC `TIMESTAMP` computed from `Asia/Jerusalem` ([frontend/src/lib/timeUtils.ts](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/lib/timeUtils.ts)).
   - **Mobile Rule**: Flutter MUST initialize the `timezone` package database (`tz.getLocation('Asia/Jerusalem')`) at startup and format/construct all slot dates in `Asia/Jerusalem` (never `DateTime.now().toLocal()`!), optionally showing a secondary subtitle `"Your device time: ..."` if the traveler's OS timezone differs from `Asia/Jerusalem`.
2. **Dual Legacy/Dynamic Field Synchronization**:
   - `Student` carries both `levelId` (FK to `Level` `A1..C2`) and legacy `level` (`HebrewLevel` enum), plus `StudentLearningTrack[]`. Because all mutations go through existing backend services (`users.service.ts`, `level-exams.service.ts`), both fields stay synchronized automatically. Mobile reads `learningTracks` first, falling back to `levelModel?.code ?? level`.
3. **Hybrid Image Payload Compatibility (`data:image/webp;base64,...` vs `/uploads/...`)**:
   - Because Vercel Serverless stores Sharp-processed WebP images as inline `data:image/webp;base64,...` strings inside `User.avatarUrl` and `Payment.screenshotUrl` while Docker/VPS deployments store `/uploads/...`, Flutter's `EngrewAdaptiveImage` widget transparently renders `data:image/*`, relative `/uploads/*` (prefixed with API host), and `https://*` URLs so avatars uploaded on mobile render identically on web and vice versa.
4. **Structured vs Plain-Text `Lesson.teacherNotes` Compatibility**:
   - On web, `StructuredNotesEditorModal.tsx` serializes `{ summary, vocabulary[], highlights[], audioClips[] }` as a JSON string inside `Lesson.teacherNotes`, while older lessons contain plain text. Flutter's `StructuredNotesCodec` parses valid JSON objects matching this schema and gracefully falls back to `{ summary: rawText }` for legacy plain-text notes, writing back the exact same JSON schema so web `StructuredNotesViewer.tsx` renders mobile-authored teacher notes seamlessly.
5. **Redis Cache Coherency Across Devices**:
   - Backend read caches (`students:dashboard:*` 15s, `students:transactions:*` 20s, `teachers:slots:*` 15s, `teachers:calendar:*` 15s, `auth:user:*` 30s) are invalidated by backend services on write. Mobile Riverpod providers invalidate local state immediately on mutation AND pass pull-to-refresh queries cleanly without bypassing server validation.
6. **Concurrent Slot Booking Race Protection**:
   - If a web user and a mobile user tap the exact same open teacher slot simultaneously, `LessonsService` performs overlap detection inside the database transaction and returns `HTTP 409`. Mobile NEVER books lessons optimistically offline — booking is strictly online-transactional, and `409` triggers an instant slot-grid refresh with clear user feedback.
7. **Family Profile Session Isolation (`BE-03`)**:
   - When a parent switches into a child profile on mobile (`POST /students/family/switch/:targetUserId`), mobile stores the child's dedicated `{ accessToken, refreshToken }` (after `BE-03`) AND clears/scopes the active Riverpod user session + Drift query key by `activeUserId`, preventing cross-child homework or game submission mix-ups while keeping the parent's web browser session completely unaffected.
