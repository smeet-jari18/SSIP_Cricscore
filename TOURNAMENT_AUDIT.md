# TOURNAMENT AUDIT

Date: 2026-11-10
Status: Step 0 Audit Completed

## 1. Inventory & Classification (REAL / PARTIAL / PLACEHOLDER)

1. `firebase/firestore.rules` (Tournaments & Fixtures block): **PLACEHOLDER** — Has minimal rules allowing read if signedIn and write if `admin_uid == auth.uid`, with `fixtures` write set to false; lacks `organizer_uid`, `admin_uids[]`, `teams` subcollection rules, and fixture result update permissions for match scorers.
2. `firebase/firestore.indexes.json`: **PLACEHOLDER** — Contains `player_stats` indexes for `uid` and `team_id`, but lacks `tournament_id` collectionGroup indexes for tournament leaderboards and composite tournament queries.
3. `lib/features/matches/models/cricket_match.dart` (`CricketMatch`): **REAL** — Fully functional model with result, summary, participants, and players snapshot; lacks additive optional `tournamentId`, `fixtureId`, and `tournamentAdminUid` fields.
4. `lib/features/matches/presentation/create_match_wizard_screen.dart`: **REAL** — Complete 4-step wizard (format, teams/quick teams, ground/time, scorer); needs support for prefilled parameters from tournament fixtures.
5. `lib/features/matches/presentation/match_setup_state.dart`: **REAL** — Riverpod state for match creation; needs optional `tournamentId`, `fixtureId`, and `tournamentAdminUid`.
6. `lib/features/scoring/presentation/scoring_controller.dart` (`completeMatch`): **REAL** — Atomically writes match status, result, and player_stats; needs additive update of the linked tournament fixture result snapshot in the same batch.
7. `lib/features/scoring/data/scoring_sync_queue.dart` (`_processPendingCompletion`): **REAL** — Flushes completion batch; needs additive fixture snapshot update if linked to a tournament.
8. `lib/features/scoring/engine/stats_calculator.dart` (`PlayerMatchStats`): **REAL** — Fully tested stats calculation; needs additive `tournament_id` field.
9. `lib/features/home/presentation/home_screen.dart`: **REAL** — Working home dashboard with Live matches, followed matches, alerts, and New Match button; lacks a Tournament quick action card.
10. `lib/features/matches/presentation/matches_screen.dart`: **REAL** — Tabbed match listing (Live, Upcoming, Completed, Leaderboards) with text referencing tournaments; lacks direct navigation to tournaments.
11. `lib/features/shell/presentation/app_shell.dart`: **REAL** — 5-destination bottom navigation bar (Home, Matches, Teams, Grounds, Profile).
12. `lib/core/router/app_router.dart`: **REAL** — GoRouter configuration for all existing features; lacks `/tournaments`, `/tournaments/new`, and `/tournaments/:id` routes.
13. Tournament Models (`lib/features/tournaments/domain/`): **PLACEHOLDER** — Not yet implemented in Flutter.
14. Tournament Fixture & NRR Engine (`lib/features/tournaments/engine/`): **PLACEHOLDER** — Not yet implemented in Flutter (`src/lib/tournament.ts` in reference had several bugs in knockout seeding, all-out NRR overs, and walkovers).
15. Tournament Data & Repositories (`lib/features/tournaments/data/`): **PLACEHOLDER** — Not yet implemented in Flutter.
16. Tournament Presentation & Screens (`lib/features/tournaments/presentation/`): **PLACEHOLDER** — Not yet implemented in Flutter.

---

## 2. Data Model Conflicts & Recommendations

### Conflict 1: Organizer Identifier
- **Existing Placeholder Rule & Reference**: `admin_uid` in `firestore.rules`, `owner_id` in Supabase migration.
- **Specification**: `organizer_uid` with `admin_uids[]` for co-administrators.
- **Recommendation**: Use `organizer_uid` as primary in Firestore documents, but write `owner_id: organizer_uid` and include `organizer_uid` in `admin_uids` to ensure full cross-compatibility.

### Conflict 2: Tournament Formats
- **Supabase Reference**: `'league' | 'knockout' | 'group_knockout'`.
- **Specification**: `'round_robin' | 'knockout' | 'group_stage_knockout'`.
- **Recommendation**: Use `'round_robin'`, `'knockout'`, and `'group_stage_knockout'` as specified, and map legacy `'league'` to `'round_robin'` and `'group_knockout'` to `'group_stage_knockout'` during deserialization.

### Conflict 3: Tournament Status Flow
- **Supabase Reference**: `'upcoming' | 'ongoing' | 'completed'`.
- **Specification**: `'draft' | 'registration' | 'live' | 'completed'`.
- **Recommendation**: Support the complete 4-state lifecycle (`draft -> registration -> live -> completed`) as specified.

All changes to existing models (`CricketMatch`, `MatchSetupState`, `PlayerMatchStats`) are strictly additive.

