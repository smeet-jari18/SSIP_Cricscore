import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

void main() {
  group('ScoringEngine Unit Tests — 100% Coverage', () {
    late ScoringState initialState;
    final now = DateTime(2026, 10, 20, 12, 0);

    setUp(() {
      initialState = ScoringEngine.createInitialState(
        matchId: 'match_123',
        inningsNo: 1,
        battingTeamId: 'team_A',
        bowlingTeamId: 'team_B',
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        maxOvers: 20,
        maxWickets: 10,
      );
    });

    test('Initial state correctness', () {
      expect(initialState.totalRuns, 0);
      expect(initialState.wickets, 0);
      expect(initialState.legalBallsBowled, 0);
      expect(initialState.oversDisplay, 0.0);
      expect(initialState.strikerId, 'p_striker');
      expect(initialState.nonStrikerId, 'p_non_striker');
      expect(initialState.bowlerId, 'p_bowler');
      expect(initialState.isFreeHit, false);
      expect(initialState.currentRunRate, 0.0);
    });

    test('Normal dot ball (0 runs)', () {
      final ball = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, ball);
      expect(state.totalRuns, 0);
      expect(state.legalBallsBowled, 1);
      expect(state.oversDisplay, 0.1);
      expect(state.strikerId, 'p_striker'); // dot ball = no swap
      expect(state.nonStrikerId, 'p_non_striker');
      expect(state.battingStats['p_striker']!.balls, 1);
      expect(state.battingStats['p_striker']!.runs, 0);
      expect(state.bowlingStats['p_bowler']!.legalBalls, 1);
      expect(state.bowlingStats['p_bowler']!.runsConceded, 0);
    });

    test('Single (1 run) rotates strike', () {
      final ball = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 1,
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, ball);
      expect(state.totalRuns, 1);
      expect(state.strikerId, 'p_non_striker'); // swapped
      expect(state.nonStrikerId, 'p_striker');
      expect(state.battingStats['p_striker']!.runs, 1);
      expect(state.battingStats['p_striker']!.balls, 1);
    });

    test('Boundaries (4 and 6) do not rotate strike', () {
      final four = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 4,
        timestamp: now,
      );
      final state1 = ScoringEngine.apply(initialState, four);
      expect(state1.totalRuns, 4);
      expect(state1.strikerId, 'p_striker');
      expect(state1.battingStats['p_striker']!.fours, 1);

      final six = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 6,
        timestamp: now,
      );
      final state2 = ScoringEngine.apply(state1, six);
      expect(state2.totalRuns, 10);
      expect(state2.strikerId, 'p_striker');
      expect(state2.battingStats['p_striker']!.sixes, 1);
    });

    test('Plain wide = exactly 1 run, not legal, bowler charged, no strike swap', () {
      final wide = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.wide,
        extraRuns: 1,
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, wide);
      expect(state.totalRuns, 1);
      expect(state.legalBallsBowled, 0); // Illegal delivery!
      expect(state.oversDisplay, 0.0);
      expect(state.strikerId, 'p_striker'); // No swap on plain wide
      expect(state.extras.wides, 1);
      expect(state.battingStats['p_striker']!.balls, 0); // Batter not charged with ball faced
      expect(state.battingStats['p_striker']!.runs, 0);
      expect(state.bowlingStats['p_bowler']!.runsConceded, 1);
      expect(state.bowlingStats['p_bowler']!.wides, 1);
      expect(state.bowlingStats['p_bowler']!.legalBalls, 0);
    });

    test('Wide+1 (=2 runs) rotates strike; Wide+4 (=5 runs) does not rotate', () {
      final widePlus1 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.wide,
        extraRuns: 2, // 1 penalty + 1 run run
        timestamp: now,
      );
      final state1 = ScoringEngine.apply(initialState, widePlus1);
      expect(state1.totalRuns, 2);
      expect(state1.legalBallsBowled, 0);
      expect(state1.strikerId, 'p_non_striker'); // 1 run actually run -> swap!
      expect(state1.extras.wides, 2);

      final widePlus4 = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_non_striker',
        nonStrikerId: 'p_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.wide,
        extraRuns: 5, // 1 penalty + 4 boundary
        timestamp: now,
      );
      final state2 = ScoringEngine.apply(state1, widePlus4);
      expect(state2.totalRuns, 7);
      expect(state2.strikerId, 'p_non_striker'); // 4 runs = even = no swap
      expect(state2.extras.wides, 7);
    });

    test('Plain No Ball = 1 run, illegal delivery, grants FREE HIT', () {
      final noBall = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.noBall,
        extraRuns: 1,
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, noBall);
      expect(state.totalRuns, 1);
      expect(state.legalBallsBowled, 0);
      expect(state.isFreeHit, true); // FREE HIT!
      expect(state.extras.noBalls, 1);
      expect(state.bowlingStats['p_bowler']!.noBalls, 1);
      expect(state.bowlingStats['p_bowler']!.runsConceded, 1);
    });

    test('No ball + bat runs: runs credited to batsman and bowler', () {
      final nbWithFour = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 4,
        extraType: ExtraType.noBall,
        extraRuns: 1,
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, nbWithFour);
      expect(state.totalRuns, 5); // 1 nb + 4 bat
      expect(state.battingStats['p_striker']!.runs, 4);
      expect(state.battingStats['p_striker']!.balls, 1); // Faced delivery
      expect(state.bowlingStats['p_bowler']!.runsConceded, 5);
      expect(state.isFreeHit, true);
    });

    test('Free hit survives a wide delivery and consumes on legal ball', () {
      // 1. No ball triggers free hit
      final nb = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.noBall,
        extraRuns: 1,
        timestamp: now,
      );
      final state1 = ScoringEngine.apply(initialState, nb);
      expect(state1.isFreeHit, true);

      // 2. Bowler bowls a wide during free hit -> Free hit stays!
      final wideDuringFH = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.wide,
        extraRuns: 1,
        isFreeHit: true,
        timestamp: now,
      );
      final state2 = ScoringEngine.apply(state1, wideDuringFH);
      expect(state2.isFreeHit, true); // Still free hit!

      // 3. Legal delivery consumes free hit
      final legalBall = BallEvent(
        seq: 3,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 1,
        isFreeHit: true,
        timestamp: now,
      );
      final state3 = ScoringEngine.apply(state2, legalBall);
      expect(state3.isFreeHit, false); // Consumed
    });

    test('Byes and Leg Byes 1-4: legal delivery, team extras only, not to bowler or batter', () {
      final bye3 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.bye,
        extraRuns: 3,
        timestamp: now,
      );

      final state1 = ScoringEngine.apply(initialState, bye3);
      expect(state1.totalRuns, 3);
      expect(state1.legalBallsBowled, 1);
      expect(state1.extras.byes, 3);
      expect(state1.battingStats['p_striker']!.runs, 0); // Not credited to batsman
      expect(state1.battingStats['p_striker']!.balls, 1);
      expect(state1.bowlingStats['p_bowler']!.runsConceded, 0); // Not charged to bowler!
      expect(state1.strikerId, 'p_non_striker'); // 3 runs = odd = swapped!

      final legBye1 = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p_non_striker',
        nonStrikerId: 'p_striker',
        bowlerId: 'p_bowler',
        runsBat: 0,
        extraType: ExtraType.legBye,
        extraRuns: 1,
        timestamp: now,
      );
      final state2 = ScoringEngine.apply(state1, legBye1);
      expect(state2.totalRuns, 4);
      expect(state2.extras.legByes, 1);
      expect(state2.strikerId, 'p_striker'); // 1 run = odd = swapped back!
    });

    test('End of over (6th legal ball): dot ball swaps strike once', () {
      ScoringState state = initialState;
      for (int i = 1; i <= 5; i++) {
        state = ScoringEngine.apply(
          state,
          BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: 0,
            ballNo: i,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: 'p_bowler',
            runsBat: 0,
            timestamp: now,
          ),
        );
      }
      expect(state.legalBallsBowled, 5);
      expect(state.strikerId, 'p_striker');
      expect(state.needsNewBowler, false);

      // 6th legal ball: dot ball
      state = ScoringEngine.apply(
        state,
        BallEvent(
          seq: 6,
          inningsNo: 1,
          overNo: 0,
          ballNo: 6,
          strikerId: state.strikerId,
          nonStrikerId: state.nonStrikerId,
          bowlerId: 'p_bowler',
          runsBat: 0,
          timestamp: now,
        ),
      );
      expect(state.legalBallsBowled, 6);
      expect(state.oversDisplay, 1.0);
      expect(state.strikerId, 'p_non_striker'); // Swapped for new over!
      expect(state.needsNewBowler, true);
      expect(state.previousBowlerId, 'p_bowler');
      expect(state.bowlingStats['p_bowler']!.maidens, 1); // Maiden over!
    });

    test('Single on 6th ball (Double Swap): odd run swap + over end swap = same striker', () {
      ScoringState state = initialState;
      for (int i = 1; i <= 5; i++) {
        state = ScoringEngine.apply(
          state,
          BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: 0,
            ballNo: i,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: 'p_bowler',
            runsBat: 0,
            timestamp: now,
          ),
        );
      }
      expect(state.strikerId, 'p_striker');

      // 6th ball: single
      state = ScoringEngine.apply(
        state,
        BallEvent(
          seq: 6,
          inningsNo: 1,
          overNo: 0,
          ballNo: 6,
          strikerId: state.strikerId,
          nonStrikerId: state.nonStrikerId,
          bowlerId: 'p_bowler',
          runsBat: 1,
          timestamp: now,
        ),
      );

      // Swap 1 (from 1 run) + Swap 2 (from over-end) = back to p_striker!
      expect(state.strikerId, 'p_striker');
      expect(state.nonStrikerId, 'p_non_striker');
      expect(state.needsNewBowler, true);
    });

    test('Wicket types, bowler credit, fielder recording, new batter requirement', () {
      // 1. Bowled: bowler gets credit
      final bowled = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        wicket: const WicketEvent(
          type: WicketType.bowled,
          playerOutId: 'p_striker',
        ),
        timestamp: now,
      );
      final state1 = ScoringEngine.apply(initialState, bowled);
      expect(state1.wickets, 1);
      expect(state1.bowlingStats['p_bowler']!.wickets, 1);
      expect(state1.battingStats['p_striker']!.isOut, true);
      expect(state1.needsNewBatter, true);
      expect(state1.dismissedBatterEnd, 'striker');

      // Set new batter
      final state2 = ScoringEngine.setNewBatter(state1, 'p_batter_3');
      expect(state2.strikerId, 'p_batter_3');
      expect(state2.needsNewBatter, false);

      // 2. Run out: bowler does NOT get credit
      final runOut = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p_batter_3',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        wicket: const WicketEvent(
          type: WicketType.runOut,
          playerOutId: 'p_non_striker',
          fielderId: 'p_fielder_1',
          runOutCompletedRuns: 0,
        ),
        timestamp: now,
      );
      final state3 = ScoringEngine.apply(state2, runOut);
      expect(state3.wickets, 2);
      expect(state3.bowlingStats['p_bowler']!.wickets, 1); // Unchanged!
      expect(state3.battingStats['p_non_striker']!.isOut, true);
      expect(state3.needsNewBatter, true);
      expect(state3.dismissedBatterEnd, 'nonStriker');

      final state4 = ScoringEngine.setNewBatter(state3, 'p_batter_4');
      expect(state4.nonStrikerId, 'p_batter_4');
    });

    test('Caught with batsmen crossed toggle', () {
      final caughtCrossed = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        wicket: const WicketEvent(
          type: WicketType.caught,
          playerOutId: 'p_striker',
          fielderId: 'p_fielder',
          batsmenCrossed: true,
        ),
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, caughtCrossed);
      expect(state.wickets, 1);
      // Because crossed: non-striker crossed over to striker end
      expect(state.strikerId, 'p_non_striker');
      final afterNew = ScoringEngine.setNewBatter(state, 'p_batter_3');
      expect(afterNew.nonStrikerId, 'p_batter_3');
    });

    test('Wicket on a wide (stumped/run out on wide): 1 extra run + illegal delivery', () {
      final stumpedOnWide = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 0,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        extraType: ExtraType.wide,
        extraRuns: 1,
        wicket: const WicketEvent(
          type: WicketType.stumped,
          playerOutId: 'p_striker',
          fielderId: 'p_keeper',
        ),
        timestamp: now,
      );

      final state = ScoringEngine.apply(initialState, stumpedOnWide);
      expect(state.totalRuns, 1);
      expect(state.legalBallsBowled, 0); // Still 0 legal balls
      expect(state.wickets, 1);
      expect(state.bowlingStats['p_bowler']!.wickets, 1);
    });

    test('Wicket on 6th ball: requires new batter and new bowler, applies over-end rotation', () {
      ScoringState state = initialState;
      for (int i = 1; i <= 5; i++) {
        state = ScoringEngine.apply(
          state,
          BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: 0,
            ballNo: i,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: 'p_bowler',
            runsBat: 0,
            timestamp: now,
          ),
        );
      }

      // 6th ball: bowled
      state = ScoringEngine.apply(
        state,
        BallEvent(
          seq: 6,
          inningsNo: 1,
          overNo: 0,
          ballNo: 6,
          strikerId: state.strikerId,
          nonStrikerId: state.nonStrikerId,
          bowlerId: 'p_bowler',
          wicket: const WicketEvent(
            type: WicketType.bowled,
            playerOutId: 'p_striker',
          ),
          timestamp: now,
        ),
      );

      expect(state.needsNewBatter, true);
      expect(state.needsNewBowler, true);
      expect(state.oversDisplay, 1.0);

      // Assign new batter and new bowler
      state = ScoringEngine.setNewBatter(state, 'p_batter_3');
      state = ScoringEngine.setNewBowler(state, 'p_bowler_2');
      expect(state.bowlerId, 'p_bowler_2');
      expect(state.needsNewBatter, false);
      expect(state.needsNewBowler, false);
    });

    test('Consecutive Undo across over boundaries and wickets restores exact state', () {
      final ball1 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        runsBat: 1,
        timestamp: now,
      );
      final ball2 = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p_non_striker',
        nonStrikerId: 'p_striker',
        bowlerId: 'p_bowler',
        runsBat: 4,
        timestamp: now,
      );

      final state1 = ScoringEngine.apply(initialState, ball1);
      final state2 = ScoringEngine.apply(state1, ball2);
      expect(state2.totalRuns, 5);

      // Undo ball 2
      final undone1 = ScoringEngine.undo(
        initialState: initialState,
        allBalls: [ball1, ball2],
      );
      expect(undone1.totalRuns, 1);
      expect(undone1.strikerId, 'p_non_striker');

      // Undo ball 1
      final undone2 = ScoringEngine.undo(
        initialState: initialState,
        allBalls: [ball1],
      );
      expect(undone2.totalRuns, 0);
      expect(undone2.strikerId, 'p_striker');
    });

    test('Refold from saved balls produces identical state (Resume)', () {
      final balls = [
        BallEvent(
          seq: 1,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_striker',
          nonStrikerId: 'p_non_striker',
          bowlerId: 'p_bowler',
          runsBat: 1,
          timestamp: now,
        ),
        BallEvent(
          seq: 2,
          inningsNo: 1,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p_non_striker',
          nonStrikerId: 'p_striker',
          bowlerId: 'p_bowler',
          extraType: ExtraType.wide,
          extraRuns: 1,
          timestamp: now,
        ),
        BallEvent(
          seq: 3,
          inningsNo: 1,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p_non_striker',
          nonStrikerId: 'p_striker',
          bowlerId: 'p_bowler',
          runsBat: 6,
          timestamp: now,
        ),
      ];

      ScoringState stepwise = initialState;
      for (final b in balls) {
        stepwise = ScoringEngine.apply(stepwise, b);
      }

      final folded = ScoringEngine.fold(
        initialState: initialState,
        balls: balls,
      );

      expect(folded.totalRuns, stepwise.totalRuns);
      expect(folded.legalBallsBowled, stepwise.legalBallsBowled);
      expect(folded.strikerId, stepwise.strikerId);
      expect(folded.nonStrikerId, stepwise.nonStrikerId);
      expect(folded.bowlerId, stepwise.bowlerId);
    });

    test('Innings end by All Out and transition to 2nd innings with target calculation', () {
      final smallMatch = ScoringEngine.createInitialState(
        matchId: 'm1',
        inningsNo: 1,
        battingTeamId: 'team_A',
        bowlingTeamId: 'team_B',
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        maxOvers: 20,
        maxWickets: 2, // 2 wickets = all out
      );

      // Wicket 1
      final s1 = ScoringEngine.apply(
        smallMatch,
        BallEvent(
          seq: 1,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p1',
          nonStrikerId: 'p2',
          bowlerId: 'b1',
          runsBat: 10,
          wicket: const WicketEvent(type: WicketType.bowled, playerOutId: 'p1'),
          timestamp: now,
        ),
      );
      final s2 = ScoringEngine.setNewBatter(s1, 'p3');

      // Wicket 2 -> All out!
      final s3 = ScoringEngine.apply(
        s2,
        BallEvent(
          seq: 2,
          inningsNo: 1,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p3',
          nonStrikerId: 'p2',
          bowlerId: 'b1',
          runsBat: 5,
          wicket: const WicketEvent(type: WicketType.bowled, playerOutId: 'p3'),
          timestamp: now,
        ),
      );

      expect(s3.wickets, 2);
      expect(s3.totalRuns, 15);
      expect(s3.phase, MatchPhase.inningsBreak);

      // Start 2nd innings
      final inn2 = ScoringEngine.startSecondInnings(
        firstInningsState: s3,
        newBattingTeamId: 'team_B',
        newBowlingTeamId: 'team_A',
        strikerId: 'b_striker',
        nonStrikerId: 'b_non',
        bowlerId: 'a_bowler',
      );
      expect(inn2.inningsNo, 2);
      expect(inn2.target, 16); // 15 + 1
      expect(inn2.runsNeeded, 16);
      expect(inn2.ballsRemaining, 120);
    });

    test('2nd innings target chased: win by wickets', () {
      final inn2 = ScoringEngine.createInitialState(
        matchId: 'm1',
        inningsNo: 2,
        battingTeamId: 'team_B',
        bowlingTeamId: 'team_A',
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        maxOvers: 2,
        maxWickets: 10,
        target: 10,
      );

      // Hit a six
      final s1 = ScoringEngine.apply(
        inn2,
        BallEvent(
          seq: 1,
          inningsNo: 2,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p1',
          nonStrikerId: 'p2',
          bowlerId: 'b1',
          runsBat: 6,
          timestamp: now,
        ),
      );
      expect(s1.phase, MatchPhase.live);
      expect(s1.runsNeeded, 4);

      // Hit another six -> Target chased!
      final s2 = ScoringEngine.apply(
        s1,
        BallEvent(
          seq: 2,
          inningsNo: 2,
          overNo: 0,
          ballNo: 2,
          strikerId: 'p1',
          nonStrikerId: 'p2',
          bowlerId: 'b1',
          runsBat: 6,
          timestamp: now,
        ),
      );
      expect(s2.phase, MatchPhase.completed);
      expect(s2.totalRuns, 12);
      expect(s2.matchResult, contains('won by 10 wickets'));
    });

    test('2nd innings overs complete: match tied', () {
      final inn2 = ScoringEngine.createInitialState(
        matchId: 'm1',
        inningsNo: 2,
        battingTeamId: 'team_B',
        bowlingTeamId: 'team_A',
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        maxOvers: 1,
        maxWickets: 10,
        target: 7, // Need 7, if score reaches 6 (target - 1) on last ball = TIE
      );

      ScoringState s = inn2;
      for (int i = 1; i <= 6; i++) {
        s = ScoringEngine.apply(
          s,
          BallEvent(
            seq: i,
            inningsNo: 2,
            overNo: 0,
            ballNo: i,
            strikerId: s.strikerId,
            nonStrikerId: s.nonStrikerId,
            bowlerId: 'b1',
            runsBat: 1,
            timestamp: now,
          ),
        );
      }
      expect(s.legalBallsBowled, 6);
      expect(s.totalRuns, 6);
      expect(s.phase, MatchPhase.completed);
      expect(s.matchResult, 'Match tied');
    });

    test('Property test: 1000 random deliveries fold equivalence and invariants', () {
      final rng = Random(1337);
      int nextBatterNum = 3;
      int nextBowlerNum = 2;

      ScoringState state = ScoringEngine.createInitialState(
        matchId: 'prop_match',
        inningsNo: 1,
        battingTeamId: 'team_A',
        bowlingTeamId: 'team_B',
        strikerId: 'batter_1',
        nonStrikerId: 'batter_2',
        bowlerId: 'bowler_1',
        maxOvers: 1000,
        maxWickets: 1000,
      );

      for (int i = 1; i <= 1000; i++) {
        if (state.needsNewBatter) {
          state = ScoringEngine.setNewBatter(state, 'batter_${nextBatterNum++}');
        }
        if (state.needsNewBowler) {
          final bowler = 'bowler_${nextBowlerNum++}';
          state = ScoringEngine.setNewBowler(state, bowler);
        }

        final choice = rng.nextInt(10);
        BallEvent delivery;
        final currentOver = state.completedOvers;
        final currentBallNo = state.ballsInCurrentOver + 1;

        if (choice < 4) {
          // Normal ball (0, 1, 2, 3, 4, 6)
          final runs = [0, 1, 2, 3, 4, 6][rng.nextInt(6)];
          delivery = BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: currentOver,
            ballNo: currentBallNo,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: state.bowlerId,
            runsBat: runs,
            timestamp: now.add(Duration(seconds: i * 20)),
          );
        } else if (choice == 4) {
          // Wide
          final extraRuns = 1 + (rng.nextBool() ? 0 : 1);
          delivery = BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: currentOver,
            ballNo: currentBallNo,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: state.bowlerId,
            extraType: ExtraType.wide,
            extraRuns: extraRuns,
            timestamp: now.add(Duration(seconds: i * 20)),
          );
        } else if (choice == 5) {
          // No ball
          final batRuns = rng.nextBool() ? 0 : 1;
          delivery = BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: currentOver,
            ballNo: currentBallNo,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: state.bowlerId,
            runsBat: batRuns,
            extraType: ExtraType.noBall,
            extraRuns: 1,
            timestamp: now.add(Duration(seconds: i * 20)),
          );
        } else if (choice == 6) {
          // Bye / Leg Bye
          final isBye = rng.nextBool();
          final extraRuns = 1 + rng.nextInt(4);
          delivery = BallEvent(
            seq: i,
            inningsNo: 1,
            overNo: currentOver,
            ballNo: currentBallNo,
            strikerId: state.strikerId,
            nonStrikerId: state.nonStrikerId,
            bowlerId: state.bowlerId,
            extraType: isBye ? ExtraType.bye : ExtraType.legBye,
            extraRuns: extraRuns,
            timestamp: now.add(Duration(seconds: i * 20)),
          );
        } else {
          // Wicket (unless free hit)
          if (state.isFreeHit) {
            delivery = BallEvent(
              seq: i,
              inningsNo: 1,
              overNo: currentOver,
              ballNo: currentBallNo,
              strikerId: state.strikerId,
              nonStrikerId: state.nonStrikerId,
              bowlerId: state.bowlerId,
              runsBat: 0,
              isFreeHit: true,
              timestamp: now.add(Duration(seconds: i * 20)),
            );
          } else {
            final wType = [WicketType.bowled, WicketType.caught, WicketType.lbw, WicketType.runOut][rng.nextInt(4)];
            delivery = BallEvent(
              seq: i,
              inningsNo: 1,
              overNo: currentOver,
              ballNo: currentBallNo,
              strikerId: state.strikerId,
              nonStrikerId: state.nonStrikerId,
              bowlerId: state.bowlerId,
              wicket: WicketEvent(
                type: wType,
                playerOutId: state.strikerId,
              ),
              timestamp: now.add(Duration(seconds: i * 20)),
            );
          }
        }

        state = ScoringEngine.apply(state, delivery);

        // Invariant 1: overs string never displays .6 (balls in current over is 0..5)
        expect(state.ballsInCurrentOver, inInclusiveRange(0, 5));
        expect(state.oversDisplay.toString().endsWith('.6'), false,
            reason: 'oversDisplay should never end with .6 at delivery $i');

        // Invariant 2: total runs == sum of all ball events
        int sumRuns = 0;
        for (final b in state.allBalls) {
          sumRuns += b.runsBat + b.extraRuns;
        }
        expect(state.totalRuns, sumRuns,
            reason: 'Total runs must match sum of deliveries at step $i');

        // Verify fold equivalence at intervals and at 1000
        if (i % 100 == 0 || i == 1000) {
          final startState = ScoringEngine.createInitialState(
            matchId: 'prop_match',
            inningsNo: 1,
            battingTeamId: 'team_A',
            bowlingTeamId: 'team_B',
            strikerId: 'batter_1',
            nonStrikerId: 'batter_2',
            bowlerId: 'bowler_1',
            maxOvers: 1000,
            maxWickets: 1000,
          );
          final replayed = ScoringEngine.fold(
            initialState: startState,
            balls: state.allBalls,
          );
          expect(state.totalRuns, replayed.totalRuns);
          expect(state.wickets, replayed.wickets);
          expect(state.legalBallsBowled, replayed.legalBallsBowled);
          expect(state.extras.total, replayed.extras.total);
        }
      }

      expect(state.allBalls.length, 1000);
    });

    test('Full serialization, getters, penalty extras, and lifecycle coverage', () {
      // 1. WicketEvent toMap / fromMap
      final w1 = WicketEvent(
        type: WicketType.hitWicket,
        playerOutId: 'p1',
        fielderId: 'f1',
        batsmenCrossed: true,
        runOutCompletedRuns: 1,
      );
      final wMap = w1.toMap();
      final wParsed = WicketEvent.fromMap(wMap);
      expect(wParsed.type, WicketType.hitWicket);
      expect(wParsed.playerOutId, 'p1');
      expect(wParsed.fielderId, 'f1');
      expect(wParsed.batsmenCrossed, true);
      expect(wParsed.runOutCompletedRuns, 1);

      // Default fallback for unknown wicket type
      final wFallback = WicketEvent.fromMap({'type': 'unknown_type'});
      expect(wFallback.type, WicketType.bowled);

      // 2. BallEvent getters and toMap / fromMap
      final ball1 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 4,
        extraType: ExtraType.wide,
        extraRuns: 1,
        wicket: w1,
        isFreeHit: true,
        commentary: 'Great shot',
        timestamp: now,
        eventType: 'ball',
        endReason: 'overs',
        target: 150,
        battingTeamId: 't1',
        bowlingTeamId: 't2',
      );
      expect(ball1.isWicket, true);
      expect(ball1.isBallDelivery, true);
      expect(ball1.isInningsStart, false);
      expect(ball1.isInningsEnd, false);
      expect(ball1.totalRuns, 5);

      final bMap = ball1.toMap();
      final bParsed = BallEvent.fromMap(bMap);
      expect(bParsed.seq, 1);
      expect(bParsed.strikerId, 'p1');
      expect(bParsed.extraType, ExtraType.wide);
      expect(bParsed.isFreeHit, true);
      expect(bParsed.commentary, 'Great shot');
      expect(bParsed.target, 150);

      // Null handling in BallEvent.fromMap
      final bNulls = BallEvent.fromMap({
        'timestamp': null,
        'extra_type': 'invalid_extra',
        'wicket': null,
      });
      expect(bNulls.extraType, ExtraType.none);
      expect(bNulls.wicket, isNull);

      // 3. FallOfWicket toMap / fromMap
      final fow = FallOfWicket(
        wicketNumber: 1,
        score: 45,
        overs: 4.2,
        playerOutId: 'p1',
      );
      final fowMap = fow.toMap();
      final fowParsed = FallOfWicket.fromMap(fowMap);
      expect(fowParsed.wicketNumber, 1);
      expect(fowParsed.score, 45);
      expect(fowParsed.overs, 4.2);
      expect(fowParsed.playerOutId, 'p1');

      // 4. BatterStats & BowlerStats getters
      final batter = BatterStats(playerId: 'p1', runs: 50, balls: 25);
      expect(batter.strikeRate, 200.0);
      final zeroBatter = BatterStats(playerId: 'p2');
      expect(zeroBatter.strikeRate, 0.0);

      final bowler = BowlerStats(playerId: 'b1', legalBalls: 15, runsConceded: 20);
      expect(bowler.completedOvers, 2);
      expect(bowler.remainingBalls, 3);
      expect(bowler.oversDisplay, 2.3);
      expect(bowler.economy, 8.0);
      final zeroBowler = BowlerStats(playerId: 'b2');
      expect(zeroBowler.economy, 0.0);

      // 5. InningsRecord getters
      final rec = InningsRecord(
        inningsNo: 1,
        battingTeamId: 't1',
        bowlingTeamId: 't2',
        totalRuns: 100,
        wickets: 4,
        legalBallsBowled: 75,
        totalDeliveries: 80,
        extras: const ExtrasSummary(),
        battingStats: const {},
        bowlingStats: const {},
        fallOfWickets: const [],
      );
      expect(rec.completedOvers, 12);
      expect(rec.ballsInCurrentOver, 3);
      expect(rec.oversDisplay, 12.3);
      expect(rec.currentRunRate, 8.0);

      final zeroRec = InningsRecord(
        inningsNo: 1,
        battingTeamId: 't1',
        bowlingTeamId: 't2',
        totalRuns: 0,
        wickets: 0,
        legalBallsBowled: 0,
        totalDeliveries: 0,
        extras: const ExtrasSummary(),
        battingStats: const {},
        bowlingStats: const {},
        fallOfWickets: const [],
      );
      expect(zeroRec.currentRunRate, 0.0);

      // 6. ScoringState requiredRunRate
      final chaseState = ScoringState(
        matchId: 'm1',
        inningsNo: 2,
        battingTeamId: 't2',
        bowlingTeamId: 't1',
        totalRuns: 50,
        wickets: 2,
        legalBallsBowled: 30,
        totalDeliveries: 30,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        target: 100,
        maxOvers: 10,
        maxWickets: 10,
      );
      expect(chaseState.requiredRunRate, (50 / 30) * 6.0);

      final finishedChaseState = chaseState.copyWith(legalBallsBowled: 60);
      expect(finishedChaseState.requiredRunRate, isNull);

      // 7. ScoringEngine.fold with newBatterId and newBowlerId
      final foldState = ScoringEngine.fold(
        initialState: initialState,
        balls: [
          BallEvent(
            seq: 1,
            inningsNo: 1,
            overNo: 0,
            ballNo: 1,
            strikerId: 'p_striker',
            nonStrikerId: 'p_non_striker',
            bowlerId: 'p_bowler',
            wicket: WicketEvent(type: WicketType.bowled, playerOutId: 'p_striker'),
            timestamp: now,
          ),
        ],
        newBatterId: 'new_batter_x',
      );
      expect(foldState.strikerId, 'new_batter_x');

      // 8. Lifecycle events: innings_end for innings 1 and 2
      final innEnd1 = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        eventType: 'innings_end',
        timestamp: now,
      );
      final stateAfterEnd1 = ScoringEngine.apply(initialState, innEnd1);
      expect(stateAfterEnd1.phase, MatchPhase.inningsBreak);
      expect(stateAfterEnd1.firstInningsRecord, isNotNull);

      final stateInn2 = initialState.copyWith(inningsNo: 2);
      final innEnd2 = BallEvent(
        seq: 3,
        inningsNo: 2,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        eventType: 'innings_end',
        timestamp: now,
      );
      final stateAfterEnd2 = ScoringEngine.apply(stateInn2, innEnd2);
      expect(stateAfterEnd2.phase, MatchPhase.completed);

      // 9. Lifecycle event: innings_start for innings 2 and fallback
      final innStart2 = BallEvent(
        seq: 4,
        inningsNo: 2,
        overNo: 0,
        ballNo: 1,
        strikerId: 'chase_p1',
        nonStrikerId: 'chase_p2',
        bowlerId: 'chase_b1',
        eventType: 'innings_start',
        timestamp: now,
        target: 120,
      );
      final stateAfterStart2 = ScoringEngine.apply(stateAfterEnd1, innStart2);
      expect(stateAfterStart2.inningsNo, 2);
      expect(stateAfterStart2.target, 120);
      expect(stateAfterStart2.strikerId, 'chase_p1');

      final innStartOther = BallEvent(
        seq: 5,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        eventType: 'innings_start',
        timestamp: now,
      );
      final stateAfterStartOther = ScoringEngine.apply(initialState, innStartOther);
      expect(stateAfterStartOther.allBalls.length, 1);

      // 10. ExtraType.penalty
      final penaltyBall = BallEvent(
        seq: 6,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p_striker',
        nonStrikerId: 'p_non_striker',
        bowlerId: 'p_bowler',
        extraType: ExtraType.penalty,
        extraRuns: 5,
        timestamp: now,
      );
      final penaltyState = ScoringEngine.apply(initialState, penaltyBall);
      expect(penaltyState.extras.penalty, 5);
      expect(penaltyState.totalRuns, 5);

      // 11. hitWicket and retiredHurt descriptions
      final hitWicketState = ScoringEngine.apply(
        initialState,
        BallEvent(
          seq: 7,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_striker',
          nonStrikerId: 'p_non_striker',
          bowlerId: 'p_bowler',
          wicket: WicketEvent(type: WicketType.hitWicket, playerOutId: 'p_striker'),
          timestamp: now,
        ),
      );
      expect(hitWicketState.battingStats['p_striker']!.howOut, 'hit wicket b p_bowler');

      final retiredHurtState = ScoringEngine.apply(
        initialState,
        BallEvent(
          seq: 8,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_striker',
          nonStrikerId: 'p_non_striker',
          bowlerId: 'p_bowler',
          wicket: WicketEvent(type: WicketType.retiredHurt, playerOutId: 'p_striker'),
          timestamp: now,
        ),
      );
      expect(retiredHurtState.battingStats['p_striker']!.howOut, 'retired hurt');

      // 12. startSecondInnings fallback without prior firstInningsRecord
      final s2 = ScoringEngine.startSecondInnings(
        firstInningsState: initialState,
        newBattingTeamId: 'team_B',
        newBowlingTeamId: 'team_A',
        strikerId: 'b_striker',
        nonStrikerId: 'b_non_striker',
        bowlerId: 'a_bowler',
      );
      expect(s2.inningsNo, 2);
      expect(s2.target, 1);
      expect(s2.strikerId, 'b_striker');

      // 13. Win by runs with bowlingTeamName set
      final inn2RunsWin = ScoringEngine.createInitialState(
        matchId: 'm_win',
        inningsNo: 2,
        battingTeamId: 't2',
        bowlingTeamId: 't1',
        battingTeamName: 'Chasers',
        bowlingTeamName: 'Defenders',
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        maxOvers: 1,
        maxWickets: 10,
        target: 50,
      );
      ScoringState finalRunsState = inn2RunsWin;
      for (int i = 1; i <= 6; i++) {
        finalRunsState = ScoringEngine.apply(
          finalRunsState,
          BallEvent(
            seq: i,
            inningsNo: 2,
            overNo: 0,
            ballNo: i,
            strikerId: 'p1',
            nonStrikerId: 'p2',
            bowlerId: 'b1',
            runsBat: 0,
            timestamp: now,
          ),
        );
      }
      expect(finalRunsState.phase, MatchPhase.completed);
      expect(finalRunsState.matchResult, contains('Defenders won by 49 runs'));

      // 14. ScoringEngine.fold with newBowlerId when needsNewBowler is true
      final sixBalls = List.generate(
        6,
        (i) => BallEvent(
          seq: i + 1,
          inningsNo: 1,
          overNo: 0,
          ballNo: i + 1,
          strikerId: 'p_striker',
          nonStrikerId: 'p_non_striker',
          bowlerId: 'p_bowler',
          runsBat: 0,
          timestamp: now,
        ),
      );
      final foldWithBowler = ScoringEngine.fold(
        initialState: initialState,
        balls: sixBalls,
        newBowlerId: 'new_bowler_y',
      );
      expect(foldWithBowler.bowlerId, 'new_bowler_y');

      // 15. innings_start for 2nd innings without prior firstInningsRecord
      final noPriorRecordInn1 = initialState;
      final innStartNoPrior = BallEvent(
        seq: 1,
        inningsNo: 2,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        eventType: 'innings_start',
        timestamp: now,
      );
      final stateFromNoPrior = ScoringEngine.apply(noPriorRecordInn1, innStartNoPrior);
      expect(stateFromNoPrior.firstInningsRecord, isNotNull);

      // 16. Batter out who wasn't yet in battingStats (e.g. non-striker run out before batting)
      final outUnseenBatterState = ScoringEngine.apply(
        initialState,
        BallEvent(
          seq: 1,
          inningsNo: 1,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p_striker',
          nonStrikerId: 'p_non_striker',
          bowlerId: 'p_bowler',
          wicket: WicketEvent(
            type: WicketType.runOut,
            playerOutId: 'unseen_batter_z',
          ),
          timestamp: now,
        ),
      );
      expect(outUnseenBatterState.battingStats.containsKey('unseen_batter_z'), true);

      // 17. Chasing team wins by wickets with battingTeamName set
      final chaseWithBattingName = ScoringEngine.createInitialState(
        matchId: 'm_chase',
        inningsNo: 2,
        battingTeamId: 't2',
        bowlingTeamId: 't1',
        battingTeamName: 'Royal Strikers',
        bowlingTeamName: 'Super Bowlers',
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        maxOvers: 1,
        maxWickets: 10,
        target: 4,
      );
      final chaseWonState = ScoringEngine.apply(
        chaseWithBattingName,
        BallEvent(
          seq: 1,
          inningsNo: 2,
          overNo: 0,
          ballNo: 1,
          strikerId: 'p1',
          nonStrikerId: 'p2',
          bowlerId: 'b1',
          runsBat: 4,
          timestamp: now,
        ),
      );
      expect(chaseWonState.phase, MatchPhase.completed);
      expect(chaseWonState.matchResult, contains('Royal Strikers won by 10 wickets'));
    });
  });
}
