# 06 — PREMIUM 2027 UI/UX DESIGN SYSTEM SPECIFICATION

> **Visual North Star:** **Premium • Minimal • Futuristic • Elegant • Fluid • Intuitive**  
> **Brand DNA (`VERIFIED` from [frontend/tailwind.config.js](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/tailwind.config.js), [frontend/src/index.css](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/index.css), and [frontend/src/styles/store-frames.css](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/styles/store-frames.css)):** Deep Mediterranean Teal (`#0c4a60`) paired with sunlit Golden Olive (`#8ea53d`), elevated into a **2027 Dual-Platform Adaptive Design Language** — **iOS 26 Liquid Glass** on iPhone/iPad and **Material 3 Expressive** on Android phones/tablets.

---

## 1. Platform-Adaptive Design Philosophy (One Brand, Two Native Souls)

Engrew never forces iOS translucency idioms onto Android or Material ripples onto iOS. Instead, a shared **Brand Token Core** (colors, typography, semantic iconography, gamification cosmetics, spacing rhythm) powers two native surface and interaction renderers:

| Surface / Pattern | **iOS Experience (iOS 26 Liquid Glass Inspiration)** | **Android Experience (Material 3 Expressive)** |
| :--- | :--- | :--- |
| **Primary Navigation** | Floating translucent **Liquid Glass Capsule Island** suspended `16pt` above home indicator (`BackdropFilter` `sigma: 22`, `1px` specular top highlight, sliding luminous active pill). | Edge-to-edge **M3 Expressive `NavigationBar`** (or `NavigationRail` on tablets `>= 600dp`) with stadium active indicator tinted in `primaryContainer` (`#daf0f5` / `#083747`) and bouncy spring icon morphs. |
| **Top App Bars** | Translucent `CupertinoSliverNavigationBar` / `LiquidGlassAppBar` that blurs scrolling content softly beneath a subtle hairline rim. | M3 `SliverAppBar.medium` / pinned surface-container scroll-under tint transition (`scrolledUnderElevation: 2`). |
| **Sheets & Modals** | Layered frosted glass sheet with grabber pill, rounded `28pt` top corners, smooth spring physics, and background scale-down (`CupertinoSheetRoute`). | M3 `ModalBottomSheet` (`surfaceContainerHigh`, `28dp` corner radius, drag handle, predictive back scale gesture). |
| **Contextual Actions** | Long-press `CupertinoContextMenu` with background blur & `UIImpactFeedbackGenerator.medium`. | M3 Expressive tonal `MenuAnchor` / bottom action sheet with `InkSparkle` touch feedback. |
| **Back Navigation** | Interactive edge-swipe Cupertino page transition across full route stack. | Android 14/15+ **Predictive Back Gesture** (`PopScope`) with smooth preview shrink animation. |
| **Dialogs & Alerts** | Frosted glass alert card with crisp hairline dividers (or `CupertinoAlertDialog` for destructive OS confirmations). | M3 `AlertDialog` with expressive icon header and filled/tonal action pills. |
| **Floating Action** | Contextual translucent Teal-tinted glass pill (`Join Zoom`, `Quick Attendance`) with subtle inner glow. | M3 `FloatingActionButton.extended` in Golden Olive / Deep Teal container with elevation token `level3`. |

### Strict Glass Readability Guardrails (When NOT to Use Glass)
Glass effects are reserved strictly for **navigation chrome, floating hero countdown islands, Shorts overlay controls, modal headers, and toast banners**. Never apply translucent blur behind:
1. Dense reading passages (`InteractiveHomeworkSolver`, `PlacementTest`, `LevelExam`).
2. Teacher `StructuredNotes` vocabulary tables or CRM data cards.
3. Payment receipt proof inspection or PDF previews.
4. Anytime OS **Reduce Transparency / High Contrast** (`MediaQuery.highContrastOf(context)`) is active — all glass surfaces automatically fall back to opaque solid elevation surfaces (`100%` opacity).

---

## 2. Color System & Glass Material Tokens

### 2.1 Extracted Brand Palette (`VERIFIED` from `tailwind.config.js`)

#### Primary — Deep Mediterranean Teal (`EngrewColors.teal`)
| Shade | Hex | Usage |
| :---: | :---: | :--- |
| `50` | `#F0F8FA` | Light subtle tinted card backgrounds, active chip tint |
| `100` | `#DAF0F5` | Android M3 light `primaryContainer`, badge fills |
| `200` | `#BAE1EC` | Soft borders, progress track highlights |
| `300` | `#8CCBE0` | Dark-mode secondary accent links & icons |
| `400` | `#4DA7C5` | Dark-mode interactive primary button/link text (`>= 7:1` contrast on `#020617`) |
| `500` | `#1B86A8` | Luminous interactive Teal (charts, active tabs, dark-mode primary buttons) |
| `600` | `#136B89` | Hover/pressed state, gradient midpoint |
| `700` | `#105670` | Secondary dark container |
| **`800`** | **`#0C4A60`** | **Core Brand Logo Teal** — Light-mode primary CTA, header identity |
| `900` | `#083747` | Deep hero gradient anchor, Android dark `primaryContainer` |
| `950` | `#04222D` | Deepest oceanic dark backdrop accent |

#### Secondary / Accent — Sunlit Golden Olive (`EngrewColors.olive`)
| Shade | Hex | Usage |
| :---: | :---: | :--- |
| `50` | `#F7FAEE` | Warm achievement & streak soft background |
| `100` | `#ECF3D9` | Light secondary container, XP pill background |
| `200` | `#DCE8B6` | Soft highlight border |
| `300` | `#C5D889` | Dark-mode warm badge text |
| `400` | `#ABC55F` | Dark-mode accent highlight, progress ring gradient end |
| **`500`** | **`#8EA53D`** | **Core Brand Logo Golden Olive** — Gamification accent, Popular Package badge, Streak flame |
| `600` | `#758C2E` | Light-mode accessible olive text/icon on light surfaces |
| `700` | `#5A6D25` | Pressed olive button |
| `800`–`950` | `#485721` / `#3C491E` / `#1F270D` | Dark-mode olive containers |

### 2.2 Semantic & Surface Tokens (Light & Dark Mode)

| Token | Light Mode | Dark Mode | Contrast / Role |
| :--- | :---: | :---: | :--- |
| `backgroundPrimary` | `#F8FAFC` (`Slate-50`) | `#020617` (`Slate-950`) | App root scaffold canvas |
| `surfaceCard` | `#FFFFFF` | `#0F172A` (`Slate-900`) | Primary opaque content cards |
| `surfaceElevated` | `#FFFFFF` | `#141E30` (`Slate-850`) | Elevated modals, drawers, active list tiles |
| `surfaceSubtle` | `#F1F5F9` (`Slate-100`) | `#263346` (`Slate-750`) | Input backgrounds, skeleton tracks |
| `textPrimary` | `#0F172A` (`Slate-900`) | `#F8FAFC` (`Slate-50`) | `16.4:1` / `18.1:1` WCAG AAA body & headings |
| `textSecondary` | `#475569` (`Slate-600`) | `#94A3B8` (`Slate-400`) | `>= 5.8:1` WCAG AA metadata & subtitles |
| `borderHairline` | `#E2E8F0` (`Slate-200`) | `#1E293B` (`Slate-800`) | `1px` crisp structural card dividers |
| `statusLive` (Success) | `#10B981` (`Emerald-500`) | `#34D399` (`Emerald-400`) | Live lesson pulse, approved payment, passed exam |
| `statusWarning` (Coins) | `#F59E0B` (`Amber-500`) | `#FBBF24` (`Amber-400`) | Coins balance, 15m lesson warning, expiring quota |
| `statusDanger` | `#EF4444` (`Red-500`) | `#F87171` (`Red-400`) | Lockout countdown, rejected payment, 4th mistake |
| `rarityCommon / Rare / Epic / Legendary` | `#64748B` / `#0EA5E9` / `#A855F7` / `#F59E0B` | `#94A3B8` / `#38BDF8` / `#C084FC` / `#FBBF24` | Store item rarity rings & tags |

### 2.3 iOS 26 Liquid Glass Material Recipes (`LiquidGlassTokens`)
Extracted and refined from [frontend/src/index.css](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/index.css#L79-L148):
- **`glassNavigationIsland`**:
  - Blur: `ImageFilter.blur(sigmaX: 22, sigmaY: 22)`
  - Fill (Light): `LinearGradient(topLeft → bottomRight, [Color(0xCCFFFFFF), Color(0xA8F0F8FA)])` (`80% → 66%`)
  - Fill (Dark): `LinearGradient(topLeft → bottomRight, [Color(0xBF0F172A), Color(0xA6083747)])` (`75% → 65%`)
  - Specular Rim Border: `1.0px` gradient stroke (`rgba(255,255,255,0.65)` top edge → `rgba(255,255,255,0.12)` bottom edge in Light; `rgba(255,255,255,0.22)` → `rgba(255,255,255,0.05)` in Dark).
  - Shadow: `BoxShadow(color: Color(0x1F04222D), blurRadius: 28, offset: Offset(0, 10))`.
- **`glassActiveCapsule`** (Active Tab / Selected Track Pill):
  - Blur: `sigma: 14` (no extra nested `BackdropFilter` inside an already blurred island — uses luminous gradient fill + inner top highlight!).
  - Fill: Teal-tinted luminous capsule (`#1A1B86A8` Light / `#334DA7C5` Dark) + `1px` `#664DA7C5` border.
- **`glassSheetSurface`**:
  - Blur: `sigma: 26`, Fill: `88%` `#FFFFFF` (Light) / `86%` `#0F172A` (Dark), ensuring crisp legibility of form controls inside sheets.

---

## 3. Trilingual Typography & RTL/LTR Optical Engineering

Directly honoring the Hebrew optical engineering rules discovered in [frontend/src/index.css](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/index.css#L30-L77):

### 3.1 Locale-Specific Font Stack
| Locale | Direction | Primary Font Family | Fallback / Numbers | Critical Optical Rule |
| :--- | :---: | :--- | :--- | :--- |
| **English (`en`)** | `LTR` | **`Inter`** | `SF Pro` / `Roboto` | Tabular numerals (`FontFeature.tabularFigures()`) on countdowns, timers, coins, and prices. |
| **Hebrew (`he`)** | `RTL` | **`Assistant`** (Body) & **`Rubik`** (Display/Numbers) | **`Heebo`** | **MAX WEIGHT CLAMP `FontWeight.w700` (`650–700`)** + `letterSpacing: 0.15` (`+0.01em`) and `height: 1.45`! Never use `w800`/`w900` on Hebrew glyphs (prevents internal counter collapse on ב/כ, ד/ר, ה/ח, ס/ם and preserves Nikud vowel diacritic spacing!). |
| **Arabic (`ar`)** | `RTL` | **`Cairo`** | **`Tajawal`** | `height: 1.55` minimum line-height so tall Arabic ascenders/tashkeel never clip vertically inside pills or buttons. |

### 3.2 Type Scale (Dynamic Type Responsive, Clamped `0.85x – 1.35x` on Chrome)
| Token | Size / Line Height | EN/AR Weight | HE Clamped Weight | Primary Usage |
| :--- | :---: | :---: | :---: | :--- |
| `displayHero` | `32sp / 1.20` | `w800` | `w700` | Welcome Hero, Placement CEFR Result (`B2`), Exam Score |
| `headlineLarge` | `24sp / 1.28` | `w700` | `w700` | Screen titles, Countdown timer digits (`00:14:32`) |
| `titleLarge` | `20sp / 1.32` | `w700` | `w600` | Section headers, Flashcard primary Hebrew word (`28sp` w/ Nikud) |
| `titleMedium` | `17sp / 1.38` | `w600` | `w600` | Card titles, Teacher names, Modal headers |
| `bodyLarge` | `16sp / 1.50` | `w400` | `w400` | Reading comprehension passages, Structured Notes summaries |
| `bodyMedium` | `14sp / 1.45` | `w400` | `w400` | List subtitles, descriptions, feedback comments |
| `labelLarge` | `14sp / 1.25` | `w600` | `w600` | Primary buttons, Segmented tabs |
| `labelSmall` | `11sp / 1.20` | `w600` | `w600` | Badges, Rarity chips, Timezone tags (`IST`), Bottom Nav labels |

---

## 4. Layout Grid, Spacing, Radii, Elevation & Blur Scale

- **Spacing Grid (4pt Base / 8pt Rhythm):** `xs: 4`, `sm: 8`, `md: 12`, `lg: 16` (standard mobile screen horizontal padding), `xl: 20`, `2xl: 24`, `3xl: 32`, `4xl: 48`.
- **Touch Targets:** Minimum **`48×48dp` (Android) / `44×44pt` (iOS)** on every interactive icon, Nikud vowel key, slot pill, and family switcher chip.
- **Border Radius Scale:**
  - `sm: 10` (Badges, inline highlights, Nikud keys)
  - `md: 14` (Inputs, slot buttons, standard buttons)
  - `lg: 20` (Content cards, lesson tiles, homework cards)
  - `xl: 28` (Hero Countdown Island, Bottom Sheets, Flashcards)
  - `pill: 999` (Floating Liquid Glass Tab Island, Family Switcher Pill, Filter Chips)
- **Responsive Breakpoints:**
  - `Compact (< 600dp)`: Single-column phones, floating glass bottom island (iOS) / bottom `NavigationBar` (Android).
  - `Medium (600–839dp)`: Small tablets / unfolded foldables — 2-column Bento dashboard cards + leading `NavigationRail`.
  - `Expanded (>= 840dp)`: iPad Pro / Android tablets — Persistent translucent glass sidebar / `NavigationDrawer` + master-detail split views (e.g., Reading Passage on start pane, Questions on end pane; Teacher Calendar + Day Inspector).

---

## 5. Core Component Library Specifications

1. **Buttons (`EngrewButton`)**:
   - *Primary*: Deep Teal `#0C4A60` (Light) / Luminous Teal `#1B86A8` (Dark), `52pt` height, `14pt` radius, spring scale `0.97` on press + light haptic tick.
   - *Accent / Gamification*: Golden Olive gradient (`#8EA53D → #758C2E`) for `Redeem Item`, `Play Again`, `Claim Certificate`.
   - *Live Classroom*: Pulsing Emerald (`#10B981`) `Join Zoom Class` button when lesson starts in `<= 15m`.
   - *Tonal / Glass Secondary*: Translucent pill for secondary actions (`Reschedule`, `Add to Calendar`).
   - *Destructive*: Tonal Crimson (`#FEE2E2` / `#EF4444`) with mandatory confirmation sheet/dialog for `Cancel Lesson` and `Delete Account`.
2. **Inputs (`EngrewTextField`)**:
   - `52pt` min height, `14pt` radius, clear semantic leading icon, automatic `TextDirection` detection per field (e.g., typing Hebrew inside an English-locale teacher notes field auto-aligns RTL!), password visibility toggle, and inline validation message with smooth `AnimatedSize`.
3. **Teacher Hebrew + Nikud Virtual Keyboard Bar (`HebrewNikudKeyboardBar`)**:
   - Anchored directly above `MediaQuery.viewInsetsOf(context).bottom` when editing `StructuredNotes` or `CustomGameBuilder`:
   - Mode toggle: **14 Nikud Diacritics Strip** (`ַ ָ ִ ֵ ֶ ֹ ֻ ְ ּ ׁ ׂ ֲ ֳ ֱ` with large visible dotted-circle `◌` carrier preview so teachers see exact vowel placement!) ↔ **27 Hebrew Letters (`א–ת` + Final Sofit letters `ך ם ן ף ץ`)**. Inserts directly at `TextEditingController.selection` cursor offset with haptic key clicks.
4. **Cards (`EngrewCard` & `LiveLessonCountdownIsland`)**:
   - *Standard Card*: `20pt` radius, `1px` `borderHairline`, zero muddy drop-shadows in dark mode.
   - *Hero Countdown Island*: Layered Deep Teal → Midnight gradient (`#0C4A60 → #04222D`) with subtle specular glass rim, tabular countdown digits, teacher `AvatarWithFrame`, dual timezone pill (`18:00 Israel Time`), and 1-tap `Join Zoom` + `Calendar` actions.
5. **Loading, Empty & Error States**:
   - *Loading*: Directional shimmer skeletons matching exact card geometry (never blank full-screen spinners on cached tabs!).
   - *Empty*: Warm custom SVG illustration + actionable primary CTA (e.g., *"No upcoming lessons yet"* → **`Book Your Next Session`**; *"No coins yet"* → **`Play a 3-Min Game to Earn XP`**).
   - *Error*: Friendly inline glass/tonal banner distinguishing **Offline Cached Mode** (*"Showing saved lessons — reconnect to book"*), **429 Lockout** (live MM:SS countdown timer), and **Retryable Server Error** (`Try Again` button).

---

## 6. Store Cosmetics Rendering Engine (`CustomPainter` + `ShaderMask` Parity)

To ensure items bought on web look equally spectacular on mobile (and vice versa), Flutter implements a dedicated 60/120 FPS GPU-friendly cosmetic parser matching [store-frames.css](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/styles/store-frames.css), [AvatarWithFrame.tsx](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/components/AvatarWithFrame.tsx), and [StyledNickname.tsx](file:///Users/moustafamaher/Data/Work/Freelancing/Engrew/frontend/src/components/StyledNickname.tsx):

### 6.1 `AvatarWithFrame` (All 15 CSS Presets + Studio Tokens)
- **Preset Mapping (`frameCssClass`)**:
  - *Static / Pulse Glows*: `frame-silver-ring`, `frame-bronze-shield`, `frame-emerald-glow`, `frame-gold-crown`, `frame-sapphire-frost`, `frame-coral-sunset`, `frame-diamond-sparkle`, `frame-royal-purple`, `frame-phoenix-flame`, `frame-sakura-bloom`, `frame-royal-crown-gold`, `frame-void-galaxy`.
  - *Animated Conic Rotating Rings*: `frame-cyber-neon`, `frame-rainbow-legendary`, `frame-aurora-borealis` — rendered via a single shared `AnimationController` driving `SweepGradient(transform: GradientRotation(angle))` inside `CustomPainter` wrapped in `RepaintBoundary`.
- **Admin Studio Token Parser**: Parses space-delimited tokens `ring:<style>`, `thick:<px>`, `glow:<effect>`, `grad2:<hex>`, `shape:<circle|squircle|hexagon|diamond>`, `ornament:<crown|fire|star|wings>` so any custom item an Admin builds in `StoreManagementTab` renders identically on mobile without an app update!
- **Battery/Accessibility Guard**: Animations pause automatically when scrolled off-screen (`TickerMode`), when app is backgrounded, or when OS `disableAnimations` is true.

### 6.2 `StyledNickname` (All 13 CSS Presets + Studio Tokens)
- **Preset & Studio Token Mapping (`nicknameCssClass`)**:
  - Supports all 13 presets (`nick-ocean-blue` through `nick-rainbow-wave`, `nick-golden-shimmer`, `nick-neon-cyber`, `nick-fire-gradient`, `nick-diamond-vip`) plus studio tokens (`fill:gradient`, `grad2:<hex>`, `pillbg:<hex>`, `shimmer:1`, `textfx:<glow|neon|shadow>`).
  - Rendered via Flutter `ShaderMask` (`LinearGradient` sliding shimmer stop) + optional `Shadow` blur list + leading `nicknameBadgeIcon` emoji/icon.
