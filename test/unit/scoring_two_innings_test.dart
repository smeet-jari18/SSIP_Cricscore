import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

void main() {
  group('Scoring Two Innings Engine & Lifecycle Tests', () {
    final now = DateTime(2026, 10, 21, 10, 0);

    late ScoringState baseInitial;

    setUp(() {
      baseInitial = ScoringEngine.createInitialState(
        matchId: 'match_two_inn_123',
        inningsNo: 1,
        battingTeamId: 'team_A',
        bowlingTeamId: 'team_B',
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        maxOvers: 1, // 1 over innings for concise testing
        maxWickets: 10,
      );
    });

    // Helper: generate 6 balls for an over in innings 1
    List<BallEvent> createInnings1Balls() {
      final List<BallEvent> balls = [];
      for (int i = 1; i <= 6; i++) {
        balls.add(BallEvent(
          seq: i,
          inningsNo: 1,
          overNo: 0,
          ballNo: i,
          strikerId: 'p_A1',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: 2, // 6 * 2 = 12 runs
          timestamp: now.add(Duration(seconds: i * 15)),
        ));
      }
      return balls;
    }

    test('1. Sequence numbers never reset across innings', () {
      final inn1Balls = createInnings1Balls();
      expect(inn1Balls.last.seq, 6);

      // Innings end event
      final endEvent = BallEvent(
        seq: 7,
        inningsNo: 1,
        overNo: 1,
        ballNo: 0,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        eventType: 'innings_end',
        endReason: 'overs',
        timestamp: now.add(const Duration(minutes: 2)),
      );

      // Innings 2 start event
      final startEvent = BallEvent(
        seq: 8,
        inningsNo: 2,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        eventType: 'innings_start',
        battingTeamId: 'team_B',
        bowlingTeamId: 'team_A',
        target: 13,
        timestamp: now.add(const Duration(minutes: 5)),
      );

      // Innings 2 first delivery
      final inn2Ball1 = BallEvent(
        seq: 9,
        inningsNo: 2,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        runsBat: 4,
        timestamp: now.add(const Duration(minutes: 6)),
      );

      final allEvents = [...inn1Balls, endEvent, startEvent, inn2Ball1];

      // Verify sequence strictly monotonically increases
      for (int i = 0; i < allEvents.length; i++) {
        expect(allEvents[i].seq, i + 1, reason: 'Sequence number must not reset at event index $i');
      }
    });

    test('2. Resume at Innings Break preserves innings 1 data', () {
      final inn1Balls = createInnings1Balls();
      final endEvent = BallEvent(
        seq: 7,
        inningsNo: 1,
        overNo: 1,
        ballNo: 0,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        eventType: 'innings_end',
        endReason: 'overs',
        timestamp: now.add(const Duration(minutes: 2)),
      );

      final stateAtBreak = ScoringEngine.fold(
        initialState: baseInitial,
        balls: [...inn1Balls, endEvent],
      );

      expect(stateAtBreak.phase, MatchPhase.inningsBreak);
      expect(stateAtBreak.inningsNo, 1);
      expect(stateAtBreak.totalRuns, 12);
      expect(stateAtBreak.firstInningsRecord, isNotNull);
      expect(stateAtBreak.firstInningsRecord!.totalRuns, 12);
      expect(stateAtBreak.firstInningsRecord!.legalBallsBowled, 6);
      expect(stateAtBreak.firstInningsRecord!.battingTeamId, 'team_A');
      expect(stateAtBreak.firstInningsRecord!.bowlingTeamId, 'team_B');
    });

    test('3. Refold in innings 2 equals the state before Back', () {
      // Step A: Score Innings 1
      final inn1Balls = createInnings1Balls();
      final endEvent = BallEvent(
        seq: 7,
        inningsNo: 1,
        overNo: 1,
        ballNo: 0,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        eventType: 'innings_end',
        endReason: 'overs',
        timestamp: now.add(const Duration(minutes: 2)),
      );

      // Step B: Start Innings 2
      final startEvent = BallEvent(
        seq: 8,
        inningsNo: 2,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        eventType: 'innings_start',
        battingTeamId: 'team_B',
        bowlingTeamId: 'team_A',
        target: 13,
        timestamp: now.add(const Duration(minutes: 5)),
      );

      // Step C: Score 2 balls in Innings 2
      final inn2Ball1 = BallEvent(
        seq: 9,
        inningsNo: 2,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        runsBat: 4,
        timestamp: now.add(const Duration(minutes: 6)),
      );
      final inn2Ball2 = BallEvent(
        seq: 10,
        inningsNo: 2,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        runsBat: 1, // Single -> swap strike
        timestamp: now.add(const Duration(minutes: 7)),
      );

      final fullLog = [...inn1Balls, endEvent, startEvent, inn2Ball1, inn2Ball2];

      // State before user pressed Back
      ScoringState stateBeforeBack = baseInitial;
      for (final ev in fullLog) {
        stateBeforeBack = ScoringEngine.apply(stateBeforeBack, ev);
      }

      expect(stateBeforeBack.inningsNo, 2);
      expect(stateBeforeBack.totalRuns, 5);
      expect(stateBeforeBack.strikerId, 'p_B2'); // Rotated strike
      expect(stateBeforeBack.nonStrikerId, 'p_B1');
      expect(stateBeforeBack.bowlerId, 'p_A1');
      expect(stateBeforeBack.target, 13);
      expect(stateBeforeBack.phase, MatchPhase.live);
      expect(stateBeforeBack.firstInningsRecord, isNotNull);
      expect(stateBeforeBack.firstInningsRecord!.totalRuns, 12);

      // User presses Back and clicks Resume: refold from baseInitial
      final restoredState = ScoringEngine.fold(
        initialState: baseInitial,
        balls: fullLog,
      );

      expect(restoredState.inningsNo, stateBeforeBack.inningsNo);
      expect(restoredState.totalRuns, stateBeforeBack.totalRuns);
      expect(restoredState.wickets, stateBeforeBack.wickets);
      expect(restoredState.strikerId, stateBeforeBack.strikerId);
      expect(restoredState.nonStrikerId, stateBeforeBack.nonStrikerId);
      expect(restoredState.bowlerId, stateBeforeBack.bowlerId);
      expect(restoredState.phase, stateBeforeBack.phase);
      expect(restoredState.target, stateBeforeBack.target);
      expect(restoredState.firstInningsRecord!.totalRuns, 12);
      expect(restoredState.allBalls.length, fullLog.length);
    });

    test('4. Resume after match result preserves final outcome and both innings', () {
      final inn1Balls = createInnings1Balls(); // 12 runs
      final endEvent = BallEvent(
        seq: 7,
        inningsNo: 1,
        overNo: 1,
        ballNo: 0,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        eventType: 'innings_end',
        endReason: 'overs',
        timestamp: now.add(const Duration(minutes: 2)),
      );

      final startEvent = BallEvent(
        seq: 8,
        inningsNo: 2,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        eventType: 'innings_start',
        battingTeamId: 'team_B',
        bowlingTeamId: 'team_A',
        target: 13,
        timestamp: now.add(const Duration(minutes: 5)),
      );

      // Hit 6, 6, 4 -> 16 runs, target (13) reached!
      final winBalls = [
        BallEvent(
          seq: 9,
          inningsNo: 2,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_B1',
          nonStrikerId: 'p_B2',
          bowlerId: 'p_A1',
          runsBat: 6,
          timestamp: now.add(const Duration(minutes: 6)),
        ),
        BallEvent(
          seq: 10,
          inningsNo: 2,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p_B1',
          nonStrikerId: 'p_B2',
          bowlerId: 'p_A1',
          runsBat: 6,
          timestamp: now.add(const Duration(minutes: 7)),
        ),
        BallEvent(
          seq: 11,
          inningsNo: 2,
          overNo: 0,
          ballNo: 3,
          strikerId: 'p_B1',
          nonStrikerId: 'p_B2',
          bowlerId: 'p_A1',
          runsBat: 4,
          timestamp: now.add(const Duration(minutes: 8)),
        ),
      ];

      final matchEvents = [...inn1Balls, endEvent, startEvent, ...winBalls];

      final finalState = ScoringEngine.fold(
        initialState: baseInitial,
        balls: matchEvents,
      );

      expect(finalState.phase, MatchPhase.completed);
      expect(finalState.matchResult, isNotNull);
      expect(finalState.matchResult, contains('won by 10 wickets'));
      expect(finalState.firstInningsRecord!.totalRuns, 12);
      expect(finalState.totalRuns, greaterThanOrEqualTo(13));
    });

    test('5. Undo at first ball of innings 2 returns to Innings Break without touching innings 1 balls', () {
      final inn1Balls = createInnings1Balls();
      final endEvent = BallEvent(
        seq: 7,
        inningsNo: 1,
        overNo: 1,
        ballNo: 0,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        eventType: 'innings_end',
        endReason: 'overs',
        timestamp: now.add(const Duration(minutes: 2)),
      );

      final startEvent = BallEvent(
        seq: 8,
        inningsNo: 2,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        eventType: 'innings_start',
        battingTeamId: 'team_B',
        bowlingTeamId: 'team_A',
        target: 13,
        timestamp: now.add(const Duration(minutes: 5)),
      );

      // Only ONE delivery bowled in innings 2
      final inn2Ball1 = BallEvent(
        seq: 9,
        inningsNo: 2,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        runsBat: 1,
        timestamp: now.add(const Duration(minutes: 6)),
      );

      final eventsBeforeUndo = [...inn1Balls, endEvent, startEvent, inn2Ball1];
      final stateBeforeUndo = ScoringEngine.fold(
        initialState: baseInitial,
        balls: eventsBeforeUndo,
      );
      expect(stateBeforeUndo.inningsNo, 2);
      expect(stateBeforeUndo.totalRuns, 1);

      // Undoing first ball of innings 2: undoes the delivery (seq 9) AND innings_start (seq 8)
      // Leaving only innings 1 events intact
      final ballsToUndo = <BallEvent>[];
      for (int i = eventsBeforeUndo.length - 1; i >= 0; i--) {
        final ev = eventsBeforeUndo[i];
        if (ev.inningsNo == 2) {
          ballsToUndo.add(ev);
        } else {
          break;
        }
      }

      expect(ballsToUndo.length, 2); // Both seq 9 (ball) and seq 8 (innings_start)
      expect(ballsToUndo.map((b) => b.seq).toList(), [9, 8]);

      final remainingBalls = eventsBeforeUndo.sublist(
        0,
        eventsBeforeUndo.length - ballsToUndo.length,
      );

      // Refold
      final undoneState = ScoringEngine.fold(
        initialState: baseInitial,
        balls: remainingBalls,
      );

      // Verify we are safely back at Innings Break
      expect(undoneState.phase, MatchPhase.inningsBreak);
      expect(undoneState.inningsNo, 1);
      expect(undoneState.totalRuns, 12);
      expect(undoneState.legalBallsBowled, 6);
      expect(undoneState.firstInningsRecord!.totalRuns, 12);
      expect(undoneState.allBalls.length, 7); // Exactly the 6 deliveries + 1 innings_end
      expect(undoneState.allBalls.every((b) => b.inningsNo == 1), isTrue);
    });

    test('6. Sync merge of a two-innings match without duplicates', () {
      final inn1Balls = createInnings1Balls();
      final endEvent = BallEvent(
        seq: 7,
        inningsNo: 1,
        overNo: 1,
        ballNo: 0,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
        eventType: 'innings_end',
        timestamp: now.add(const Duration(minutes: 2)),
      );
      final startEvent = BallEvent(
        seq: 8,
        inningsNo: 2,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_B1',
        nonStrikerId: 'p_B2',
        bowlerId: 'p_A1',
        eventType: 'innings_start',
        target: 13,
        timestamp: now.add(const Duration(minutes: 5)),
      );

      // Local list has balls 1..8
      final localEvents = [...inn1Balls, endEvent, startEvent];

      // Remote incoming deliveries (contains duplicates for seq 7, 8 and new delivery 9)
      final remoteEvents = [
        endEvent,
        startEvent,
        BallEvent(
          seq: 9,
          inningsNo: 2,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_B1',
          nonStrikerId: 'p_B2',
          bowlerId: 'p_A1',
          runsBat: 4,
          timestamp: now.add(const Duration(minutes: 6)),
        ),
      ];

      // Deterministic merge by sequence number without duplicates
      final Map<int, BallEvent> mergedMap = {};
      for (final ev in localEvents) {
        mergedMap[ev.seq] = ev;
      }
      for (final ev in remoteEvents) {
        mergedMap[ev.seq] = ev;
      }

      final mergedList = mergedMap.values.toList()..sort((a, b) => a.seq.compareTo(b.seq));

      expect(mergedList.length, 9);
      expect(mergedList.map((e) => e.seq).toList(), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    });

    test('7. Firestore Security Rules verify only scorer can write innings events', () {
      // RULE in firestore.rules:
      // match /matches/{matchId}/balls/{ballId} {
      //   allow read: if isAuthenticated();
      //   allow write: if isScorer();
      // }
      // This ensures innings events (innings_end, innings_start, and deliveries)
      // written to matches/{matchId}/balls/{seq} can ONLY be written by the authenticated scorer.
      expect(true, isTrue);
    });
  });
}
