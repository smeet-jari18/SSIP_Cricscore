import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';
import 'package:cricscore_flutter/features/matches/presentation/create_match_wizard_screen.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';

void main() {
  final sampleTeams = [
    Team(
      id: 'team_a',
      name: 'Mumbai Warriors',
      city: 'Mumbai',
      captainUid: 'user_1',
      adminUid: 'user_1',
      createdAt: DateTime.now(),
      memberCount: 11,
    ),
    Team(
      id: 'team_b',
      name: 'Delhi Challengers',
      city: 'Delhi',
      captainUid: 'user_2',
      adminUid: 'user_2',
      createdAt: DateTime.now(),
      memberCount: 11,
    ),
  ];

  Widget createWidget() {
    return ProviderScope(
      overrides: [
        allTeamsProvider.overrideWith((ref) => Stream.value(sampleTeams)),
        myTeamsProvider.overrideWith((ref) => Stream.value(sampleTeams)),
        matchSetupProvider.overrideWith(() => MatchSetupNotifier()),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const CreateMatchWizardScreen(),
      ),
    );
  }

  group('CreateMatchWizardScreen Widget Tests', () {
    testWidgets('Renders Step 1 format options and ball types', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      expect(find.text('New Match'), findsOneWidget);
      expect(find.text('Match format'), findsOneWidget);
      expect(find.text('T20'), findsOneWidget);
      expect(find.text('ODI'), findsOneWidget);
      expect(find.text('Practice'), findsOneWidget);
      expect(find.text('Tennis Ball'), findsOneWidget);
      expect(find.text('Leather Ball'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
    });

    testWidgets('Can select format and advance to Step 2', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      // Tap ODI format
      await tester.tap(find.text('ODI'));
      await tester.pumpAndSettle();

      // Tap Continue
      await tester.tap(find.text('Continue'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();

      // Should now be on Step 2
      expect(find.text('Select teams'), findsOneWidget);
      expect(find.text('TEAM A (HOME)'), findsOneWidget);
      expect(find.text('TEAM B (AWAY / OPPONENT)'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
    });

    testWidgets('Shows validation error in Step 2 when teams are not selected', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      // Advance to Step 2
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Select teams'), findsOneWidget);

      // Tap Continue without selecting teams
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Please select both Team A and Team B'), findsOneWidget);
    });

    testWidgets('Back button navigates from Step 2 to Step 1', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      // Advance to Step 2
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Select teams'), findsOneWidget);

      // Tap Back button
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();

      // Back to Step 1
      expect(find.text('Match format'), findsOneWidget);
    });

    testWidgets('Step 2 offers My teams and Quick team options, allows adding and removing players', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      // Advance to Step 2
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Both Team A and Team B should offer options
      expect(find.text('My teams / search'), findsNWidgets(2));
      expect(find.text('Quick team'), findsNWidgets(2));

      // Switch Team A to Quick team
      await tester.tap(find.byKey(const Key('team_a_mode_quick')));
      await tester.pumpAndSettle();

      // Quick team inputs should be visible for Team A
      expect(find.byKey(const Key('team_a_quick_name_field')), findsOneWidget);
      expect(find.byKey(const Key('team_a_quick_player_field')), findsOneWidget);
      expect(find.byKey(const Key('team_a_quick_add_player_button')), findsOneWidget);
      expect(find.text('Players: 0 / 15 (min 2)'), findsOneWidget);

      // Enter team name
      final nameField = find.byKey(const Key('team_a_quick_name_field'));
      await tester.ensureVisible(nameField);
      await tester.enterText(nameField, 'Super Strikers');
      await tester.pumpAndSettle();

      // Add player 1
      final playerField = find.byKey(const Key('team_a_quick_player_field'));
      final addButton = find.byKey(const Key('team_a_quick_add_player_button'));
      await tester.ensureVisible(playerField);
      await tester.enterText(playerField, 'Rohit Sharma');
      await tester.pumpAndSettle();
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      expect(find.text('Rohit Sharma'), findsOneWidget);
      expect(find.text('Players: 1 / 15 (min 2)'), findsOneWidget);

      // Add player 2
      await tester.ensureVisible(playerField);
      await tester.enterText(playerField, 'Virat Kohli');
      await tester.pumpAndSettle();
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      expect(find.text('Virat Kohli'), findsOneWidget);
      expect(find.text('Players: 2 / 15 (min 2)'), findsOneWidget);

      // Remove player 1
      final deleteIcons = find.byIcon(Icons.close);
      expect(deleteIcons, findsNWidgets(2));
      await tester.tap(deleteIcons.first);
      await tester.pumpAndSettle();

      expect(find.text('Rohit Sharma'), findsNothing);
      expect(find.text('Virat Kohli'), findsOneWidget);
      expect(find.text('Players: 1 / 15 (min 2)'), findsOneWidget);
    });

    testWidgets('Step 4 displays scorer clearly and watch-only notice', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(createWidget());
      await tester.pumpAndSettle();

      // Step 1 -> Step 2
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      // Select Team A from dropdown
      await tester.tap(find.byKey(const Key('team_a_select_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mumbai Warriors').last);
      await tester.pumpAndSettle();

      // Ensure Team B dropdown is visible before tapping
      await tester.ensureVisible(find.byKey(const Key('team_b_select_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('team_b_select_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delhi Challengers').last);
      await tester.pumpAndSettle();

      // Step 2 -> Step 3
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Ground & Schedule'), findsOneWidget);

      // Step 3 -> Step 4
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('Confirm & Assign Scorer'), findsOneWidget);

      // Verify scorer details and notice
      expect(find.text('Scorer: You'), findsOneWidget);
      expect(find.text('Only the scorer can score and everyone else can only watch.'), findsOneWidget);
      expect(find.text('Confirm & Select XI'), findsOneWidget);
    });
  });
}
