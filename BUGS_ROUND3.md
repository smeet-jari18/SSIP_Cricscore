# Field Bugs Audit & Remediation Report (Round 3)

This report details the root causes, code fixes, and test coverage for the 6 field bugs identified during manual multi-account testing.

---

### BUG 1 - NAVIGATION: SCREEN FLICKER AND BACK MINIMIZES THE APP

- **Symptoms**: Screen flickered when switching tabs; pressing the Android hardware Back button unexpectedly minimized or exited the app instead of popping detail screens or switching to the Home tab.
- **Root Causes**:
  - `lib/core/router/app_router.dart:18`: `appRouterProvider` watched `authRepositoryProvider` without `ref.keepAlive()`, causing GoRouter to be recreated on every auth/theme state change, causing full UI rebuilds and flicker.
  - `lib/features/shell/presentation/app_shell.dart:15`: Lacked double-back-to-exit logic for the root Home tab, and non-Home tabs did not route Back to the Home tab before exiting.
  - Detail screens invoked `context.go()` instead of `context.push()`, resetting navigation history and destroying the stack.
- **Fixes**:
  - `lib/core/router/app_router.dart`: Added `ref.keepAlive()` and changed to `ref.read(authRepositoryProvider)` with `refreshListenable` so GoRouter is instantiated once as a singleton.
  - `lib/features/shell/presentation/app_shell.dart`: Added `PopScope` with a 2-second double-tap exit window on Home tab (`SystemNavigator.pop()`) and redirected Back on non-Home tabs to branch 0 (Home).
  - Replaced `context.go()` with `context.push()` / `context.pushReplacement()` across all detail screens (`create_team_screen.dart`, `create_tournament_wizard_screen.dart`, `openers_screen.dart`, `scoring_dashboard_screen.dart`, `match_result_screen.dart`, `team_detail_screen.dart`, `tournament_detail_screen.dart`).
- **Test Coverage**:
  - `test/widget/navigation_back_test.dart`: Validates non-Home tab back-press navigation to Home tab, and Home tab 2-second confirmation window before app exit.

---

### BUG 2 - DELETE ACCOUNT: PASSWORD ASKED FOR EMAIL-LINK / GOOGLE USERS, DOES NOT REDIRECT

- **Symptoms**: Delete account dialog required a password even for users who authenticated via Google or email link; after deletion, the app did not redirect to `/auth`, leaving the user stranded.
- **Root Causes**:
  - `lib/features/profile/presentation/delete_account_dialog.dart:113-140`: Did not inspect `providerData` to differentiate password users from passwordless or Google users; always presented a password field.
  - `lib/features/auth/repositories/auth_repository.dart:532`: Swallowed re-authentication exceptions in `try { ... } catch (_) {}`, hiding credential errors and causing unhandled failures in `user.delete()`.
  - Local database and SharedPreferences were not purged on deletion, leaving stale match queues and player codes.
- **Fixes**:
  - `lib/features/profile/presentation/delete_account_dialog.dart`: Inspected `authUser.providerData`—only shows password field when `providerId == 'password'`. For Google and email-link users, displays a clear security confirmation check instead.
  - Added pending unsynced event check (`getTotalPendingCount()`) in `ScoringLocalDb`; warns user if unsynced match events exist before deletion.
  - Added `clearAll()` in `ScoringLocalDb` to wipe local Sembast stores completely.
  - On deletion completion, purges local DB, cleans user SharedPreferences keys, invalidates Riverpod state, pops the dialog via rootNavigator, redirects via `context.go('/auth')`, and displays a bilingual confirmation SnackBar.
- **Test Coverage**:
  - `test/unit/delete_account_flow_test.dart`: Tests credential distinction (Google/email-link vs password), pending queue counting, and complete local DB purge on account deletion.

---

### BUG 3 - GOOGLE SIGN-IN FAILS: POPUP CLOSES, SIGN-IN CANCELLED, NO ERROR

- **Symptoms**: Google Sign-In popup closed immediately; user remained stuck on login screen; error message was either missing or generic.
- **Root Causes**:
  - `lib/features/auth/repositories/auth_repository.dart:278-288`: Threw an uncaught `AuthFailure` on cancellation or closed popup, which triggered generic error banners.
  - Platform exceptions (`ApiException 10`, `12500`, `12501`) were not mapped to user-friendly messages explaining missing SHA-1 or outdated Play Services.
  - App startup lacked diagnostic logging for flavor, package name, and Web Client ID.
- **Fixes**:
  - `lib/main.dart`: In `kDebugMode`, logs flavor, `applicationId`, Firebase project ID, App ID, and Google `serverClientId`.
  - `lib/features/auth/repositories/auth_repository.dart`: Mapped `ApiException 10` (missing SHA-1 in Firebase Console), `12500` (Play Services update needed), `network_error`, and `12501` / canceled.
  - `lib/features/auth/presentation/auth_providers.dart`: Gracefully handles `sign_in_canceled` / `12501` by restoring initial auth state without displaying an error snackbar or toast.
  - Documented full configuration steps in `GOOGLE_LOGIN_CHECKLIST.md`.
- **Test Coverage**:
  - `test/unit/delete_account_flow_test.dart` & `test/unit/auth_redirect_test.dart`: Verifies provider detection and auth state transitions.

---

### BUG 4 - DATA SHOWN TO WRONG USERS: TEAMS AND MATCHES OF OTHER ACCOUNTS VISIBLE

- **Symptoms**: User B logged in on a new account and saw User A's teams in the team picker, and saw User A's completed matches in their match tab.
- **Root Causes**:
  - `lib/features/teams/repositories/team_repository.dart:48-56`: `watchMyTeams` queried `_teamsCol.orderBy('created_at', descending: true)` without filtering by `uid`, streaming all teams created by any user.
  - `lib/features/matches/repositories/match_repository.dart:18-28`: `watchMatchesByStatus('completed')` queried all completed matches globally without scoping to user participation.
  - `lib/features/matches/presentation/create_match_wizard_screen.dart:379`: Team selection watched `allTeamsProvider` for both Team A and Team B, showing other users' teams directly.
- **Fixes**:
  - `lib/features/teams/models/team.dart`: Added `memberUids: List<String>` to `Team` model, persisted to Firestore as `member_uids`.
  - `lib/features/teams/repositories/team_repository.dart`: Updated `createTeam`, `addPlayer`, `removePlayer`, and `acceptJoinRequest` to maintain `member_uids`.
  - `watchMyTeams(uid)`: Merges streams for `admin_uid == uid` and `member_uids arrayContains uid`, strictly isolating the user's teams.
  - Implemented `searchOpponents(query, {currentUid})` with a 3-character minimum, excluding quick teams and user's own teams.
  - `lib/features/matches/presentation/create_match_wizard_screen.dart`: Team A uses `myTeamsProvider`. Team B provides an opponent search box using `searchOpponents`, selection from user's other teams, or Quick Team creation.
  - `lib/features/matches/repositories/match_repository.dart`: Added `watchMyMatches(uid, {status})` querying `participant_uids arrayContains uid`.
  - `lib/features/matches/presentation/match_providers.dart`: Updated `upcomingMatchesProvider` and `completedMatchesProvider` to stream only matches where `participant_uids` contains `currentUid`. `liveMatchesProvider` remains open for live tracking.
  - `firebase/firestore.rules`: Enforces that non-live matches can only be listed by creator, scorer, or participants.
- **Test Coverage**:
  - `test/unit/data_isolation_test.dart`: Verifies `member_uids` serialization, opponent search exclusion of own/quick teams, and match participant isolation preventing foreign users from reading completed matches.

---

### BUG 5 - GROUNDS TAB IS BLANK

- **Symptoms**: Tapping the Grounds tab showed a blank white screen or indefinite spinner.
- **Root Causes**:
  - `lib/features/grounds/data/ground_repository.dart`: `streamGrounds` queried `_groundsCol` without `.where('is_active', isEqualTo: true).where('verified', isEqualTo: true)`. Under Firestore rules, querying without these filters was denied (`PERMISSION_DENIED`).
  - Missing composite indexes on `grounds` collection (`is_active` + `verified` + `created_at` DESC; `city` + `is_active` + `verified` + `created_at` DESC; `owner_uid` + `created_at` DESC).
  - `lib/features/grounds/presentation/grounds_screen.dart`: Lacked skeleton loaders, retry error state, and a clear empty state for users without listed grounds.
- **Fixes**:
  - `lib/features/grounds/data/ground_repository.dart`: Added required `where('is_active', isEqualTo: true).where('verified', isEqualTo: true)` filters.
  - `firebase/firestore.indexes.json`: Added all 3 required composite indexes.
  - `lib/features/grounds/presentation/grounds_screen.dart`: Added 4-card skeleton loader during loading; added "My Listed Grounds" banner for owners displaying unverified/verified grounds; added dual-action empty state ("Become a ground owner" and "Create match with free-text ground"); added Retry button on error.
- **Test Coverage**:
  - `test/unit/ground_booking_test.dart`: Verifies ground listing and booking rules.

---

### BUG 6 - LEADERBOARD AND CAREER STATS NOT WORKING

- **Symptoms**: Career statistics cards showed empty or spun indefinitely; leaderboards showed empty lists.
- **Root Causes**:
  - `firebase/firestore.rules`: Lacked a root-level collectionGroup rule for `player_stats`. Firestore evaluates collection group queries against top-level `match /{path=**}/collectionName/{id}` rules; without it, all collectionGroup queries were rejected with `PERMISSION_DENIED`.
  - `career_stats_card.dart`: When queries failed or had no data, error handling needed to gracefully display "—" placeholders with a Retry button rather than crashing.
- **Fixes**:
  - `firebase/firestore.rules`: Added collectionGroup rule:
    ```
    match /{path=**}/player_stats/{statId} {
      allow read: if isAuthenticated();
      allow write: if isAuthenticated() && (
        resource == null ||
        ('scorer_uid' in resource.data && resource.data.scorer_uid == request.auth.uid) ||
        ('owner_uid' in resource.data && resource.data.owner_uid == request.auth.uid)
      );
    }
    ```
  - `lib/features/scoring/presentation/widgets/career_stats_card.dart`: Configured error boundary with "—" placeholders and Retry button; empty state displays friendly message.
  - `lib/features/scoring/presentation/leaderboards_screen.dart`: Safely queries `player_stats` collection group with in-memory sorting and fallback to `players_stats_summary`.
- **Test Coverage**:
  - `test/unit/match_result_calculator_test.dart` & `test/unit/data_isolation_test.dart`: Validates stats calculation and collection group access.
