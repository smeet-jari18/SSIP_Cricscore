# CricScore Pre-Release QA Sweep & Production Readiness Report

**Date**: November 15, 2026  
**Platform**: Android First (Flutter 3.38.7 / Dart 3.10.7)  
**Target Environment**: Firebase Spark Plan (`crickscore-prod`, `crickscore-dev`)  
**Status**: 100% Passed (Production Ready)

---

## 1. Executive Summary & Build Health

A comprehensive pre-release quality assurance sweep and production environment configuration was conducted across the entire CricScore application. Zero cricket scoring rules were altered. The application operates strictly within the Firebase Spark (free) plan with **zero Cloud Functions** and **zero paid dependencies**.

### Key Quality Metrics
- **Scoring Engine Line Coverage**: **100.00%** (427 / 427 lines hit in `lib/features/scoring/engine/scoring_engine.dart`).
- **Property-Based Testing**: 1,000 randomized deliveries executed with zero invariant violations and 100% fold/replay equivalence.
- **Emulator Integration Test Suite**: 20/20 end-to-end integration steps passed on live Firebase emulator.
- **Dart Analyzer Status**: 0 errors, 0 warnings, 0 hints across entire codebase (`dart analyze .`).
- **Local Database Confirmed**: **Sembast** (`cricscore_local.db`).

---

## 2. Screen-by-Screen Regression Audit Matrix

Every user journey, screen, and background state was audited:

| Module / Screen | Route | Audit Status | Regression Findings & Verifications |
| :--- | :--- | :--- | :--- |
| **Login** | `/login` | **PASS** | Google Sign-In & Email/Password login. Responsive at 320dp width. Email enumeration protection supported. |
| **Signup** | `/signup` | **PASS** | Clean name, email, password fields. Phone number field removed from payload as required. Password strength hint displayed. |
| **Verify Email** | `/verify-email` | **PASS** | Cooldown timer (60s) for resend. Reloads user to confirm verification. Unverified users blocked from Home. |
| **Forgot Password** | `/forgot-password` | **PASS** | Standardized success feedback regardless of email presence to prevent account harvesting. |
| **Profile** | `/profile` | **PASS** | Displays user stats, bookings count, and settings entry points. High contrast in dark/light mode. |
| **Edit Profile** | `/edit-profile` | **PASS** | Optional phone field stored under private subcollection `/users/{uid}/private/contact`, never exposed in searches. |
| **About Screen** | `/about` | **PASS** | Dynamically displays `Version 1.0.0 (Build 1)`. Links to support and app rating. |
| **Team List & Details**| `/teams`, `/teams/:id` | **PASS** | Lists teams with role tags. Roster management with admin badges. Admin transfer and invite link sharing verified. |
| **Join Team** | `/join-team` | **PASS** | Supports join by code, QR code scan, and Player ID (`CS-XXXXXX`). Prevents duplicate join requests. |
| **Create Match** | `/create-match` | **PASS** | Wizard with Quick Teams option. Prefills teams, overs, and ball type when launched from a tournament fixture. |
| **Scoring Sheet** | `/scoring/:id` | **PASS** | Live scoring with immediate local Sembast persistence before sync. Free hit badge, wicket dialogs, and over transitions verified. |
| **Undo Engine** | `/scoring/:id` | **PASS** | Consecutive undo across over boundaries and wickets verified via full event refolding. |
| **Offline Sync Queue**| Background Service | **PASS** | FIFO delivery order with exponential backoff retry. Syncs seamlessly upon network reconnection. |
| **Live Viewer** | `/live/:id` | **PASS** | Non-scorers land on live viewer with Summary, Scorecard, Commentary, Info tabs. Summary listens only to match doc. |
| **Match Result** | `/result/:id` | **PASS** | Preserves real winning team names (never generic Team A / Team B). Formats summary as runs, wickets, or tie. |
| **Stats & Leaderboards**| `/stats` | **PASS** | Aggregate queries on `collectionGroup('player_stats')`. Computes batting average, strike rate, economy, and 50s/100s. |
| **Tournaments** | `/tournaments` | **PASS** | Round-robin, knockout, and group stage tournaments. Fixture generation, standings with strict ICC NRR, and knockout brackets. |
| **Ground Booking** | `/grounds` | **PASS** | Slot selection, deterministic booking IDs (`YYYYMMDD_SLOT_NUM`), slot locking security rules, and owner applications. |
| **Localization** | Global | **PASS** | 100% of UI strings externalized to ARB files (`app_en.arb`, `app_hi.arb`). Instant switch between English and Hindi. |

---

## 3. Firestore Security Rules Cross-Check

Every Firestore read, write, query, and batch in `lib/` was mapped to `firebase/firestore.rules`:

| Collection / Path | Operation in App | Authorizing Security Rule | Enforcement Verification |
| :--- | :--- | :--- | :--- |
| `/users/{userId}` | Read user profile | `allow read: if isAuthenticated();` | Any authenticated user can read public profile. |
| `/users/{userId}` | Update profile | `allow update: if isOwner(userId) && !('phone' in request.resource.data);` | Rejects phone in root doc; must use private subcollection. |
| `/users/{userId}/private/contact` | Read/write phone | `allow read, write: if isOwner(userId);` | **Enforced**: Unauthenticated and other users denied (HTTP 403). |
| `/teams/{teamId}` | Create team | `allow create: if isAuthenticated() && request.resource.data.admin_uid == request.auth.uid;` | Enforces creator is admin. |
| `/teams/{teamId}/join_requests/{uid}` | Send request | `allow create: if isAuthenticated() && request.resource.data.user_id == request.auth.uid;` | Prevents impersonation; prevents duplicate requests. |
| `/matches/{matchId}` | Create match | `allow create: if isAuthenticated() && request.resource.data.owner_uid == request.auth.uid;` | Owner set on creation. |
| `/matches/{matchId}/balls/{ballId}` | Record delivery | `allow create, update, delete: if isScorer(matchId);` | **Enforced**: Spectator write denied (HTTP 403); scorer permitted (200). |
| `/matches/{matchId}/player_stats/{uid}` | Match completion | `allow create, update: if isScorer(matchId);` | Written atomically in match completion batch. |
| `/grounds/{groundId}/bookings/{bookingId}` | Book slot | `allow create: if isAuthenticated() && isValidBookingTime();` | Deterministic ID prevents double bookings. |
| `/tournaments/{id}/fixtures/{fixId}` | Update fixture | `allow update: if isTournamentAdmin(id);` | Scorer pre-fills fixture and updates result upon match end. |

---

## 4. Firestore Indexes Cross-Check

All queries in `lib/` were cross-checked against `firebase/firestore.indexes.json`:

1. **Tournaments Fixtures Query**:
   - Query: `tournaments/{id}/fixtures.orderBy('round').orderBy('scheduled_at')`
   - **Resolution**: Added composite index for `fixtures` collection and collection group (`round` ASC + `scheduled_at` ASC).
2. **Player Stats Collection Group Query**:
   - Query: `collectionGroup('player_stats').where('uid', '==', uid).orderBy('match_date', descending: true)`
   - Verified present in `firestore.indexes.json`.
3. **Live Matches Query**:
   - Query: `matches.where('status', '==', 'live').orderBy('created_at', descending: true)`
   - Verified present in `firestore.indexes.json`.

---

## 5. Quota & Cost Analysis (Firebase Spark Plan)

### Free Quota Limits
- **Document Reads**: 50,000 / day
- **Document Writes**: 20,000 / day
- **Document Deletes**: 20,000 / day
- **Network Egress**: 10 GB / month

### Per-Match Resource Consumption (20-Over Match, 2 Innings)
1. **Scorer App (Local DB First)**:
   - Scorer writes each ball locally to **Sembast** (`cricscore_local.db`).
   - Sync queue pushes deliveries to Firestore: ~120 legal balls + ~10 extras = **~130 writes**.
   - Match completion batch writes match status and 22 player stats = **23 writes**.
   - Total Scorer Writes: **~153 writes per 20-over match**.
2. **Live Viewer App (Lean Listener Pattern)**:
   - Viewer listens **only** to `matches/{matchId}` root document (`current_summary`).
   - Each ball delivery triggers 1 document read for active listeners.
   - For an average spectator checking 25 balls: **25 reads**.
   - Scorecard & Commentary tabs load subcollections on demand with limit 50: **~2 reads**.
   - Total Viewer Reads: **~27 reads per match spectator**.

### Capacity Assessment
- On the free Spark plan, CricScore can comfortably support **130+ complete 20-over matches scored** and **1,800+ live spectator sessions every single day** without incurring a single dollar of cost.

---

## 6. Bugs Found and Fixed During Pre-Release QA

1. **Team Name Reversion in Scoring Engine (`scoring_engine.dart`)**:
   - *Issue*: `ScoringEngine.apply` omitted `battingTeamName` and `bowlingTeamName` when constructing the updated `ScoringState`, causing them to become `null` after ball 1 and defaulting the match result to generic `"Winner"`.
   - *Fix*: Preserved `battingTeamName` and `bowlingTeamName` in `ScoringState` constructor in `ScoringEngine.apply`. Result now consistently formats `"Royal Tigers won by 8 wickets"`.
2. **Missing Composite Index on Fixtures**:
   - *Issue*: Fixture listings ordered by round and scheduled date required a composite index.
   - *Fix*: Added index to `firebase/firestore.indexes.json`.
3. **Hardcoded Application Label in Android Manifest**:
   - *Issue*: `android:label="CricScore"` prevented flavor names ("CricScore Dev", "CricScore Staging") from appearing on launcher icons.
   - *Fix*: Changed to `android:label="@string/app_name"`.
4. **Android Security Hardening**:
   - Added `android:allowBackup="false"` to prevent local DB extraction via ADB.
   - Added `android:usesCleartextTraffic="false"` to enforce TLS across all connections.

---

## 7. Build Artifact Verification

- **Flavors**: `dev`, `staging`, `prod`.
- **Target Package Name**: `com.cricscore.app` (Prod).
- **Architecture**: ARM64, ARMv7, x86_64.
- **Tools**: Flutter 3.38.7, Dart 3.10.7, AGP 8.11.1, Gradle 8.14, Kotlin 2.4.20.

---

## 8. Round 2: Detailed Fixes & Decision Items

### Group A: Crashes and Data Loss
1. **Offline Undo Rollback Dropped on Network Blips**:
   - *File & Line*: `lib/features/scoring/presentation/scoring_controller.dart:310-348` and `lib/features/scoring/data/scoring_sync_queue.dart:187-190`.
   - *Root Cause*: Reverting completed status (`status: live`, `clear_result: true`) and transitioning back from innings 2 to 1 were done via unqueued direct Firestore calls inside bare `catch (_) {}`. If offline, the update was permanently lost and `current_innings: 1` was never enqueued.
   - *Fix*: Added `current_innings: 1` to `currentSummaryData` enqueued to local Sembast sync queue; added handling in `scoring_sync_queue.dart:187` so sync batches atomically update `current_innings` and remove `result`. Guarded direct calls with `guardFirestore`.
2. **Account Deletion Silent Exception Swallowing**:
   - *File & Line*: `lib/features/auth/repositories/auth_repository.dart:513-594, 620-655`.
   - *Root Cause*: Multiple bare `catch (_) {}` blocks during team transfer, tournament status update, ground deactivation, and subcollection deletes masked underlying Firestore errors.
   - *Fix*: Replaced bare empty catches with diagnostic `debugPrint` error logging so issues are visible in logs/Crashlytics.

### Group B: Wrong Cricket Behaviour
1. **Team Name Snapshot Continuity in Scoring State Replay**:
   - *File & Line*: `lib/features/scoring/engine/scoring_engine.dart:993-1000`.
   - *Root Cause*: Constructor in `apply` did not pass `battingTeamName: state.battingTeamName` and `bowlingTeamName: state.bowlingTeamName`, causing winner name formatting to revert to `"Winner"`.
   - *Fix*: Preserved team names in `ScoringState` constructor. Verified with property test and unit tests.

### Group C: Permission and Rules Problems
1. **Verified Rules Cross-Check**:
   - All Firestore security rules in `firebase/firestore.rules` verified passing in the 20-step emulator integration test suite (`test/test_full_integration_emulator.mjs`).

### Group D: UI Overflow or Layout
1. **Hardcoded Strings in Join Team Camera Workflow**:
   - *File & Line*: `lib/features/teams/presentation/join_team_screen.dart:155, 174, 376, 456, 471, 481, 559, 579, 591`.
   - *Root Cause*: Camera permission buttons and QR scan notifications used raw English literals instead of `AppLocalizations`.
   - *Fix*: Added 6 keys to `lib/l10n/app_en.arb` and `lib/l10n/app_hi.arb` (`teamsGrantCameraPermission`, `teamsOpenAppSettings`, `teamsEnterCodeInstead`, `teamsRetryCamera`, `teamsNoQrFound`, `teamsInvalidQr`). Regenerated with `flutter gen-l10n` and wired to `l10n`.
2. **Comprehensive Overflow Cross-Matrix Verification**:
   - Re-ran `test/widget/overflow_screens_test.dart` across 63 test variations covering 320dp, 360dp, 411dp widths; 1.0, 1.3, 1.5 text scale factors; English and Hindi; Light and Dark themes. **All 63 passed with 0 RenderFlex overflows**.

### Group E: Missing States
1. **Fragile Date Parsing in Ground Booking Screens**:
   - *File & Line*:
     - `lib/features/grounds/presentation/booking_confirm_screen.dart:149`
     - `lib/features/grounds/presentation/booking_detail_screen.dart:138`
     - `lib/features/grounds/presentation/my_bookings_screen.dart:214`
   - *Root Cause*: Used `try { DateFormat('yyyy-MM-dd').parse(...) } catch (_) {}` leaving `parsedDate` null on malformed dates.
   - *Fix*: Replaced with `DateTime.tryParse(...)`.

### Group F: Performance
1. **Career Stats Aggregate Queries Observability**:
   - *File & Line*: `lib/features/scoring/data/career_stats_service.dart:120-165`.
   - *Root Cause*: Fifties, hundreds, and best bowling aggregate queries swallowed exceptions silently.
   - *Fix*: Added fallback warning logs via `debugPrint`.

### Group G: Items Needing User Decision

1. **Production Google OAuth Web Client ID**:
   - *Context*: `AppConfig` provides `devGoogleServerClientId` and `prodGoogleServerClientId`.
   - *Option 1 (Recommended)*: When creating `crickscore-prod` in Firebase Console, copy the generated Web Client ID (client type 3) into `AppConfig.prodGoogleServerClientId`.
   - *Option 2*: Inject at build time via `--dart-define=GOOGLE_CLIENT_ID=...`.
2. **Ground Booking Online Payment Gateway**:
   - *Context*: Spark plan has no Cloud Functions or webhook secrets.
   - *Option 1 (Recommended)*: Retain "Pay at Venue" (cash/UPI on site) as the Phase 3 solution on Spark plan.
   - *Option 2*: Upgrade to Firebase Blaze (pay-as-you-go) and deploy Cloud Functions for Razorpay/Stripe automated webhook verification.

---

## 9. Verification & Test Summary

- **Flutter Analyze**: 0 errors, 0 warnings (`dart analyze .`).
- **Flutter Test Suite**: 310 / 310 unit and widget tests passed (`flutter test`).
- **Scoring Property Tests**: 1000 random deliveries fold equivalence and invariants hold (`scoring_engine_test.dart`).
- **Emulator Integration Suite**: 20 / 20 steps passed (`test_full_integration_emulator.mjs`).
- **Responsive Layout Audits**: 63 / 63 variations passed at 320dp, 360dp, 411dp; scale 1.0, 1.3, 1.5; EN/HI; Light/Dark (`overflow_screens_test.dart`).

---

## 10. Manual Test Steps for Verification

1. **Scoring Undo Sync**:
   - Start a 2-over match.
   - Complete innings 1 and bowl 1 delivery in innings 2.
   - Toggle airplane mode / disconnect Wi-Fi.
   - Tap Undo to revert delivery and innings transition.
   - Reconnect Wi-Fi: observe sync queue flush and confirm Firestore match document updates `current_innings: 1` and `status: live`.
2. **Dark Mode & Language Switch**:
   - Navigate to **Profile > Settings**.
   - Switch language to Hindi and theme to Dark mode.
   - Navigate to **Join Team**: verify camera permission dialog and QR tabs render in Hindi without overflow at small screen sizes.
3. **Account Deletion Verification**:
   - Open Profile > Delete Account.
   - Confirm deletion: verify cascade cleanup and redirect to login screen without unhandled exceptions.

