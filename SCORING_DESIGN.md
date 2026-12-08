# Cricket Scoring Engine & Sync Architecture Design

## 1. Overview
The CricScore scoring system is built on an **Event-Sourced, Offline-First Pure Dart Engine**.
The immutable, ordered list of `BallEvent` objects acts as the **single source of truth**. All derived state (innings score, overs, wickets, striker/non-striker positions, bowler stats, fall of wickets, extras, free hits, target, and match result) is deterministically reconstructed by folding `BallEvent` instances from the start of the innings.

---

## 2. State Model (`ScoringState`)

```dart
class ScoringState {
  final String matchId;
  final int inningsNo;
  final String battingTeamId;
  final String bowlingTeamId;
  final int totalRuns;
  final int wickets;
  final int legalBallsBowled; // e.g. 15 balls = 2 overs + 3 legal balls -> displayed as "2.3"
  final int totalBallsCount;  // includes wides and no-balls
  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;
  final String? previousBowlerId; // used to disable back-to-back overs
  final bool isFreeHit;
  final ExtrasSummary extras;
  final Map<String, BatterStats> battingStats;
  final Map<String, BowlerStats> bowlingStats;
  final List<FallOfWicket> fallOfWickets;
  final List<BallEvent> currentOverBalls;
  final List<BallEvent> allBalls;
  final int? target; // null in 1st innings; (firstInningsScore + 1) in 2nd innings
  final int maxOvers;
  final int maxWickets; // squadCount - 1
  final MatchPhase phase; // live, inningsBreak, completed
  final String? matchResult; // e.g. "Team A won by 14 runs"
  final bool needsNewBowler;
  final bool needsNewBatter;
  final String? dismissedBatterEnd; // 'striker' or 'nonStriker'
}
```

---

## 3. BallEvent Schema

Every ball is represented as an atomic immutable event:

| Field | Type | Description |
|---|---|---|
| `seq` | `int` | Running unique sequence number (1, 2, 3...) within the match |
| `inningsNo` | `int` | 1 or 2 |
| `overNo` | `int` | 0-indexed over number |
| `ballNo` | `int` | Legal ball index within current over (1..6) or 0 for illegal before 1st ball |
| `strikerId` | `String` | ID of batter on strike |
| `nonStrikerId` | `String` | ID of non-striker |
| `bowlerId` | `String` | ID of active bowler |
| `runsBat` | `int` | Runs scored off the bat (0, 1, 2, 3, 4, 6) |
| `extraType` | `ExtraType?` | `wide`, `noBall`, `bye`, `legBye`, `penalty`, `none` |
| `extraRuns` | `int` | Extra runs awarded (e.g. 1 for plain wide, 2 for wide+1, etc.) |
| `wicket` | `WicketEvent?` | Dismissal details if a wicket fell on this ball |
| `isFreeHit` | `bool` | True if this ball was delivered during a Free Hit |
| `commentary` | `String?` | Optional scorer notes / auto-generated commentary |
| `timestamp` | `DateTime` | Local timestamp of delivery |

### WicketEvent
```dart
class WicketEvent {
  final WicketType type; // bowled, caught, lbw, runOut, stumped, hitWicket, retiredHurt
  final String playerOutId;
  final String? fielderId;
  final bool batsmenCrossed; // for caught dismissals
  final int runOutCompletedRuns; // runs completed before run-out occurred
}
```

---

## 4. Firestore Schema

### Path: `matches/{matchId}/balls/{seq}`
```json
{
  "seq": 1,
  "innings_no": 1,
  "over_no": 0,
  "ball_no": 1,
  "striker_id": "player_u1",
  "non_striker_id": "player_u2",
  "bowler_id": "player_u3",
  "runs_bat": 1,
  "extra_type": null,
  "extra_runs": 0,
  "is_wicket": false,
  "wicket": null,
  "is_free_hit": false,
  "commentary": "Single taken to deep cover",
  "created_at": "2026-10-20T17:30:00Z"
}
```

### Path: `matches/{matchId}` (Summary update in same WriteBatch)
```json
{
  "status": "live",
  "current_innings": 1,
  "current_summary": {
    "score": 1,
    "wickets": 0,
    "overs": 0.1,
    "striker_id": "player_u2",
    "non_striker_id": "player_u1",
    "bowler_id": "player_u3"
  }
}
```

---

## 5. Offline Sync Queue & Local Persistence Architecture

1. **Local DB Choice**: **Sembast** (`sembast` + `path_provider`).
   - *Why not Isar?*: Isar 3.x is unmaintained and causes fatal build / code-generator breakages on Flutter 3.10+ / Dart 3. Sembast is pure Dart, 100% cross-platform, ACID compliant, requires zero native toolchains, and works seamlessly across Android, iOS, Windows, and unit test environments.
2. **Local Collections**:
   - `match_balls_${matchId}`: Stored chronologically by sequence number `seq`.
   - `sync_queue`: Queue of pending actions `[ { matchId, seq, op: 'add'|'undo', payload } ]`.
3. **Execution Pipeline**:
   - **Step 1**: Ball is applied to `ScoringEngine` in memory.
   - **Step 2**: Stored immediately into Sembast `match_balls_${matchId}` and queued in `sync_queue`.
   - **Step 3**: Background `SyncManager` picks up queue items sequentially.
   - **Step 4**: Sends Firestore `WriteBatch`:
     - Creates/Updates `matches/{matchId}/balls/{seq}` (or deletes on undo).
     - Updates `matches/{matchId}.current_summary`.
   - **Step 5**: On successful commit, removes the item from `sync_queue`.
   - **Airplane mode / Offline**: All writes succeed locally. The UI displays `Sync Pending (N)`. When network restores, the queue flushes in strict sequence order without duplicates.

---

## 6. Deviations from `Backend_Schema.md` & Web Prototype

1. **Player References by ID, Never Names**:
   - The web reference stored player name strings in local storage (`striker: "Batsman 1"`).
   - CricScore strictly references players by their persistent unique IDs (`uid` or `guest_xxx`). Names are looked up from the match squads for display only.
2. **Deterministic Event Sourcing vs Ad-Hoc Mutation**:
   - Web mutated counters directly on every button click.
   - CricScore uses pure functional fold `apply(state, ball) -> state`. Undo is simply removing the latest ball and folding from the beginning.
3. **Atomic Firestore Sync**:
   - Instead of separate unconnected writes, balls and match `current_summary` are written in an atomic `WriteBatch`, ensuring subscribers never observe partially updated match state.
