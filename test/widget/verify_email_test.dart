import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cricscore_flutter/features/auth/presentation/verify_email_screen.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/auth/repositories/auth_repository.dart';
import 'package:cricscore_flutter/core/theme/app_theme.dart';

class FakeAuthRepository extends AuthRepository {
  bool emailVerifiedState = false;
  int resendCallCount = 0;
  int reloadCallCount = 0;

  @override
  bool get isEmailVerified => emailVerifiedState;

  @override
  Future<void> sendEmailVerification() async {
    resendCallCount++;
  }

  @override
  Future<void> reloadCurrentUser() async {
    reloadCallCount++;
  }

  @override
  Stream<User?> get authStateChanges => Stream.value(null);

  @override
  User? get currentUser => null;
}

void main() {
  Widget createVerifyEmailWidget({FakeAuthRepository? repo}) {
    final fakeRepo = repo ?? FakeAuthRepository();
    return ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(fakeRepo),
        authStateProvider.overrideWith((ref) => Stream.value(null)),
      ],
      child: MaterialApp(
        theme: AppTheme.lightTheme,
        home: const VerifyEmailScreen(),
      ),
    );
  }

  group('VerifyEmailScreen Widget & Cooldown Tests', () {
    testWidgets('Renders all required elements: title, email, buttons', (tester) async {
      await tester.pumpWidget(createVerifyEmailWidget());
      await tester.pump();

      expect(find.text('Verify your email'), findsOneWidget);
      expect(find.text("I've verified"), findsOneWidget);
      expect(find.text('Resend email'), findsOneWidget);
      expect(find.text('Use a different email / Sign out'), findsOneWidget);
    });

    testWidgets('Starts 60s cooldown on Resend email tap and decrements timer', (tester) async {
      final fakeRepo = FakeAuthRepository();
      await tester.pumpWidget(createVerifyEmailWidget(repo: fakeRepo));
      await tester.pump();

      final resendBtn = find.widgetWithText(OutlinedButton, 'Resend email');
      expect(resendBtn, findsOneWidget);

      // Tap Resend email
      await tester.tap(resendBtn);
      await tester.pump();

      // Check button enters cooldown state
      expect(find.text('Resend email in 60s'), findsOneWidget);
      expect(fakeRepo.resendCallCount, 1);

      // Advance by 5 seconds
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Resend email in 55s'), findsOneWidget);

      // Advance by 30 seconds
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Resend email in 25s'), findsOneWidget);

      // Advance remaining 25 seconds to complete cooldown
      await tester.pump(const Duration(seconds: 25));
      await tester.pump();
      expect(find.text('Resend email'), findsOneWidget);
    });

    testWidgets('Tapping I have verified triggers verification check', (tester) async {
      final fakeRepo = FakeAuthRepository();
      await tester.pumpWidget(createVerifyEmailWidget(repo: fakeRepo));
      await tester.pump();

      final verifiedBtn = find.widgetWithText(ElevatedButton, "I've verified");
      expect(verifiedBtn, findsOneWidget);

      await tester.tap(verifiedBtn);
      await tester.pump();

      expect(fakeRepo.reloadCallCount, 1);

      // Shows verification response snackbar when unverified
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Email not verified yet. Please check your inbox and tap the link.'), findsOneWidget);
    });
  });
}
