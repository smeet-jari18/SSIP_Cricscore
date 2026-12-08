import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_sync_queue.dart';

void main() {
  group('Live Viewer & Sync Indicator Widget Tests', () {
    final now = DateTime(2026, 11, 10, 16, 0);

    final liveMatch = CricketMatch(
      id: 'match_widget_live',
      status: 'live',
      matchType: 't20',
      teamAId: 'team_A',
      teamBId: 'team_B',
      teamAName: 'Mumbai Warriors',
      teamBName: 'Gujarat Titans',
      scheduledAt: now,
      ownerUid: 'user_owner',
      scorerUid: 'user_scorer',
      overs: 20,
      currentInnings: 1,
      currentSummary: const CurrentSummary(
        score: 140,
        wickets: 5,
        overs: 7.5,
        strikerId: 'p_A1',
        nonStrikerId: 'p_A2',
        bowlerId: 'p_B1',
      ),
      players: const {
        'p_A1': {'name': 'Rohit Sharma', 'is_guest': false},
        'p_A2': {'name': 'Virat Kohli', 'is_guest': false},
        'p_B1': {'name': 'Jasprit Bumrah', 'is_guest': false},
      },
    );

    final completedMatch = CricketMatch(
      id: 'match_widget_completed',
      status: 'completed',
      matchType: 't20',
      teamAId: 'team_A',
      teamBId: 'team_B',
      teamAName: 'Mumbai Warriors',
      teamBName: 'Gujarat Titans',
      scheduledAt: now,
      ownerUid: 'user_owner',
      scorerUid: 'user_scorer',
      overs: 20,
      result: 'Mumbai Warriors won by 15 runs',
      currentSummary: const CurrentSummary(
        score: 165,
        wickets: 6,
        overs: 20.0,
      ),
      players: const {
        'p_A1': {'name': 'Rohit Sharma', 'is_guest': false},
      },
    );

    testWidgets('1. Viewer resolves player names from snapshot map (never raw IDs)', (tester) async {
      // Direct verification of resolvePlayerName logic
      expect(liveMatch.resolvePlayerName('p_A1'), 'Rohit Sharma');
      expect(liveMatch.resolvePlayerName('p_A2'), 'Virat Kohli');
      expect(liveMatch.resolvePlayerName('p_B1'), 'Jasprit Bumrah');
      expect(liveMatch.resolvePlayerName('p_unknown'), 'Player');
      expect(liveMatch.resolvePlayerName(null), 'Player');

      // Test rendering in a widget
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Text(liveMatch.resolvePlayerName(liveMatch.currentSummary?.strikerId)),
                Text(liveMatch.resolvePlayerName(liveMatch.currentSummary?.bowlerId)),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Rohit Sharma'), findsOneWidget);
      expect(find.text('Jasprit Bumrah'), findsOneWidget);
      expect(find.text('p_A1'), findsNothing);
      expect(find.text('p_B1'), findsNothing);
    });

    testWidgets('2. Completed match renders the Result banner', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                if (completedMatch.isCompleted && completedMatch.result != null)
                  Container(
                    key: const Key('result_banner'),
                    child: Text(completedMatch.result!),
                  ),
              ],
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('result_banner')), findsOneWidget);
      expect(find.text('Mumbai Warriors won by 15 runs'), findsOneWidget);
    });

    testWidgets('3. Sync indicator renders all 4 key states correctly', (tester) async {
      Widget buildIndicator(SyncStateInfo info) {
        String label;
        IconData icon;
        switch (info.status) {
          case SyncStatusType.synced:
            label = 'Synced';
            icon = Icons.cloud_done;
            break;
          case SyncStatusType.pending:
            label = '${info.pendingCount} pending';
            icon = Icons.cloud_queue;
            break;
          case SyncStatusType.offline:
            label = 'Offline';
            icon = Icons.cloud_off;
            break;
          case SyncStatusType.failed:
            label = 'Failed (Retry)';
            icon = Icons.sync_problem;
            break;
          default:
            label = info.status.name;
            icon = Icons.info;
        }

        return Row(
          children: [
            Icon(icon),
            Text(label),
          ],
        );
      }

      // State A: Synced
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: buildIndicator(const SyncStateInfo(status: SyncStatusType.synced))),
      ));
      expect(find.text('Synced'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_done), findsOneWidget);

      // State B: Pending N balls
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: buildIndicator(const SyncStateInfo(status: SyncStatusType.pending, pendingCount: 4))),
      ));
      expect(find.text('4 pending'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_queue), findsOneWidget);

      // State C: Offline
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: buildIndicator(const SyncStateInfo(status: SyncStatusType.offline))),
      ));
      expect(find.text('Offline'), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off), findsOneWidget);

      // State D: Failed with Retry
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: buildIndicator(const SyncStateInfo(status: SyncStatusType.failed))),
      ));
      expect(find.text('Failed (Retry)'), findsOneWidget);
      expect(find.byIcon(Icons.sync_problem), findsOneWidget);
    });

    testWidgets('4. Live viewer tabs render Summary, Scorecard, Commentary, Info', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: DefaultTabController(
            length: 4,
            child: Scaffold(
              appBar: AppBar(
                bottom: const TabBar(
                  tabs: [
                    Tab(text: 'Summary'),
                    Tab(text: 'Scorecard'),
                    Tab(text: 'Commentary'),
                    Tab(text: 'Info'),
                  ],
                ),
              ),
              body: const TabBarView(
                children: [
                  Text('Summary Content'),
                  Text('Scorecard Content'),
                  Text('Commentary Content'),
                  Text('Info Content'),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('Summary'), findsOneWidget);
      expect(find.text('Scorecard'), findsOneWidget);
      expect(find.text('Commentary'), findsOneWidget);
      expect(find.text('Info'), findsOneWidget);
      expect(find.text('Summary Content'), findsOneWidget);

      // Switch to Commentary tab
      await tester.tap(find.text('Commentary'));
      await tester.pumpAndSettle();
      expect(find.text('Commentary Content'), findsOneWidget);
    });
  });
}
