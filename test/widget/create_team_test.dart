import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/teams/presentation/create_team_screen.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';

void main() {
  Widget createWidget() {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const CreateTeamScreen(),
      ),
    );
  }

  group('CreateTeamScreen Validation', () {
    testWidgets('Renders form with team name and city fields', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      expect(find.text('Create Team'), findsOneWidget);
      expect(find.text('Team name'), findsOneWidget);
      expect(find.text('City'), findsNWidgets(2));
      expect(find.text('Create team'), findsOneWidget);
    });

    testWidgets('Shows validation error when team name is empty',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      // Tap Create team button without filling form
      final createButton = find.text('Create team');
      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Team name must be at least 2 characters'),
        findsOneWidget,
      );
    });

    testWidgets('Shows validation error when city is empty',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      // Fill in team name but leave city empty
      final nameField = find.widgetWithText(TextFormField, 'Team name');
      await tester.enterText(nameField, 'Royal Strikers');

      final createButton = find.text('Create team');
      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a city'), findsOneWidget);
    });

    testWidgets('Shows validation error when team name is too short',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      final nameField = find.widgetWithText(TextFormField, 'Team name');
      await tester.enterText(nameField, 'A');

      final cityField = find.byType(TextFormField).at(1);
      await tester.enterText(cityField, 'Mumbai');

      final createButton = find.text('Create team');
      await tester.ensureVisible(createButton);
      await tester.tap(createButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Team name must be at least 2 characters'),
        findsOneWidget,
      );
    });

    testWidgets('Shows preview card with live text', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      expect(find.text('PREVIEW'), findsOneWidget);
      expect(find.text('Your team name'), findsOneWidget);

      final nameField = find.widgetWithText(TextFormField, 'Team name');
      await tester.enterText(nameField, 'Tigers');
      await tester.pump();

      expect(find.text('Tigers'), findsWidgets);
    });

    testWidgets('Shows logo placeholder text', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      expect(find.text('Team logo (coming soon)'), findsOneWidget);
    });
  });
}
