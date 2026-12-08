import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/ball_pill.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/scoring_keypad.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/extras_picker_sheet.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/new_bowler_sheet.dart';

void main() {
  group('Scoring UI Widget Tests', () {
    testWidgets('BallPill renders correct labels and visual styling', (tester) async {
      final dotBall = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 0,
        timestamp: DateTime.now(),
      );
      final fourBall = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 4,
        timestamp: DateTime.now(),
      );
      final wicketBall = BallEvent(
        seq: 3,
        inningsNo: 1,
        overNo: 0,
        ballNo: 3,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        wicket: const WicketEvent(type: WicketType.bowled, playerOutId: 'p1'),
        timestamp: DateTime.now(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                BallPill(ball: dotBall),
                BallPill(ball: fourBall),
                BallPill(ball: wicketBall),
              ],
            ),
          ),
        ),
      );

      expect(find.text('•'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('W'), findsOneWidget);
    });

    testWidgets('ScoringKeypad renders all buttons and responds to taps', (tester) async {
      int? tappedRuns;
      bool widePressed = false;
      bool wicketPressed = false;
      bool undoPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ScoringKeypad(
              onRunsPressed: (r) => tappedRuns = r,
              onWidePressed: () => widePressed = true,
              onNoBallPressed: () {},
              onByePressed: () {},
              onLegByePressed: () {},
              onWicketPressed: () => wicketPressed = true,
              onUndoPressed: () => undoPressed = true,
            ),
          ),
        ),
      );

      // Verify buttons exist
      expect(find.text('0'), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('6'), findsOneWidget);
      expect(find.text('Wide'), findsOneWidget);
      expect(find.text('No ball'), findsOneWidget);
      expect(find.text('Bye'), findsOneWidget);
      expect(find.text('Leg bye'), findsOneWidget);
      expect(find.text('Wicket'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);

      // Tap 4
      await tester.tap(find.text('4'));
      expect(tappedRuns, 4);

      // Tap Wide
      await tester.tap(find.text('Wide'));
      expect(widePressed, true);

      // Tap Wicket
      await tester.tap(find.text('Wicket'));
      expect(wicketPressed, true);

      // Tap Undo
      await tester.tap(find.text('Undo'));
      expect(undoPressed, true);
    });

    testWidgets('ExtrasPickerSheet wide options and selection', (tester) async {
      int? selectedBatRuns;
      int? selectedExtraRuns;
      ExtraType? selectedExtraType;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExtrasPickerSheet(
              extraType: ExtraType.wide,
              onSelected: ({required runsBat, required extraType, required extraRuns}) {
                selectedBatRuns = runsBat;
                selectedExtraType = extraType;
                selectedExtraRuns = extraRuns;
              },
            ),
          ),
        ),
      );

      expect(find.text('Wide (1 run)'), findsOneWidget);
      expect(find.text('Wide + 1 (2 runs)'), findsOneWidget);
      expect(find.text('Wide + 4 (5 runs)'), findsOneWidget);

      await tester.tap(find.text('Wide (1 run)'));
      expect(selectedExtraType, ExtraType.wide);
      expect(selectedExtraRuns, 1);
      expect(selectedBatRuns, 0);
    });

    testWidgets('ExtrasPickerSheet leg byes offers 1-4 and no 0', (tester) async {
      int? selectedExtraRuns;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExtrasPickerSheet(
              extraType: ExtraType.legBye,
              onSelected: ({required runsBat, required extraType, required extraRuns}) {
                selectedExtraRuns = extraRuns;
              },
            ),
          ),
        ),
      );

      expect(find.text('0 Leg Bye'), findsNothing);
      expect(find.text('1 Leg Bye'), findsOneWidget);
      expect(find.text('2 Leg Byes'), findsOneWidget);
      expect(find.text('3 Leg Byes'), findsOneWidget);
      expect(find.text('4 Leg Byes'), findsOneWidget);

      await tester.tap(find.text('2 Leg Byes'));
      expect(selectedExtraRuns, 2);
    });

    testWidgets('NewBowlerSheet disables previous over bowler', (tester) async {
      String? selectedBowler;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NewBowlerSheet(
              previousBowlerId: 'bowler_A',
              fieldingSquad: const ['bowler_A', 'bowler_B', 'bowler_C'],
              playerNames: const {
                'bowler_A': 'Jasprit Bumrah',
                'bowler_B': 'Mohammed Shami',
                'bowler_C': 'Kuldeep Yadav',
              },
              onBowlerSelected: (b) => selectedBowler = b,
            ),
          ),
        ),
      );

      expect(find.text('Jasprit Bumrah'), findsOneWidget);
      expect(find.text('Just bowled previous over'), findsOneWidget);
      expect(find.text('Mohammed Shami'), findsOneWidget);

      // Tapping previous bowler does nothing (disabled)
      await tester.tap(find.text('Jasprit Bumrah'));
      expect(selectedBowler, null);

      // Tapping new bowler selects Shami
      await tester.tap(find.text('Mohammed Shami'));
      expect(selectedBowler, 'bowler_B');
    });
  });
}
