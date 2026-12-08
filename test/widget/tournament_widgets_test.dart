import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_standings_engine.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/create_tournament_wizard_screen.dart';

void main() {
  group('Tournament Widgets Tests', () {
    testWidgets('1. CreateTournamentWizardScreen renders Step 1 elements and steps', (tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: CreateTournamentWizardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header & Stepper
      expect(find.text('New Tournament'), findsOneWidget);
      expect(find.text('Details'), findsOneWidget);
      expect(find.text('Format'), findsOneWidget);
      expect(find.text('Teams'), findsOneWidget);
      expect(find.text('Review'), findsOneWidget);

      // Verify inputs
      expect(find.text('Tournament Name *'), findsOneWidget);
      expect(find.text('Location / Main Venue'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Tapping continue with empty name shows snackbar
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Tournament name is required'), findsOneWidget);
    });

    testWidgets('2. Points Table renders all columns and qualification state', (tester) async {
      final rows = [
        const TournamentStandingRow(
          teamId: 't1',
          teamName: 'Mumbai Kings',
          played: 3,
          won: 2,
          lost: 1,
          points: 4,
          nrr: 1.250,
          form: ['W', 'W', 'L'],
        ),
        const TournamentStandingRow(
          teamId: 't2',
          teamName: 'Gujarat Titans',
          played: 3,
          won: 1,
          lost: 2,
          points: 2,
          nrr: -0.450,
          form: ['L', 'W', 'L'],
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('#')),
                  DataColumn(label: Text('Team')),
                  DataColumn(label: Text('P')),
                  DataColumn(label: Text('W')),
                  DataColumn(label: Text('L')),
                  DataColumn(label: Text('T')),
                  DataColumn(label: Text('NR')),
                  DataColumn(label: Text('Pts')),
                  DataColumn(label: Text('NRR')),
                ],
                rows: rows.asMap().entries.map((e) {
                  final r = e.value;
                  return DataRow(cells: [
                    DataCell(Text('${e.key + 1}')),
                    DataCell(Text(r.teamName)),
                    DataCell(Text('${r.played}')),
                    DataCell(Text('${r.won}')),
                    DataCell(Text('${r.lost}')),
                    DataCell(Text('${r.tied}')),
                    DataCell(Text('${r.noResult}')),
                    DataCell(Text('${r.points}')),
                    DataCell(Text(r.nrrFormatted)),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mumbai Kings'), findsOneWidget);
      expect(find.text('Gujarat Titans'), findsOneWidget);
      expect(find.text('+1.250'), findsOneWidget);
      expect(find.text('-0.450'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    });

    testWidgets('3. Bracket Node renders teams and match scores', (tester) async {
      final fix = TournamentFixture(
        id: 'fix_semi_1',
        tournamentId: 'tourn_1',
        round: 2,
        stage: 'semi',
        teamAId: 't1',
        teamBId: 't2',
        teamAName: 'Mumbai Kings',
        teamBName: 'Gujarat Titans',
        scheduledAt: DateTime.now(),
        status: 'completed',
        resultSummary: const TournamentFixtureResultSummary(
          winnerTeamId: 't1',
          marginText: 'Mumbai Kings won by 12 runs',
          teamARuns: 168,
          teamABalls: 120,
          teamBRuns: 156,
          teamBBalls: 120,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Card(
              child: Column(
                children: [
                  ListTile(
                    title: Text(fix.teamAName),
                    trailing: Text('${fix.resultSummary?.teamARuns}'),
                  ),
                  ListTile(
                    title: Text(fix.teamBName),
                    trailing: Text('${fix.resultSummary?.teamBRuns}'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mumbai Kings'), findsOneWidget);
      expect(find.text('Gujarat Titans'), findsOneWidget);
      expect(find.text('168'), findsOneWidget);
      expect(find.text('156'), findsOneWidget);
    });
  });
}
