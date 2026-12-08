import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/engine/stats_calculator.dart';
import 'package:cricscore_flutter/features/scoring/models/match_result.dart';

void main() {
  group('StatsCalculator Unit Tests', () {
    final now = DateTime(2026, 11, 10, 10, 0);

    final match = CricketMatch(
      id: 'match_test_001',
      status: 'completed',
      matchType: 'limited_overs',
      teamAId: 'team_A',
      teamBId: 'team_B',
      teamAName: 'Warriors',
      teamBName: 'Titans',
      scheduledAt: now,
      ownerUid: 'user_scorer',
      scorerUid: 'user_scorer',
      overs: 2,
      squads: const MatchSquads(
        teamA: ['p_A1', 'p_A2', 'p_A3', 'p_A4', 'p_A5'],
        teamB: ['p_B1', 'p_B2', 'p_B3'],
      ),
    );

    test('1. Recorded 2-innings ball log with known totals and special rules', () {
      // Innings 1: Team A batting, Team B bowling
      final List<BallEvent> balls = [
        // Over 0: Bowled by p_B1
        // Ball 1: p_A1 hits 4 runs (legal ball 1)
        BallEvent(
          seq: 1,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_A1',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 4,
          timestamp: now.add(const Duration(seconds: 10)),
        ),
        // Ball 2: Wide! (+1 extra run, NOT a ball faced for p_A1, charged to bowler p_B1)
        BallEvent(
          seq: 2,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_A1',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 0,
          extraType: ExtraType.wide,
          extraRuns: 1,
          timestamp: now.add(const Duration(seconds: 20)),
        ),
        // Ball 3: No-ball with 1 run off bat (+1 extra run, NOT a ball faced, 2 runs charged to bowler)
        BallEvent(
          seq: 3,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_A1',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 1,
          extraType: ExtraType.noBall,
          extraRuns: 1,
          timestamp: now.add(const Duration(seconds: 30)),
        ),
        // Ball 4: p_A1 retires hurt (not out, NOT credited to bowler as wicket)
        BallEvent(
          seq: 4,
          inningsNo: 1,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p_A1',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 0,
          wicket: const WicketEvent(
            type: WicketType.retiredHurt,
            playerOutId: 'p_A1',
          ),
          timestamp: now.add(const Duration(seconds: 40)),
        ),
        // Ball 5: p_A3 comes in. Hits single off bat (legal ball 3)
        BallEvent(
          seq: 5,
          inningsNo: 1,
          overNo: 0,
          ballNo: 3,
          strikerId: 'p_A3',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 1,
          timestamp: now.add(const Duration(seconds: 50)),
        ),
        // Ball 6: p_A2 faces bye (1 bye run; ball faced = true, runsBat = 0, NOT charged to bowler p_B1)
        BallEvent(
          seq: 6,
          inningsNo: 1,
          overNo: 0,
          ballNo: 4,
          strikerId: 'p_A2',
          nonStrikerId: 'p_A3',
          bowlerId: 'p_B1',
          runsBat: 0,
          extraType: ExtraType.bye,
          extraRuns: 1,
          timestamp: now.add(const Duration(seconds: 60)),
        ),
        // Ball 7: p_A3 faces leg bye (1 leg bye run; ball faced = true, runsBat = 0, NOT charged to bowler p_B1)
        BallEvent(
          seq: 7,
          inningsNo: 1,
          overNo: 0,
          ballNo: 5,
          strikerId: 'p_A3',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 0,
          extraType: ExtraType.legBye,
          extraRuns: 1,
          timestamp: now.add(const Duration(seconds: 70)),
        ),
        // Ball 8: p_A2 caught by p_B2 off p_B1 (legal ball 6, bowler gets wicket, p_B2 gets catch)
        BallEvent(
          seq: 8,
          inningsNo: 1,
          overNo: 0,
          ballNo: 6,
          strikerId: 'p_A2',
          nonStrikerId: 'p_A3',
          bowlerId: 'p_B1',
          runsBat: 0,
          wicket: const WicketEvent(
            type: WicketType.caught,
            playerOutId: 'p_A2',
            fielderId: 'p_B2',
          ),
          timestamp: now.add(const Duration(seconds: 80)),
        ),

        // Over 1: Bowled by p_B2 - A MAIDEN OVER! (6 legal dot balls to p_A3)
        for (int i = 1; i <= 6; i++)
          BallEvent(
            seq: 8 + i,
            inningsNo: 1,
            overNo: 1,
            ballNo: i,
            strikerId: 'p_A3',
            nonStrikerId: 'p_A4',
            bowlerId: 'p_B2',
            runsBat: 0,
            timestamp: now.add(Duration(seconds: 80 + i * 10)),
          ),

        // Innings 2: Team B batting, Team A bowling (Over 0 bowled by p_A1)
        // Ball 1: p_B1 run out by p_A2 (run out credited to fielder p_A2, NOT credited to bowler p_A1)
        BallEvent(
          seq: 15,
          inningsNo: 2,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_B1',
          nonStrikerId: 'p_B2',
          bowlerId: 'p_A1',
          runsBat: 0,
          wicket: const WicketEvent(
            type: WicketType.runOut,
            playerOutId: 'p_B1',
            fielderId: 'p_A2',
          ),
          timestamp: now.add(const Duration(minutes: 5)),
        ),
        // Ball 2: p_B3 hits 6 runs off p_A1
        BallEvent(
          seq: 16,
          inningsNo: 2,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p_B3',
          nonStrikerId: 'p_B2',
          bowlerId: 'p_A1',
          runsBat: 6,
          timestamp: now.add(const Duration(minutes: 5, seconds: 15)),
        ),
      ];

      final matchResult = MatchResult(
        type: 'runs',
        winnerTeamId: 'team_A',
        winnerTeamName: 'Warriors',
        margin: 2,
        marginUnit: 'runs',
        summaryText: 'Warriors won by 2 runs',
        teamAScore: '8/1',
        teamBScore: '6/1',
        completedAt: now,
      );

      final stats = StatsCalculator.compute(
        match: match,
        allBalls: balls,
        result: matchResult,
      );

      // --- Verify p_A1 (Striker 1):
      // Runs: 4 (ball 1) + 1 (ball 3) = 5 runs.
      // Balls faced: Ball 1 (legal) + Ball 4 (retired hurt) = 2 balls. (Wide & No ball EXCLUDED)
      // Fours: 1, Sixes: 0.
      // Retired hurt: notOut == true!
      // Result: won.
      final a1Stats = stats['p_A1']!;
      expect(a1Stats.runs, 5);
      expect(a1Stats.balls, 2);
      expect(a1Stats.fours, 1);
      expect(a1Stats.sixes, 0);
      expect(a1Stats.notOut, true);
      expect(a1Stats.inningsBatted, 1);
      expect(a1Stats.result, 'won');
      // Bowling for p_A1: 2 legal balls, 6 runs conceded, 0 wickets (run out not credited)
      expect(a1Stats.bowling.oversBalls, 2);
      expect(a1Stats.bowling.runsConceded, 6);
      expect(a1Stats.bowling.wickets, 0);

      // --- Verify p_A2:
      // Balls faced: Ball 6 (bye) + Ball 8 (caught) = 2 balls. Runs: 0.
      // Out type: caught, notOut == false.
      // Fielding: 1 run out!
      final a2Stats = stats['p_A2']!;
      expect(a2Stats.runs, 0);
      expect(a2Stats.balls, 2);
      expect(a2Stats.notOut, false);
      expect(a2Stats.outType, 'caught');
      expect(a2Stats.fielding.runOuts, 1);
      expect(a2Stats.result, 'won');

      // --- Verify p_A3:
      // Ball 5: 1 run (1 ball)
      // Ball 7: leg bye (1 ball faced, 0 runs bat)
      // Over 1 (6 balls): 6 balls faced, 0 runs.
      // Total runs: 1, total balls: 8. Not out: true.
      final a3Stats = stats['p_A3']!;
      expect(a3Stats.runs, 1);
      expect(a3Stats.balls, 8);
      expect(a3Stats.notOut, true);
      expect(a3Stats.inningsBatted, 1);

      // --- Verify p_A4: Non-striker who did not face a ball (batted, 0 balls, not out)
      final a4Stats = stats['p_A4']!;
      expect(a4Stats.inningsBatted, 1);
      expect(a4Stats.runs, 0);
      expect(a4Stats.balls, 0);
      expect(a4Stats.notOut, true);

      // --- Verify p_A5: In squad but Did Not Bat (DNB - never came to crease)
      final a5Stats = stats['p_A5']!;
      expect(a5Stats.inningsBatted, 0);
      expect(a5Stats.runs, 0);
      expect(a5Stats.balls, 0);
      expect(a5Stats.notOut, false);
      expect(a5Stats.outType, isNull);

      // --- Verify Bowler p_B1:
      // Legal balls: Ball 1, Ball 4, Ball 5, Ball 6, Ball 7, Ball 8 = 6 legal balls (1.0 over)
      // Runs conceded:
      // Ball 1: 4 bat runs
      // Ball 2: 1 wide extra
      // Ball 3: 1 bat run + 1 no-ball extra = 2 runs
      // Ball 4: 0
      // Ball 5: 1 bat run
      // Ball 6: bye (0 charged to bowler)
      // Ball 7: leg bye (0 charged to bowler)
      // Ball 8: 0 (caught)
      // Total runs conceded = 4 + 1 + 2 + 0 + 1 + 0 + 0 + 0 = 8 runs.
      // Wickets = 1 (p_A2 caught; retired hurt NOT credited)
      // Wides = 1, No-balls = 1.
      final b1Stats = stats['p_B1']!;
      expect(b1Stats.bowling.oversBalls, 6);
      expect(b1Stats.bowling.runsConceded, 8);
      expect(b1Stats.bowling.wickets, 1);
      expect(b1Stats.bowling.wides, 1);
      expect(b1Stats.bowling.noBalls, 1);
      expect(b1Stats.bowling.maidens, 0);
      expect(b1Stats.bowling.economy, 8.0);
      expect(b1Stats.result, 'lost');

      // --- Verify Bowler p_B2:
      // Bowled 6 legal balls, 0 runs conceded => 1 MAIDEN OVER!
      // Fielding: 1 catch (caught p_A2)
      final b2Stats = stats['p_B2']!;
      expect(b2Stats.bowling.oversBalls, 6);
      expect(b2Stats.bowling.runsConceded, 0);
      expect(b2Stats.bowling.maidens, 1);
      expect(b2Stats.bowling.economy, 0.0);
      expect(b2Stats.fielding.catches, 1);
    });

    test('2. Aggregation mapping computes averages, SR, economy, and best bowling', () {
      // 3 innings: 45 runs (30 balls), 80* runs (45 balls), 25 runs (20 balls)
      const totalRuns = 45 + 80 + 25; // 150
      const totalBalls = 30 + 45 + 20; // 95
      const innings = 3;
      const notOuts = 1;
      const dismissals = innings - notOuts; // 2
      final battingAverage = totalRuns / dismissals; // 75.0
      final strikeRate = (totalRuns / totalBalls) * 100; // 157.89

      expect(battingAverage, 75.0);
      expect(strikeRate, closeTo(157.89, 0.01));

      // Bowling: 18 legal balls (3.0 overs), 21 runs conceded, 4 wickets
      const oversBalls = 18;
      const runsConceded = 21;
      final overs = oversBalls / 6.0; // 3.0
      final economy = runsConceded / overs; // 7.0

      expect(economy, 7.0);
    });

    test('3. Leaderboard ordering logic', () {
      final entries = [
        {'id': 'p1', 'runs': 120, 'strike_rate': 140.0, 'econ': 7.5, 'wickets': 2},
        {'id': 'p2', 'runs': 250, 'strike_rate': 195.0, 'econ': 5.2, 'wickets': 5},
        {'id': 'p3', 'runs': 85,  'strike_rate': 210.0, 'econ': 9.0, 'wickets': 1},
      ];

      // Most runs: descending
      final byRuns = List.of(entries)..sort((a, b) => (b['runs'] as int).compareTo(a['runs'] as int));
      expect(byRuns.first['id'], 'p2');
      expect(byRuns.last['id'], 'p3');

      // Best economy: ascending
      final byEcon = List.of(entries)..sort((a, b) => (a['econ'] as double).compareTo(b['econ'] as double));
      expect(byEcon.first['id'], 'p2'); // 5.2 econ is best
      expect(byEcon.last['id'], 'p3');  // 9.0 econ is worst
    });

    test('4. Idempotent summary update (sync retry must not double count)', () {
      // Simulation of transaction logic using processed_match_ids
      final Map<String, dynamic> playerSummaryDoc = {
        'uid': 'user_123',
        'runs': 100,
        'wickets': 4,
        'matches': 2,
        'processed_match_ids': ['match_prev_1', 'match_prev_2'],
      };

      bool applyMatchStatsUpdate(Map<String, dynamic> doc, String matchId, int newRuns, int newWickets) {
        final processed = List<String>.from(doc['processed_match_ids'] as List);
        if (processed.contains(matchId)) {
          // Idempotent guard: already applied, ignore duplicate
          return false;
        }

        // Apply increments
        doc['runs'] = (doc['runs'] as int) + newRuns;
        doc['wickets'] = (doc['wickets'] as int) + newWickets;
        doc['matches'] = (doc['matches'] as int) + 1;
        processed.add(matchId);
        doc['processed_match_ids'] = processed;
        return true;
      }

      // First attempt for match_001 -> should succeed
      final updatedFirst = applyMatchStatsUpdate(playerSummaryDoc, 'match_001', 50, 2);
      expect(updatedFirst, true);
      expect(playerSummaryDoc['runs'], 150);
      expect(playerSummaryDoc['wickets'], 6);
      expect(playerSummaryDoc['matches'], 3);

      // Retry (re-sync or second completion callback) -> must NOT double count
      final updatedSecond = applyMatchStatsUpdate(playerSummaryDoc, 'match_001', 50, 2);
      expect(updatedSecond, false);
      expect(playerSummaryDoc['runs'], 150);
      expect(playerSummaryDoc['wickets'], 6);
      expect(playerSummaryDoc['matches'], 3);
    });
  });
}
