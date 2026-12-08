import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

void main() {
  group('MatchResultCalculator & Completion Lifecycle Unit Tests', () {
    const teamAId = 'team_warriors';
    const teamAName = 'Gujarat Warriors';
    const teamBId = 'team_titans';
    const teamBName = 'Mumbai Titans';

    test('1. Chase won by wickets with balls left', () {
      // Team A batted first, scored 150/6 in 20.0 overs (120 legal balls)
      // Team B chases: reaches 152/4 in 18.2 overs (110 legal balls) in a 20-over match
      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 150,
        innings1Wickets: 6,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 152,
        innings2Wickets: 4,
        innings2Overs: 18.2,
        innings2LegalBalls: 110,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(result.type, 'wickets');
      expect(result.winnerTeamId, teamBId);
      expect(result.winnerTeamName, teamBName);
      // In XI of 11, max wickets fallen is 10. 4 wickets fell -> (11 - 1) - 4 = 6 wickets margin
      expect(result.margin, 6);
      expect(result.marginUnit, 'wickets');
      // 120 - 110 = 10 balls to spare
      expect(result.ballsLeft, 10);
      expect(
        result.summaryText,
        'Mumbai Titans won by 6 wickets (10 balls left)',
      );
      expect(result.teamAScore, '150/6 (20.0 ov)');
      expect(result.teamBScore, '152/4 (18.2 ov)');
    });

    test('2. Defended by runs (team batting first wins)', () {
      // Team A batted first: 175/5 (20.0 ov)
      // Team B: 155/8 (20.0 ov)
      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 175,
        innings1Wickets: 5,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 155,
        innings2Wickets: 8,
        innings2Overs: 20.0,
        innings2LegalBalls: 120,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(result.type, 'runs');
      expect(result.winnerTeamId, teamAId);
      expect(result.winnerTeamName, teamAName);
      // 175 - 155 = 20 runs margin
      expect(result.margin, 20);
      expect(result.marginUnit, 'runs');
      expect(result.ballsLeft, isNull);
      expect(result.summaryText, 'Gujarat Warriors won by 20 runs');
    });

    test('3. Match tied when scores are exactly equal', () {
      // Innings 1: 160/7, Innings 2: 160/9
      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 160,
        innings1Wickets: 7,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 160,
        innings2Wickets: 9,
        innings2Overs: 20.0,
        innings2LegalBalls: 120,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(result.type, 'tie');
      expect(result.winnerTeamId, isNull);
      expect(result.winnerTeamName, isNull);
      expect(result.summaryText, 'Match tied');
    });

    test('4. Abandoned / No Result preserves reason with no fake winner', () {
      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 85,
        innings1Wickets: 2,
        innings1Overs: 10.3,
        innings1LegalBalls: 63,
        innings2Runs: 0,
        innings2Wickets: 0,
        innings2Overs: 0.0,
        innings2LegalBalls: 0,
        maxOvers: 20,
        playersInXI: 11,
        isAbandoned: true,
        abandonReason: 'Heavy Rain and Wet Outfield',
      );

      expect(result.type, 'no_result');
      expect(result.winnerTeamId, isNull);
      expect(result.winnerTeamName, isNull);
      expect(result.reason, 'Heavy Rain and Wet Outfield');
      expect(result.summaryText, 'No result (Heavy Rain and Wet Outfield)');
    });

    test('5. All-out in the 2nd innings (defending total win)', () {
      // Team A made 140/9. Team B was bowled all out for 118 in 17.4 overs.
      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 140,
        innings1Wickets: 9,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 118,
        innings2Wickets: 10,
        innings2Overs: 17.4,
        innings2LegalBalls: 106,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(result.type, 'runs');
      expect(result.winnerTeamId, teamAId);
      expect(result.margin, 22);
      expect(result.summaryText, 'Gujarat Warriors won by 22 runs');
    });

    test('6. Overs finished in the 2nd innings (defending total win)', () {
      // Team A: 130/7. Team B: 125/6 after 20.0 overs finished.
      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 130,
        innings1Wickets: 7,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 125,
        innings2Wickets: 6,
        innings2Overs: 20.0,
        innings2LegalBalls: 120,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(result.type, 'runs');
      expect(result.winnerTeamId, teamAId);
      expect(result.margin, 5);
      expect(result.summaryText, 'Gujarat Warriors won by 5 runs');
    });

    test('7. Reopen after Undo: sync queue receives clear_result and status: live', () async {
      final localDb = ScoringLocalDb(dbFactory: newDatabaseFactoryMemory());
      final now = DateTime.now();

      // Enqueue undo op for completed match
      final undoOp = SyncOperation(
        matchId: 'match_100',
        seq: 50,
        opType: 'undo',
        currentSummaryData: {
          'score': 148,
          'wickets': 4,
          'overs': 18.1,
          'status': 'live',
          'clear_result': true,
        },
        createdAt: now,
      );

      final queueId = await localDb.enqueueSyncOp(undoOp);
      final pending = await localDb.getPendingQueue('match_100');

      expect(pending.length, 1);
      expect(pending.first.queueId, queueId);
      expect(pending.first.opType, 'undo');
      expect(pending.first.currentSummaryData['status'], 'live');
      expect(pending.first.currentSummaryData['clear_result'], true);

      await localDb.close();
    });

    test('8. Result written once with no duplicates after offline sync', () async {
      final localDb = ScoringLocalDb(dbFactory: newDatabaseFactoryMemory());
      final now = DateTime.now();

      final result = MatchResultCalculator.computeResult(
        teamAId: teamAId,
        teamAName: teamAName,
        teamBId: teamBId,
        teamBName: teamBName,
        battingFirstTeamId: teamAId,
        innings1Runs: 150,
        innings1Wickets: 8,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 154,
        innings2Wickets: 5,
        innings2Overs: 19.1,
        innings2LegalBalls: 115,
        maxOvers: 20,
        playersInXI: 11,
      );

      // Offline batch sync enqueues final winning ball and summary update
      final op1 = SyncOperation(
        matchId: 'match_offline',
        seq: 115,
        opType: 'add',
        ballData: {'seq': 115, 'runsBat': 4},
        currentSummaryData: {
          'score': 154,
          'wickets': 5,
          'overs': 19.1,
          'status': 'completed',
          'result': result.toMap(),
        },
        createdAt: now,
      );

      await localDb.enqueueSyncOp(op1);

      // Verify FIFO queue has exactly 1 operation and carries completed status & result
      final queue = await localDb.getPendingQueue('match_offline');
      expect(queue.length, 1);
      final queuedOp = queue.first;
      expect(queuedOp.currentSummaryData['status'], 'completed');
      expect(queuedOp.currentSummaryData['result']['type'], 'wickets');
      expect(queuedOp.currentSummaryData['result']['margin'], 5);

      // Dequeue upon sync completion
      await localDb.dequeueSyncOp(queuedOp.queueId!);
      final afterSync = await localDb.getPendingQueue('match_offline');
      expect(afterSync.isEmpty, true);

      await localDb.close();
    });

    test('9. Fantasy Points POTM calculation uses documented formula', () {
      final battingStats = {
        'player_1': const BatterStats(playerId: 'player_1', runs: 65, balls: 42, fours: 6, sixes: 3),
        'player_2': const BatterStats(playerId: 'player_2', runs: 20, balls: 15, fours: 2, sixes: 0),
      };
      final bowlingStats = {
        'player_1': const BowlerStats(playerId: 'player_1', legalBalls: 12, runsConceded: 10, wickets: 1, maidens: 0),
        'player_2': const BowlerStats(playerId: 'player_2', legalBalls: 24, runsConceded: 22, wickets: 3, maidens: 1),
      };
      final playerNames = {
        'player_1': 'All-Rounder Rohit',
        'player_2': 'Bowler Jasprit',
      };

      final points = MatchResultCalculator.calculatePlayerPoints(
        allBattingStats: battingStats,
        allBowlingStats: bowlingStats,
        playerNames: playerNames,
      );

      expect(points.length, 2);

      // Player 1:
      // Batting: 65*1 + 6*1 + 3*2 = 65 + 6 + 6 = 77
      // Bowling: 1*20 + 0*10 = 20
      // Total: 77 + 20 = 97
      final p1 = points.firstWhere((p) => p.playerId == 'player_1');
      expect(p1.totalPoints, 97);
      expect(p1.playerName, 'All-Rounder Rohit');

      // Player 2:
      // Batting: 20*1 + 2*1 + 0*2 = 22
      // Bowling: 3*20 + 1*10 = 70
      // Total: 22 + 70 = 92
      final p2 = points.firstWhere((p) => p.playerId == 'player_2');
      expect(p2.totalPoints, 92);
      expect(p2.playerName, 'Bowler Jasprit');

      // Sorted descending: Player 1 is #1 POTM candidate
      expect(points.first.playerId, 'player_1');
    });

    test('10. Quick teams with long names preserve full name in result', () {
      const longTeamA = 'Royal Challengers Bangalore Cricket Club of Karnataka';
      const longTeamB = 'Sunrisers Hyderabad Super Kings Championship Eleven';

      final resultRuns = MatchResultCalculator.computeResult(
        teamAId: 'quick_a',
        teamAName: longTeamA,
        teamBId: 'quick_b',
        teamBName: longTeamB,
        battingFirstTeamId: 'quick_a',
        innings1Runs: 198,
        innings1Wickets: 4,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 162,
        innings2Wickets: 9,
        innings2Overs: 20.0,
        innings2LegalBalls: 120,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(resultRuns.winnerTeamName, longTeamA);
      expect(resultRuns.summaryText, '$longTeamA won by 36 runs');

      final resultChase = MatchResultCalculator.computeResult(
        teamAId: 'quick_a',
        teamAName: longTeamA,
        teamBId: 'quick_b',
        teamBName: longTeamB,
        battingFirstTeamId: 'quick_a',
        innings1Runs: 140,
        innings1Wickets: 8,
        innings1Overs: 20.0,
        innings1LegalBalls: 120,
        innings2Runs: 142,
        innings2Wickets: 3,
        innings2Overs: 17.5,
        innings2LegalBalls: 107,
        maxOvers: 20,
        playersInXI: 11,
      );

      expect(resultChase.winnerTeamName, longTeamB);
      expect(resultChase.summaryText, '$longTeamB won by 7 wickets (13 balls left)');
    });

    test('11. Detect generic summaries accurately', () {
      expect(MatchResultCalculator.isGenericSummary('defending team won by 36 runs'), true);
      expect(MatchResultCalculator.isGenericSummary('Defending team won by 36 runs.'), true);
      expect(MatchResultCalculator.isGenericSummary('Team chased target! Won by 6 wickets.'), true);
      expect(MatchResultCalculator.isGenericSummary('chasing team won by 4 wickets'), true);
      expect(MatchResultCalculator.isGenericSummary('Team A won by 10 runs'), true);
      expect(MatchResultCalculator.isGenericSummary('Team B won by 5 wickets'), true);
      expect(MatchResultCalculator.isGenericSummary('Match completed'), true);
      expect(MatchResultCalculator.isGenericSummary(null), true);
      expect(MatchResultCalculator.isGenericSummary(''), true);

      expect(MatchResultCalculator.isGenericSummary('Gujarat Warriors won by 20 runs'), false);
      expect(MatchResultCalculator.isGenericSummary('Mumbai Titans won by 6 wickets (10 balls left)'), false);
      expect(MatchResultCalculator.isGenericSummary('Match tied'), false);
      expect(MatchResultCalculator.isGenericSummary('No result'), false);
    });

    test('12. rebuildFromData replaces generic result with real team name', () {
      final fakeMatchData = {
        'team_a_name': 'Chennai Super Kings',
        'team_b_name': 'Kolkata Knight Riders',
        'team_a_id': 'csk',
        'team_b_id': 'kkr',
        'batting_first_team_id': 'csk',
        'result': {
          'type': 'runs',
          'margin': 36,
          'margin_unit': 'runs',
          'summary_text': 'defending team won by 36 runs',
          'team_a_score': '180/4 (20.0 ov)',
          'team_b_score': '144/8 (20.0 ov)',
        },
      };

      final rebuilt = MatchResultCalculator.rebuildFromData(fakeMatchData);
      expect(rebuilt.winnerTeamName, 'Chennai Super Kings');
      expect(rebuilt.summaryText, 'Chennai Super Kings won by 36 runs');
      expect(MatchResultCalculator.isGenericSummary(rebuilt.summaryText), false);
    });
  });
}
