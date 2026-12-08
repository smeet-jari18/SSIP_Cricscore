import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/repositories/match_repository.dart';

final matchRepositoryProvider = Provider<MatchRepository>((ref) {
  return MatchRepository();
});

/// Public live matches - visible to all authenticated users for live tracking
final liveMatchesProvider = StreamProvider<List<CricketMatch>>((ref) {
  return ref.watch(matchRepositoryProvider).watchMatchesByStatus('live');
});

/// User's own scheduled / upcoming matches
final upcomingMatchesProvider = StreamProvider<List<CricketMatch>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(matchRepositoryProvider).watchMyMatches(user.uid, status: 'scheduled');
});

/// User's own completed matches
final completedMatchesProvider = StreamProvider<List<CricketMatch>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(matchRepositoryProvider).watchMyMatches(user.uid, status: 'completed');
});

final allMatchesProvider = StreamProvider<List<CricketMatch>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(matchRepositoryProvider).watchMyMatches(user.uid);
});

final matchProvider =
    StreamProvider.family<CricketMatch, String>((ref, matchId) {
  return ref.watch(matchRepositoryProvider).watchMatch(matchId);
});
