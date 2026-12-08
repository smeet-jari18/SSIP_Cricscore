import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';
import 'package:cricscore_flutter/features/teams/presentation/join_team_screen.dart';

void main() {
  Widget createWidget({String? initialCode}) {
    return ProviderScope(
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: JoinTeamScreen(initialCode: initialCode),
      ),
    );
  }

  group('JoinTeamScreen Widget Tests', () {
    testWidgets('Renders all 3 tabs: Scan QR, Enter code, Browse teams',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      expect(find.text('Join a Team'), findsOneWidget);
      expect(find.text('Scan QR'), findsOneWidget);
      expect(find.text('Enter code'), findsOneWidget);
      expect(find.text('Browse teams'), findsOneWidget);
    });

    testWidgets('Can switch to Enter code tab and displays code input',
        (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      // Tap 'Enter code' tab
      await tester.tap(find.text('Enter code'));
      await tester.pumpAndSettle();

      expect(find.text('Enter 6-character Invite Code'), findsOneWidget);
      expect(find.text('Look up team'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('Entering invite code updates TextField', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      await tester.tap(find.text('Enter code'));
      await tester.pumpAndSettle();

      final codeField = find.byType(TextField);
      await tester.enterText(codeField, '7K3M9Q');
      await tester.pump();

      expect(find.text('7K3M9Q'), findsOneWidget);
    });

    testWidgets('Can switch to Browse teams tab', (tester) async {
      await tester.pumpWidget(createWidget());
      await tester.pump();

      await tester.tap(find.text('Browse teams'));
      await tester.pumpAndSettle();

      expect(find.text('Search teams by name or city…'), findsOneWidget);
    });

    testWidgets('Passing initialCode selects Enter code tab', (tester) async {
      await tester.pumpWidget(createWidget(initialCode: '7K3M9Q'));
      await tester.pump();

      expect(find.text('Enter 6-character Invite Code'), findsOneWidget);
      expect(find.text('7K3M9Q'), findsWidgets);
    });
  });
}
