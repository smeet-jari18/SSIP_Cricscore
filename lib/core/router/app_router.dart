import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_screen.dart';
import 'package:cricscore_flutter/features/auth/presentation/profile_setup_screen.dart';
import 'package:cricscore_flutter/features/auth/presentation/splash_screen.dart';
import 'package:cricscore_flutter/features/auth/presentation/verify_email_screen.dart';
import 'package:cricscore_flutter/features/home/presentation/home_screen.dart';
import 'package:cricscore_flutter/features/matches/presentation/matches_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/grounds_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/ground_detail_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/slot_picker_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/booking_confirm_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/my_bookings_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/booking_detail_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/owner/ground_application_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/owner/owner_dashboard_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/owner/manage_availability_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/owner/edit_ground_screen.dart';
import 'package:cricscore_flutter/features/grounds/presentation/admin/admin_ground_review_screen.dart';
import 'package:cricscore_flutter/features/profile/presentation/profile_screen.dart';
import 'package:cricscore_flutter/features/shell/presentation/app_shell.dart';
import 'package:cricscore_flutter/features/teams/presentation/teams_screen.dart';
import 'package:cricscore_flutter/features/teams/presentation/create_team_screen.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_detail_screen.dart';
import 'package:cricscore_flutter/features/teams/presentation/join_team_screen.dart';
import 'package:cricscore_flutter/features/teams/presentation/add_player_screen.dart';
import 'package:cricscore_flutter/features/teams/presentation/player_profile_screen.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/create_match_wizard_screen.dart';
import 'package:cricscore_flutter/features/matches/presentation/playing_xi_screen.dart';
import 'package:cricscore_flutter/features/matches/presentation/toss_screen.dart';
import 'package:cricscore_flutter/features/matches/presentation/openers_screen.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_hub_screen.dart';
import 'package:cricscore_flutter/features/scoring/presentation/scoring_dashboard_screen.dart';
import 'package:cricscore_flutter/features/scoring/presentation/match_scorecard_screen.dart';
import 'package:cricscore_flutter/features/scoring/presentation/match_result_screen.dart';
import 'package:cricscore_flutter/features/scoring/presentation/leaderboards_screen.dart';
import 'package:cricscore_flutter/features/matches/presentation/live_viewer_screen.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/tournament_list_screen.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/create_tournament_wizard_screen.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/tournament_detail_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:cricscore_flutter/core/diagnostics/debug_error_collector.dart';
import 'package:cricscore_flutter/core/diagnostics/debug_info_screen.dart';
import 'package:cricscore_flutter/features/profile/presentation/privacy_policy_screen.dart';
import 'package:cricscore_flutter/features/profile/presentation/terms_screen.dart';
import 'package:cricscore_flutter/features/profile/presentation/help_rules_screen.dart';
import 'package:cricscore_flutter/features/profile/presentation/about_screen.dart';
import 'package:cricscore_flutter/features/profile/presentation/contact_support_screen.dart';

/// Pure redirect logic extracted for unit testing
String? authRedirectLogic({
  required bool isAuthenticated,
  required String location,
  bool isEmailVerified = true,
  String? redirectParam,
}) {
  final isAuthRoute = location.startsWith('/auth');
  final isSplashRoute = location == '/splash';

  if (!isAuthenticated) {
    if (isAuthRoute) return null;
    if (location.startsWith('/match/') || location.startsWith('/tournament/')) {
      return '/auth?redirect=${Uri.encodeComponent(location)}';
    }
    return '/auth';
  }

  // Authenticated users on auth or splash screens should go to home (or redirectParam)
  if (isAuthRoute || isSplashRoute) {
    if (redirectParam != null && redirectParam.isNotEmpty) {
      return redirectParam;
    }
    return '/home';
  }

  return null;
}

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen(
      (dynamic _) => notifyListeners(),
    );
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  ref.keepAlive();
  final authRepo = ref.read(authRepositoryProvider);
  final refreshNotifier = GoRouterRefreshStream(authRepo.authStateChanges);
  ref.onDispose(() => refreshNotifier.dispose());

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/splash',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      if (kDebugMode) {
        DebugErrorCollector.updateRoute(state.matchedLocation);
      }
      final user = authRepo.currentUser;
      final isAuthenticated = user != null;
      final isGoogleUser = user?.providerData.any((p) => p.providerId == 'google.com') ?? false;
      final isEmailVerified = user == null || user.emailVerified || isGoogleUser;

      return authRedirectLogic(
        isAuthenticated: isAuthenticated,
        location: state.matchedLocation,
        isEmailVerified: isEmailVerified,
        redirectParam: state.uri.queryParameters['redirect'],
      );
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/auth',
        builder: (context, state) {
          final modeStr = state.uri.queryParameters['mode'];
          final initialMode = modeStr == 'signup'
              ? AuthMode.signup
              : modeStr == 'forgot'
                  ? AuthMode.forgot
                  : AuthMode.login;
          final redirect = state.uri.queryParameters['redirect'];
          return AuthScreen(initialMode: initialMode, redirect: redirect);
        },
      ),
      GoRoute(
        path: '/verify-email',
        builder: (context, state) => const VerifyEmailScreen(),
      ),
      GoRoute(
        path: '/profile-setup',
        builder: (context, state) => const ProfileSetupScreen(),
      ),

      // ── Teams routes (pushed over shell) ──
      GoRoute(
        path: '/teams/join',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => JoinTeamScreen(
          initialCode: state.uri.queryParameters['code'],
        ),
      ),
      GoRoute(
        path: '/join/:code',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => JoinTeamScreen(
          initialCode: state.pathParameters['code'],
        ),
      ),
      GoRoute(
        path: '/teams/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CreateTeamScreen(),
      ),
      GoRoute(
        path: '/teams/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => TeamDetailScreen(
          teamId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/teams/:id/add-player',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final teamId = state.pathParameters['id']!;
          return Consumer(
            builder: (context, ref, _) {
              final teamAsync = ref.watch(teamProvider(teamId));
              return teamAsync.when(
                loading: () => const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Scaffold(
                  appBar: AppBar(),
                  body: Center(child: Text('Failed to load team: $err')),
                ),
                data: (team) => AddPlayerScreen(team: team),
              );
            },
          );
        },
      ),
      GoRoute(
        path: '/players/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => PlayerProfileScreen(
          playerId: state.pathParameters['id']!,
        ),
      ),

      // ── Matches wizard & hub routes ──
      GoRoute(
        path: '/create',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CreateMatchWizardScreen(),
      ),
      GoRoute(
        path: '/matches/setup/xi',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PlayingXIScreen(),
      ),
      GoRoute(
        path: '/matches/setup/toss',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TossScreen(),
      ),
      GoRoute(
        path: '/matches/setup/openers',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OpenersScreen(),
      ),
      GoRoute(
        path: '/matches/:id/score',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ScoringDashboardScreen(
          matchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/matches/:id/scorecard',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => MatchScorecardScreen(
          matchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/matches/:id/hub',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => MatchHubScreen(
          matchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/matches/:id/result',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => MatchResultScreen(
          matchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/leaderboards',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LeaderboardsScreen(embedded: false),
      ),
      GoRoute(
        path: '/matches/:id/viewer',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => LiveViewerScreen(
          matchId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/match/:id',
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (context, state) {
          final id = state.pathParameters['id']!;
          return '/matches/$id/viewer';
        },
      ),

      // ── Tournaments routes ──
      GoRoute(
        path: '/tournaments',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TournamentListScreen(),
      ),
      GoRoute(
        path: '/tournaments/new',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CreateTournamentWizardScreen(),
      ),
      GoRoute(
        path: '/tournaments/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => TournamentDetailScreen(
          tournamentId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/tournament/:id',
        parentNavigatorKey: _rootNavigatorKey,
        redirect: (context, state) {
          final id = state.pathParameters['id']!;
          return '/tournaments/$id';
        },
      ),

      // ── Store Legal & Information Routes ──
      GoRoute(
        path: '/privacy-policy',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: '/terms',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const TermsScreen(),
      ),
      GoRoute(
        path: '/help-rules',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const HelpRulesScreen(),
      ),
      GoRoute(
        path: '/about',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AboutScreen(),
      ),
      GoRoute(
        path: '/contact-support',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ContactSupportScreen(),
      ),
      GoRoute(
        path: '/debug-info',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const DebugInfoScreen(),
      ),

      // ── Ground Booking & Owner Routes ──
      GoRoute(
        path: '/grounds/apply',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const GroundApplicationScreen(),
      ),
      GoRoute(
        path: '/grounds/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => GroundDetailScreen(
          groundId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/grounds/:id/book',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => SlotPickerScreen(
          groundId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/grounds/:id/confirm',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => BookingConfirmScreen(
          groundId: state.pathParameters['id']!,
          date: state.uri.queryParameters['date'] ?? '',
          startTime: state.uri.queryParameters['startTime'] ?? '',
          endTime: state.uri.queryParameters['endTime'] ?? '',
        ),
      ),
      GoRoute(
        path: '/bookings',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const MyBookingsScreen(),
      ),
      GoRoute(
        path: '/bookings/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => BookingDetailScreen(
          bookingId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/owner/dashboard',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const OwnerDashboardScreen(),
      ),
      GoRoute(
        path: '/owner/availability/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => ManageAvailabilityScreen(
          groundId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/owner/edit/:id',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => EditGroundScreen(
          groundId: state.pathParameters['id']!,
        ),
      ),
      GoRoute(
        path: '/admin/grounds',
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AdminGroundReviewScreen(),
      ),

      // Bottom Navigation Shell Route
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/matches',
                builder: (context, state) => const MatchesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/teams',
                builder: (context, state) => const TeamsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/grounds',
                builder: (context, state) => const GroundsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
