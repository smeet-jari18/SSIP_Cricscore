import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/core/router/app_router.dart';

void main() {
  group('Auth Redirect Logic Tests', () {
    test('Unauthenticated user navigating to /home redirects to /auth', () {
      final redirect = authRedirectLogic(
        isAuthenticated: false,
        location: '/home',
      );
      expect(redirect, '/auth');
    });

    test('Unauthenticated user navigating to /profile redirects to /auth', () {
      final redirect = authRedirectLogic(
        isAuthenticated: false,
        location: '/profile',
      );
      expect(redirect, '/auth');
    });

    test('Unauthenticated user on /auth stays on /auth (no redirect)', () {
      final redirect = authRedirectLogic(
        isAuthenticated: false,
        location: '/auth',
      );
      expect(redirect, isNull);
    });

    test('Unauthenticated user on /auth with query params stays on /auth', () {
      final redirect = authRedirectLogic(
        isAuthenticated: false,
        location: '/auth?mode=signup',
      );
      expect(redirect, isNull);
    });

    // ── Unverified Email User Tests (Users can explore the app freely) ──
    test('Authenticated user on /home stays on /home (not blocked by unverified email)', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/home',
        isEmailVerified: false,
      );
      expect(redirect, isNull);
    });

    test('Authenticated user on /profile stays on /profile', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/profile',
        isEmailVerified: false,
      );
      expect(redirect, isNull);
    });

    test('Authenticated user on /auth redirects to /home', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/auth',
        isEmailVerified: false,
      );
      expect(redirect, '/home');
    });

    test('Authenticated user on /verify-email stays on /verify-email', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/verify-email',
        isEmailVerified: false,
      );
      expect(redirect, isNull);
    });

    // ── Verified Email User Tests ──
    test('Authenticated & verified user on /verify-email redirects to /home', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/verify-email',
        isEmailVerified: true,
      );
      expect(redirect, '/home');
    });

    test('Authenticated & verified user on /auth redirects to /home', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/auth',
        isEmailVerified: true,
      );
      expect(redirect, '/home');
    });

    test('Authenticated & verified user on /splash redirects to /home', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/splash',
        isEmailVerified: true,
      );
      expect(redirect, '/home');
    });

    test('Authenticated & verified user on /home stays on /home (no redirect)', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/home',
        isEmailVerified: true,
      );
      expect(redirect, isNull);
    });

    test('Authenticated & verified user on /profile stays on /profile', () {
      final redirect = authRedirectLogic(
        isAuthenticated: true,
        location: '/profile',
        isEmailVerified: true,
      );
      expect(redirect, isNull);
    });
  });
}
