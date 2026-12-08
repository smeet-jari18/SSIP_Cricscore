import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';

void main() {
  group('FIX 3 & FIX 4 Tests', () {
    test('CricketMatch resolves guest and quick-team names from players snapshot', () {
      final match = CricketMatch(
        id: 'match_123',
        status: 'completed',
        matchType: 'T20',
        overs: 20,
        ballType: 'tennis',
        teamAId: 'team_a',
        teamBId: 'team_b',
        teamAName: 'Mumbai XI',
        teamBName: 'Delhi Stars',
        groundName: 'Wankhede',
        scheduledAt: DateTime.now(),
        ownerUid: 'user_owner',
        scorerUid: 'user_scorer',
        players: {
          'guest_1': {
            'name': 'Rohit Sharma',
            'is_guest': true,
            'team_id': 'team_a',
          },
          'guest_2': {
            'name': 'Virat Kohli',
            'is_guest': true,
            'team_id': 'team_b',
          },
        },
      );

      expect(match.resolvePlayerName('guest_1'), 'Rohit Sharma');
      expect(match.resolvePlayerName('guest_2'), 'Virat Kohli');
    });

    test('CricketMatch falls back to roster names, then to "Player", never raw id', () {
      final match = CricketMatch(
        id: 'match_123',
        status: 'live',
        matchType: 'T20',
        overs: 20,
        ballType: 'tennis',
        teamAId: 'team_a',
        teamBId: 'team_b',
        teamAName: 'Mumbai XI',
        teamBName: 'Delhi Stars',
        groundName: 'Wankhede',
        scheduledAt: DateTime.now(),
        ownerUid: 'user_owner',
        scorerUid: 'user_scorer',
        players: {},
      );

      // Fallback to roster
      expect(
        match.resolvePlayerName('user_abc', fallbackRosterNames: {'user_abc': 'Saurav Ganguly'}),
        'Saurav Ganguly',
      );

      // Missing in both snapshot and roster -> "Player" (never raw guest id or uid)
      expect(match.resolvePlayerName('guest_i194AbeZWJXf1POvYLIv_1'), 'Player');
      expect(match.resolvePlayerName('unknown_long_uid_12345'), 'Player');
      expect(match.resolvePlayerName(null), 'Player');
      expect(match.resolvePlayerName(''), 'Player');
    });

    test('Retired hurt is NOT counted as a wicket in the team score', () {
      final initial = ScoringEngine.createInitialState(
        matchId: 'm1',
        inningsNo: 1,
        battingTeamId: 'tA',
        bowlingTeamId: 'tB',
        battingTeamName: 'Mumbai XI',
        bowlingTeamName: 'Delhi Stars',
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        maxOvers: 20,
        maxWickets: 10,
      );

      // Ball 1: 4 runs off bat
      final b1 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 4,
        extraRuns: 0,
        timestamp: DateTime.now(),
      );
      var state = ScoringEngine.apply(initial, b1);
      expect(state.totalRuns, 4);
      expect(state.wickets, 0);

      // Ball 2: Wicket - Run out (counts as 1 wicket)
      final b2 = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 0,
        extraRuns: 0,
        timestamp: DateTime.now(),
        wicket: const WicketEvent(
          type: WicketType.runOut,
          playerOutId: 'p2',
        ),
      );
      state = ScoringEngine.apply(state, b2);
      expect(state.wickets, 1);
      expect(state.fallOfWickets.length, 1);

      // Replace dismissed batsman
      state = ScoringEngine.setNewBatter(state, 'p3');

      // Ball 3: Retired hurt (MUST NOT count as a team wicket!)
      final b3 = BallEvent(
        seq: 3,
        inningsNo: 1,
        overNo: 0,
        ballNo: 3,
        strikerId: 'p3',
        nonStrikerId: 'p1',
        bowlerId: 'b1',
        runsBat: 0,
        extraRuns: 0,
        timestamp: DateTime.now(),
        wicket: const WicketEvent(
          type: WicketType.retiredHurt,
          playerOutId: 'p3',
        ),
      );
      state = ScoringEngine.apply(state, b3);

      // Team wickets remain 1 (retired hurt is not a dismissal wicket)
      expect(state.wickets, 1);
      expect(state.fallOfWickets.length, 1); // No fall of wicket added
      expect(state.battingStats['p3']?.howOut, 'retired hurt');
      expect(state.battingStats['p3']?.isOut, isFalse);
    });

    test('MatchResultCalculator builds winner team name without generic labels', () {
      final resultRuns = MatchResultCalculator.computeResult(
        teamAId: 'team_a',
        teamAName: 'Mumbai XI',
        teamBId: 'team_b',
        teamBName: 'Delhi Stars',
        battingFirstTeamId: 'team_a',
        innings1Runs: 369,
        innings1Wickets: 1,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 333,
        innings2Wickets: 5,
        innings2Overs: 20.0,
        innings2LegalBalls: 120,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(resultRuns.winnerTeamName, 'Mumbai XI');
      expect(resultRuns.summaryText, 'Mumbai XI won by 36 runs');
      expect(resultRuns.summaryText.contains('Defending'), isFalse);
      expect(resultRuns.summaryText.contains('Chasing'), isFalse);

      final resultWickets = MatchResultCalculator.computeResult(
        teamAId: 'team_a',
        teamAName: 'Mumbai XI',
        teamBId: 'team_b',
        teamBName: 'Delhi Stars',
        battingFirstTeamId: 'team_a',
        innings1Runs: 150,
        innings1Wickets: 8,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 151,
        innings2Wickets: 4,
        innings2Overs: 18.2,
        innings2LegalBalls: 110,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(resultWickets.winnerTeamName, 'Delhi Stars');
      expect(resultWickets.summaryText, 'Delhi Stars won by 6 wickets (10 balls left)');
      expect(resultWickets.summaryText.contains('Defending'), isFalse);
      expect(resultWickets.summaryText.contains('Chasing'), isFalse);
    });
  });
}
