# 11 — PRODUCTION RELEASE, APP STORE & GOOGLE PLAY DEPLOYMENT PLAN

> **App Identity Proposal (`REQUIRES CONFIRMATION` on exact Apple Team ID / Google Play Developer Account):**
> - **App Display Name:** `Engrew` (Subtitle: `1-on-1 Live Language Academy`)
> - **Bundle Identifier (iOS) & Application ID (Android):** `com.engrew.academy`
> - **Primary Category:** `Education`
> - **Age Rating:** `4+` (Apple App Store) / `Everyone` (ESRB / PEGI 3 — zero user-to-user unmoderated public chat, zero gambling, zero third-party ads).

---

## 1. Critical Store Policy & Monetization Compliance Audit (`VERIFIED` Strategy)

Before submitting a single build, two high-scrutiny Apple App Store & Google Play policies must be architected cleanly:

### 1.1 Apple Guideline 3.1.3(d) ("Person-to-Person Services") & Google Play Payments Policy
- **Verified Platform Fact:** Engrew's paid session packages (`25m`, `40m`, `55m`) are **real-time, 1-on-1 live human tutoring lessons conducted synchronously over Zoom between an individual instructor and a student** (`Lesson.zoomLink`, `TimeSlot`, `Teacher`).
- **Policy Rule:** Under **Apple App Store Review Guideline 3.1.3(d) (Person-to-Person Services)** and **Google Play Payments Policy (Live 1:1 Tutoring Exemption)**, live real-time person-to-person tutoring between two individuals is **EXEMPT** from mandatory 30% In-App Purchase (IAP)!
- **Strict Guardrails to Guarantee Zero 3.1.1 Rejection:**
  1. **Gamification Coins & Store Cosmetics (`StoreItem`) MUST remain 100% free-earned** (`100 XP → 10 Coins` via learning activities) — never sell Coins, Games, Shorts, or recorded self-paced courses for real money inside the app.
  2. **Package Catalog Copy (`S02`, `S29`)**: Explicitly headline every package card as **"1-on-1 Live Private Tutoring Sessions with a Certified Instructor (via Zoom)"**.
  3. **No External Web Payment Links for Digital Goods**: Do not embed Stripe/PayPal webviews; keep the existing academic advisor / manual bank-wire proof verification workflow for live 1-on-1 tutoring enrollment.
  4. **No Pricing Claims in Metadata (Apple Guideline 2.3.7)**: Never write `"Free"`, `"Free Trial"`, or dollar/shekel prices in the App Title, Subtitle, Keywords, or App Store Screenshots.

### 1.2 Mandatory Account Deletion (Apple Guideline 5.1.1(v) & Google Play User Data Policy)
- Because users can have accounts and Sales/Admin can create accounts inside the app, in-app self-service account deletion (`S52` → `DELETE /api/v1/auth/me` via **`BE-07`**) + a matching web deletion request URL (`https://engrew.com/account-deletion`) are mandatory and included in Phase 3 & Phase 6.

---

## 2. Google Play Store Readiness Specification

| Requirement | Production Configuration |
| :--- | :--- |
| **Application ID & Versioning** | `applicationId = "com.engrew.academy"`; Semantic `version: 1.0.0+1` (`versionName` + monotonically increasing `versionCode` via CI run number). |
| **App Signing & Format** | **Play App Signing** enabled; upload key stored encrypted in GitHub Actions Secrets (`UPLOAD_KEYSTORE_BASE64`); release artifact built via `flutter build appbundle --flavor prod --release --obfuscate --split-debug-info=build/symbols/android` (`.aab`). |
| **Android Manifest Permissions** | Minimal footprint:<br>• `INTERNET`<br>• `POST_NOTIFICATIONS` (Android 13+ runtime prompt)<br>• `CAMERA` (optional hardware feature `android:required="false"` so camera-less tablets/Chromebooks remain eligible!)<br>• `USE_BIOMETRIC`<br>• `VIBRATE`<br>**Explicitly Excluded:** `READ_EXTERNAL_STORAGE`, `READ_MEDIA_IMAGES` (uses Android System Photo Picker), `ACCESS_FINE_LOCATION`, `RECORD_AUDIO`, `USE_EXACT_ALARM`. |
| **Android App Links** | Host `https://engrew.com/.well-known/assetlinks.json` and `https://placementtest.engrew.com/.well-known/assetlinks.json` with Play App Signing SHA-256 fingerprint (`android:autoVerify="true"`). |
| **Google Play Data Safety Declaration** | • *Personal Info* (Name, Email, Phone — Account management & tutoring coordination, Encrypted in transit, User can request deletion)<br>• *Photos* (Optional Avatar & Payment Receipt upload — App functionality)<br>• *App Activity & Crash Logs* (Lesson progress & Crashlytics diagnostics)<br>• **No data sold or shared with third-party advertisers.** |
| **Store Assets** | `512×512` 32-bit PNG adaptive icon (`#0C4A60` Deep Teal + `#8EA53D` Olive mark), `1024×500` Feature Graphic, localized `en-US`, `iw-IL` (Hebrew), and `ar` listings + 8 phone & 4 tablet (7" & 10") screenshots per locale. |
| **Release Tracks** | `Internal Testing` (instant QA builds) → `Closed Testing` (pilot teachers, sales & 20 beta families) → `Production` (`20% → 50% → 100%` staged rollout). |

---

## 3. Apple App Store Readiness Specification

| Requirement | Production Configuration |
| :--- | :--- |
| **Bundle ID & Capabilities** | `com.engrew.academy` registered in Apple Developer Portal with **Push Notifications** (APNs `.p8` key uploaded to Firebase), **Associated Domains** (`applinks:engrew.com`, `applinks:placementtest.engrew.com`), and optional **Live Activities** (`NSSupportsLiveActivities = YES`). |
| **Signing & Provisioning** | Fastlane `match` (or App Store Connect API Key `.p8`) managing Development & App Store Distribution certificates and provisioning profiles cleanly in CI. |
| **Apple Privacy Manifest (`ios/Runner/PrivacyInfo.xcprivacy`)** | Mandatory iOS 17+ declaration auditing all Flutter & plugin Required Reason APIs:<br>• `NSPrivacyAccessedAPICategoryUserDefaults` → Reason `CA92.1` (`shared_preferences`)<br>• `NSPrivacyAccessedAPICategoryFileTimestamp` → Reason `C617.1` (`path_provider` / image cache)<br>• `NSPrivacyAccessedAPICategoryDiskSpace` → Reason `E174.1` (if referenced by SQLite/cache)<br>• `NSPrivacyTracking = false`, `NSPrivacyTrackingDomains = []` (Zero ATT prompt needed!). |
| **`Info.plist` Permission Purpose Strings** | Specific, user-benefit explanations (Apple rejects generic strings!):<br>• `NSCameraUsageDescription`: *"Engrew uses your camera so you can take a profile photo or scan a bank-transfer receipt for your 1-on-1 tutoring package."*<br>• `NSPhotoLibraryUsageDescription`: *"Engrew accesses the photo you select to update your profile avatar or attach a payment confirmation receipt."*<br>• `NSFaceIDUsageDescription`: *"Engrew uses Face ID to quickly and securely unlock your learning dashboard."*<br>• `NSCalendarsWriteOnlyAccessUsageDescription`: *"Engrew adds your booked 1-on-1 live tutoring sessions and Zoom classroom links to your calendar."* |
| **App Privacy Nutrition Labels** | Mirrors Google Play Data Safety: *Contact Info*, *User Content (Avatar/Receipts)*, *Identifiers (User ID / Device Push Token)*, *Diagnostics (Crash Data)* — all **Linked to User / Not Used for Tracking**. |
| **Screenshots & Preview Specs** | Localized (`en-US`, `he`, `ar-SA`) sets for **6.9" iPhone (`1320×2868`)**, **6.5" iPhone (`1284×2778`)**, and **13" iPad Pro (`2064×2752`)** — captured on real device/simulator frames showing genuine Flutter UI (no misleading marketing renders). |
| **App Review Notes & Demo Credentials Template** | Include in App Store Connect *App Review Information*:
  1. Clear note explaining **Guideline 3.1.3(d)** (*"Engrew is a live 1-on-1 human language tutoring academy where every session is taught live in real time by a human teacher via Zoom. Virtual Coins used for profile frames are 100% earned free through studying and cannot be purchased."*).
  2. Ready-to-test **Demo Student Account** (with active session balance, unlocked game, pending homework, and coins) + **Demo Teacher Account** + note that the **Adaptive Placement Test** and **Soundboard** are testable immediately without login. |
| **TestFlight → Production** | Internal TestFlight (dev/staff) → External TestFlight beta → App Store Submission with **Phased Release for Automatic Updates** enabled. |

---

## 4. Production Hosting Prerequisites & CI/CD Pipeline

1. **Universal Links / App Links Hosting on Frontend (`vercel.json` / `nginx.conf`):**
   - Add static files `/.well-known/apple-app-site-association` (served with `Content-Type: application/json`, no `.json` extension) and `/.well-known/assetlinks.json` to `engrew.com` and `placementtest.engrew.com` before web SPA catch-all rewrites!
2. **Crash & Performance Monitoring:**
   - **Firebase Crashlytics** (free, native dSYM & Android R8 mapping symbol upload on every release build) paired with existing backend `SystemLog` API error telemetry.
3. **Automated CI/CD Workflow (`.github/workflows/mobile-release.yml`):**
   - **PR Check**: `dart format --set-exit-if-changed .` → `dart run build_runner build --delete-conflicting-outputs` → `flutter analyze` → `flutter test`.
   - **Tag Release (`mobile-v*.*.*`)**: Builds obfuscated Android `.aab` + iOS `.ipa`, uploads debug symbols to Crashlytics, and publishes to Google Play Internal Track + Apple TestFlight via Fastlane.
