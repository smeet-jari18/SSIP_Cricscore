# Store Readiness Audit (Android First)

**Date**: 2026-11-13  
**Target Platform**: Android (Play Store)  
**Toolchain**: AGP 8.11.1 | Gradle 8.14 | Kotlin 2.4.20 | Flutter 3.x / Dart 3.10+  
**Plan**: Firebase Spark (Zero Cloud Functions)

---

## Screen Inventory & Current Readiness

| Screen / Flow | File Path | Status | Notes / Evidence |
| :--- | :--- | :--- | :--- |
| **Auth Screen** | `lib/features/auth/presentation/auth_screen.dart` | **PARTIAL** | Google & Email/Password login works. Lacks l10n (hardcoded English), offline banner, error mapping. |
| **Email Verification** | `lib/features/auth/presentation/verify_email_screen.dart` | **PARTIAL** | Functional 60s cooldown. Hardcoded English strings. |
| **Splash Screen** | `lib/features/auth/presentation/splash_screen.dart` | **PARTIAL** | Dart splash exists; native Android splash (`LaunchTheme`) lacks dark mode and adaptive icon. |
| **Home Screen** | `lib/features/home/presentation/home_screen.dart` | **PARTIAL** | Live/Upcoming/Completed tabs work. Hardcoded English, lacks global offline banner. |
| **Matches Hub** | `lib/features/matches/presentation/matches_screen.dart` | **PARTIAL** | Match listing with filter tabs. Hardcoded English. |
| **Create Match Wizard** | `lib/features/matches/presentation/create_match_wizard_screen.dart` | **PARTIAL** | 4-step wizard. Hardcoded English; form inputs need keyboard avoidance check at 1.5x text scale. |
| **Openers Selection** | `lib/features/matches/presentation/openers_screen.dart` | **PARTIAL** | Striker/Non-striker/Bowler picker works. Hardcoded English. |
| **Scoring Dashboard** | `lib/features/scoring/presentation/scoring_dashboard_screen.dart` | **PARTIAL** | Full scoring engine integration. Keypad needs semantics labels and Hindi cricket terms. |
| **Match Scorecard** | `lib/features/scoring/presentation/match_scorecard_screen.dart` | **PARTIAL** | Batsman/bowler tables, fall of wickets. Hardcoded English. |
| **Live Viewer** | `lib/features/matches/presentation/live_viewer_screen.dart` | **PARTIAL** | Lean reads snapshot listener works. Hardcoded English. |
| **Match Result Screen** | `lib/features/scoring/presentation/match_result_screen.dart` | **PARTIAL** | Result banner, summary, player of match. Needs l10n and overflow verification at 1.5x scale. |
| **Leaderboards & Stats** | `lib/features/scoring/presentation/leaderboards_screen.dart` | **PARTIAL** | Top 20 runs/wickets/economy queries work. Hardcoded English. |
| **Player Profile & Career** | `lib/features/teams/presentation/player_profile_screen.dart` | **PARTIAL** | Aggregated career stats. Hardcoded English. |
| **Teams Hub** | `lib/features/teams/presentation/teams_screen.dart` | **PARTIAL** | My Teams & All Teams tabs work. Hardcoded English. |
| **Team Detail & Roster** | `lib/features/teams/presentation/team_detail_screen.dart` | **PARTIAL** | Roster, admin controls, invite code generator. Hardcoded English. |
| **Create Team** | `lib/features/teams/presentation/create_team_screen.dart` | **PARTIAL** | Validation and creation work. Hardcoded English. |
| **Join Team / QR Scanner** | `lib/features/teams/presentation/join_team_screen.dart` | **PARTIAL** | MobileScanner & code entry works. Scanner errors need friendly Hindi/English translations. |
| **Add Player (ID / QR)** | `lib/features/teams/presentation/add_player_screen.dart` | **PARTIAL** | Lookup by Player Code. Hardcoded English. |
| **Tournaments List** | `lib/features/tournaments/presentation/tournament_list_screen.dart` | **PARTIAL** | 4 tabs with format filters. Hardcoded English. |
| **Create Tournament Wizard** | `lib/features/tournaments/presentation/create_tournament_wizard_screen.dart` | **PARTIAL** | Stepper wizard works. Hardcoded English. |
| **Tournament Detail Hub** | `lib/features/tournaments/presentation/tournament_detail_screen.dart` | **PARTIAL** | 6 tabs (Overview, Fixtures, Table, Bracket, Teams, Stats). Needs l10n. |
| **Grounds Listing** | `lib/features/grounds/presentation/grounds_screen.dart` | **PARTIAL** | Static listing currently in place (`PPSU Cricket Ground`). Hardcoded English. |
| **Profile & Settings** | `lib/features/profile/presentation/profile_screen.dart` | **PARTIAL** | Player ID, Theme switcher, Google link work. Missing Language selector, Legal routes, About, Support. |
| **Privacy Policy** | `lib/features/profile/presentation/privacy_policy_screen.dart` | **MISSING** | No screen or route exists. No `/docs/legal/privacy_policy.md`. |
| **Terms of Service** | `lib/features/profile/presentation/terms_screen.dart` | **MISSING** | No screen or route exists. No `/docs/legal/terms_of_service.md`. |
| **Help & Rules** | `lib/features/profile/presentation/help_rules_screen.dart` | **MISSING** | Only placeholder SnackBar at `profile_screen.dart:823`. |
| **About Screen** | `lib/features/profile/presentation/about_screen.dart` | **MISSING** | No version/build dialog or screen. |
| **Delete Account Dialog/Flow** | `lib/features/profile/presentation/delete_account_dialog.dart` | **PARTIAL** | Simple confirmation dialog exists; missing re-authentication, full cascading deletion, retry-safe order. |

---

## Detailed Audit by Part

### PART 1 - LANGUAGES (English + Hindi)
- **ARB Files & gen-l10n**: **MISSING**. `flutter_localizations` is missing from `pubspec.yaml`, `generate: true` is not set under `flutter:`, and no `l10n.yaml` or ARB files (`app_en.arb`, `app_hi.arb`) exist.
- **Language Switcher in Profile**: **MISSING**. Profile currently only supports ThemeMode (`profile_screen.dart:710`). No Riverpod `localeProvider` or persistence in `shared_preferences`.
- **Locale Formatting & Hindi Font Fallback**: **PARTIAL**. `intl` is present (`pubspec.yaml:47`), but numbers and dates default to system/US formatting. Devanagari font fallback is not configured in `AppTypography`.
- **User-generated content rule**: **DONE**. Team and player names come from models directly without translation.
- **Automated String Audit Test**: **MISSING**. No test checking for hardcoded user-visible English strings.

### PART 2 - STORE REQUIREMENTS
- **Legal & Info Screens**: **MISSING**. No Privacy Policy, Terms of Service, Help & Rules, About, Support, or Licenses screen reachable from Profile. No `/docs/legal` directory or `LEGAL_HOSTING.md`.
- **Account Deletion Flow**: **PARTIAL**. `authRepository.deleteAccount()` (`auth_repository.dart:447`) only deletes `users/{uid}` and `user.delete()`. Missing re-authentication, cascading deletion of player code, memberships, join requests, followed matches, notification docs, device data, administered teams handling, organizer tournament handling, and `ACCOUNT_DELETION.md`.
- **Permissions Audit**: **PARTIAL**. `CAMERA` is declared (`AndroidManifest.xml:2-3`). `INTERNET` and `ACCESS_NETWORK_STATE` must be explicitly declared for store transparency. `android:enableOnBackInvokedCallback="true"` is missing.
- **Data Safety Documentation**: **MISSING**. `DATA_SAFETY.md` does not exist.
- **App Identity**: **PARTIAL**. Package is `com.cricscore.app` and version is `1.0.0+1`, but `android:label` in `AndroidManifest.xml` is still `"cricscore_flutter"`.

### PART 3 - ICON, SPLASH, BRANDING
- **Launcher Icon & Adaptive Icon**: **MISSING**. Only default Flutter mipmap icons exist. No `assets/branding/icon.png`, adaptive XML, or monochrome themed icon.
- **Android 12 Splash & Brand Colors**: **PARTIAL**. Dart splash screen exists, but Android native splash in `styles.xml` is white, causing a white flash on startup.
- **Store Listing Copy**: **MISSING**. `STORE_LISTING.md` does not exist.

### PART 4 - QUALITY, PERFORMANCE, ACCESSIBILITY
- **Loading / Error / Timeout**: **PARTIAL**. 10s timeout only exists in `profile_screen.dart` for player code generation. Other screens lack explicit 10s timeout + Retry. Friendly error mapping is incomplete. Global offline banner is missing.
- **Overflow Audits (320/360/411dp at 1.0/1.3/1.5 scale)**: **PARTIAL**. `overflow_screens_test.dart` tests Free Hit, scoring header, match result at 320/360/411dp in English. Missing Hindi text scale tests and other key screens (tournament table, team detail, profile, scorecard).
- **System Bars & Navigation Insets**: **PARTIAL**. SystemUiOverlayStyle is partially set; needs universal configuration.
- **Accessibility & Touch Targets**: **PARTIAL**. Many icons lack `Semantics(label: ...)`. Keypad needs min 48dp target assurance and screen reader announcements.
- **Crashlytics & Analytics**: **MISSING**. Neither `firebase_crashlytics` nor user privacy toggle "Share anonymous usage data" is implemented.
- **Firebase App Check**: **MISSING**. Not initialized.
- **Firestore Security Rules & Indexes**: **PARTIAL**. Robust rules exist in `firebase/firestore.rules`. Needs review for account deletion cascades, field validation, and unused index audit.

### PART 5 - RELEASE BUILD PREPARATION
- **Signing Config (`key.properties` fallback)**: **PARTIAL**. `android/app/build.gradle.kts` hardcodes debug signing for release. Needs `key.properties` loading with debug fallback.
- **R8 Minify & Proguard**: **MISSING**. `isMinifyEnabled = true` and `isShrinkResources = true` are not enabled. No `proguard-rules.pro`.
- **Flavors (dev, staging, prod)**: **MISSING**. No flavor dimensions in `build.gradle.kts`.
- **Release Documentation**: **MISSING**. `RELEASE_STEPS.md` does not exist.
- **Release AAB Build**: **MISSING**. Has not been built and measured yet.

---

## Action Plan
1. **Toolchain Verification**: Test adding `flutter_localizations`, `google_fonts`, `firebase_crashlytics`, and test `flutter build apk --debug`.
2. **Part 1**: Setup gen-l10n, `app_en.arb`, `app_hi.arb`, `localeProvider`, locale number/date formatting, Devanagari typography, hardcoded string linter test.
3. **Part 2**: Build legal markdown files, in-app legal/about/support screens, complete re-auth delete account workflow, permissions, `DATA_SAFETY.md`, `ACCOUNT_DELETION.md`, app identity.
4. **Part 3**: Create clean branding assets, generate launcher icons (adaptive + monochrome), Android 12 splash, dark mode theme resources, `STORE_LISTING.md`.
5. **Part 4**: Add global offline banner, 10s timeouts, friendly error mapping, semantics labels, 48dp targets, comprehensive overflow tests (320/360/411dp, 1.0/1.3/1.5x in EN and HI), setup Crashlytics + App Check.
6. **Part 5**: Configure release signing with `key.properties` fallback, R8 minify with `proguard-rules.pro`, flavors setup, `RELEASE_STEPS.md`, build release AAB.
7. **Verification**: Run `flutter analyze`, `flutter test`, rules emulator tests, `flutter build appbundle --release`, and deploy updated rules.

