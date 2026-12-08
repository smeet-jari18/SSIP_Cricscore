# CricScore Pre-Launch QA & Production Checklist

A comprehensive verification checklist to ensure CricScore is 100% production-ready, secure, and compliant with Google Play Store guidelines under the Firebase Spark (free) plan.

---

## 1. Environment & Architecture
- [x] **Flavors Configured**: `dev` (`.dev`), `staging` (`.staging`), and `prod` (`com.cricscore.app`) configured in `build.gradle.kts`.
- [x] **Separate App Names**: "CricScore Dev", "CricScore Staging", "CricScore" configured via `resValue`.
- [x] **Flavor-Specific Google Services**: `google-services.json` separated under `android/app/src/{flavor}/`.
- [x] **Flavor-Aware Runtime**: `AppConfig` and `DefaultFirebaseOptions` dynamically detect `appFlavor`.
- [x] **Firebase Configuration**: `.firebaserc` configured with `dev` and `prod` targets.
- [x] **Safe Deployment Pipeline**: PowerShell script `deploy_rules.ps1` with production confirmation guard.

---

## 2. Security Hygiene & Android Manifest
- [x] **Backup Disabled**: `android:allowBackup="false"` in `AndroidManifest.xml` (prevents extraction of local DB, auth tokens, or draft matches via `adb backup`).
- [x] **Cleartext Traffic Blocked**: `android:usesCleartextTraffic="false"` (forces strict HTTPS/TLS).
- [x] **Exported Components Restricted**: Only `MainActivity` is exported for launcher and deep links (`cricscore://`).
- [x] **Private Contact Isolation**: Phone numbers and sensitive profile data isolated under `/users/{uid}/private/contact` (only readable/writable by owner).
- [x] **Scorer Authorization**: Security rules strictly enforce that only designated `scorer_uid` or match owner can create/update balls and summaries.

---

## 3. Database & Spark Plan Compliance
- [x] **Offline Database Confirmed**: Local database confirmed as **Sembast** (`cricscore_local.db`). Scorer records locally first.
- [x] **Lean Firestore Reads**: Live viewer listens only to `matches/{id}` summary doc; commentary & scorecard tabs load on demand (paginated 50 per page).
- [x] **20-Over Match Quota**: Complete 20-over match requires only ~120 writes for scorer and ~25 reads for live viewers (safely within 50K reads / 20K writes daily free tier).
- [x] **Zero Cloud Functions**: All business logic (NRR, standings, player career stats, results) computed deterministically on client side in pure Dart.

---

## 4. Quality & Testing
- [x] **Cricket Scoring Engine Coverage**: Achieved **100.00% line coverage** on `lib/features/scoring/engine/scoring_engine.dart` (427 / 427 lines).
- [x] **Property Testing**: 1000 randomized deliveries verified incremental engine state equivalence to full replay (`fold`).
- [x] **Invariants Verified**:
  - Overs display never displays `.6` (strictly `0..5` balls per over).
  - Total runs strictly equals sum of all ball event runs and extras.
  - Strike rotation correctly toggles on 6th legal delivery of over.
- [x] **Emulator Integration Suite**: 20/20 steps passed against live Firebase emulator:
  - 2 simulated users with JWT tokens.
  - Team creation, join request, and admin acceptance.
  - Match scoring with Wide, No Ball, Free Hit, Bye, Leg Bye, Wicket, and Undo.
  - Atomic match completion writing `matches/{id}/player_stats/{uid}` documents.
  - Preserving real winning team names in summary result text.
  - Denying unauthenticated reads to private subcollections.

---

## 5. UI, Responsiveness & Localization
- [x] **Screen Responsiveness**: Verified layout at 320dp, 360dp, and 411dp widths with zero RenderFlex overflow.
- [x] **Theme Consistency**: High-contrast light and dark themes using semantic palette (`AppColors`).
- [x] **Complete Localization**: 100% of UI strings externalized to `app_en.arb` and `app_hi.arb` (English & Hindi).
- [x] **Version Visibility**: Dynamic version display (`1.0.0+1`) shown on Profile About screen; automated bump script `scripts/bump_version.ps1`.

---

## 6. Pre-Launch Operations
- [ ] Create `crickscore-prod` project in Firebase Console.
- [ ] Deploy rules & indexes to production: `.\scripts\deploy_rules.ps1 -Env prod`.
- [ ] Seed super-admin UID in `admins/{uid}` collection.
- [ ] Configure Google Play Console App Signing key fingerprints in Firebase Console.
- [ ] Set Google Cloud Billing budget alert thresholds (50%, 80%, 100%).

