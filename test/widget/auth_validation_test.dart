import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_screen.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';

void main() {
  Widget createAuthWidget({AuthMode initialMode = AuthMode.login, Brightness brightness = Brightness.light}) {
    return ProviderScope(
      child: MaterialApp(
        theme: brightness == Brightness.dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: AuthScreen(initialMode: initialMode),
      ),
    );
  }

  group('AuthScreen Validation & Mode Widget Tests', () {
    testWidgets('Renders Login mode with Continue with Google and fields', (tester) async {
      await tester.pumpWidget(createAuthWidget());
      await tester.pump();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Sign in'), findsWidgets);
      expect(find.text('Forgot password?'), findsOneWidget);
      expect(find.text('Phone number (optional)'), findsNothing);
    });

    testWidgets('Triggers validation error when submitting empty fields on Login', (tester) async {
      await tester.pumpWidget(createAuthWidget());
      await tester.pump();

      final signInButton = find.widgetWithText(ElevatedButton, 'Sign in');
      await tester.ensureVisible(signInButton);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);
    });

    testWidgets('Validates invalid email format', (tester) async {
      await tester.pumpWidget(createAuthWidget());
      await tester.pump();

      final emailField = find.widgetWithText(TextFormField, 'Email');
      await tester.enterText(emailField, 'invalid-email');

      final signInButton = find.widgetWithText(ElevatedButton, 'Sign in');
      await tester.ensureVisible(signInButton);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(find.text('Please enter a valid email'), findsOneWidget);
    });

    testWidgets('Validates short password on Login (< 6 chars)', (tester) async {
      await tester.pumpWidget(createAuthWidget());
      await tester.pump();

      final emailField = find.widgetWithText(TextFormField, 'Email');
      await tester.enterText(emailField, 'player@example.com');

      final passwordField = find.widgetWithText(TextFormField, 'Password');
      await tester.enterText(passwordField, '123');

      final signInButton = find.widgetWithText(ElevatedButton, 'Sign in');
      await tester.ensureVisible(signInButton);
      await tester.tap(signInButton);
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 6 characters'), findsOneWidget);
    });

    testWidgets('Switches to Signup mode without phone field', (tester) async {
      await tester.pumpWidget(createAuthWidget());
      await tester.pump();

      final signUpLink = find.widgetWithText(TextButton, 'Sign up');
      await tester.ensureVisible(signUpLink);
      await tester.tap(signUpLink);
      await tester.pumpAndSettle();

      expect(find.text('Create your account'), findsOneWidget);
      expect(find.text('Full name'), findsOneWidget);
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.text('Confirm password'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Create account'), findsOneWidget);

      // Verify phone is not present on Signup
      expect(find.text('Phone number (optional)'), findsNothing);
      expect(find.text('Contact Phone'), findsNothing);
    });

    testWidgets('Validates Signup fields: name, 8 char password, and password confirmation', (tester) async {
      await tester.pumpWidget(createAuthWidget(initialMode: AuthMode.signup));
      await tester.pumpAndSettle();

      final createAccountBtn = find.widgetWithText(ElevatedButton, 'Create account');
      await tester.ensureVisible(createAccountBtn);
      await tester.tap(createAccountBtn);
      await tester.pumpAndSettle();

      expect(find.text('Please enter your name'), findsOneWidget);
      expect(find.text('Please enter your email'), findsOneWidget);
      expect(find.text('Please enter your password'), findsOneWidget);

      // Enter name, email, but short password (< 8 chars)
      final nameField = find.widgetWithText(TextFormField, 'Full name');
      final emailField = find.widgetWithText(TextFormField, 'Email');
      final passwordField = find.widgetWithText(TextFormField, 'Password');
      final confirmField = find.widgetWithText(TextFormField, 'Confirm password');

      await tester.enterText(nameField, 'Rohit Sharma');
      await tester.enterText(emailField, 'rohit@example.com');
      await tester.enterText(passwordField, 'pass12');
      await tester.pump();

      // Check strength hint displays Weak
      expect(find.text('Weak (min 8 characters)'), findsOneWidget);

      await tester.ensureVisible(createAccountBtn);
      await tester.tap(createAccountBtn);
      await tester.pumpAndSettle();

      expect(find.text('Password must be at least 8 characters'), findsOneWidget);

      // Enter valid 8-char password but mismatch confirm password
      await tester.enterText(passwordField, 'Rohit@2026!');
      await tester.enterText(confirmField, 'DifferentPass123');
      await tester.pumpAndSettle();

      // Strength hint should be Strong now
      expect(find.text('Strong password'), findsOneWidget);

      await tester.ensureVisible(createAccountBtn);
      await tester.tap(createAccountBtn);
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('Renders cleanly on 320dp width without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createAuthWidget(initialMode: AuthMode.login));
      await tester.pumpAndSettle();

      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Switches to Forgot password mode showing Reset password', (tester) async {
      await tester.pumpWidget(createAuthWidget());
      await tester.pump();

      final forgotLink = find.widgetWithText(TextButton, 'Forgot password?');
      await tester.ensureVisible(forgotLink);
      await tester.tap(forgotLink);
      await tester.pumpAndSettle();

      expect(find.text('Reset password'), findsOneWidget);
      expect(find.widgetWithText(ElevatedButton, 'Send reset link'), findsOneWidget);
      expect(find.text('Continue with Google'), findsNothing);
    });
  });
}
