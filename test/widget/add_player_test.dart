import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/presentation/add_player_screen.dart';

void main() {
  const testTeam = Team(
    id: 'team_test_1',
    name: 'Chennai Super Kings',
    city: 'Chennai',
    captainUid: 'admin_1',
    adminUid: 'admin_1',
    memberCount: 5,
  );

  Widget createWidget() {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const AddPlayerScreen(team: testTeam),
      ),
    );
  }

  group('AddPlayerScreen Widget Tests', () {
    testWidgets('Renders all 3 tabs: Player ID, Scan QR, Search Name',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      expect(find.text('Add Player to Squad'), findsOneWidget);
      expect(find.text('Player ID'), findsOneWidget);
      expect(find.text('Scan QR'), findsOneWidget);
      expect(find.text('Search Name'), findsOneWidget);
    });

    testWidgets('Renders Player ID input field and Find Player button',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      expect(find.text('Enter Player ID'), findsOneWidget);
      expect(find.text('Find Player'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('Typing Player ID updates input text', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      final idField = find.byType(TextField);
      await tester.enterText(idField, 'CS-7K3M9Q');
      await tester.pump();

      expect(find.text('CS-7K3M9Q'), findsOneWidget);
    });

    testWidgets('Can switch to Search Name tab and input query', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      await tester.tap(find.text('Search Name'));
      await tester.pumpAndSettle();

      expect(find.text('Search player by name…'), findsOneWidget);
      expect(find.text('Type a player’s name to search'), findsOneWidget);
    });
  });
}
