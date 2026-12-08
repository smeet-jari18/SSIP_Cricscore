import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/scoring/engine/stats_calculator.dart';
import 'package:cricscore_flutter/features/tournaments/data/tournament_repository.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_standings_engine.dart';

final tournamentRepositoryProvider = Provider<TournamentRepository>((ref) {
  return TournamentRepository();
});

final tournamentsStreamProvider =
    StreamProvider.family<List<Tournament>, String?>((ref, status) {
  final repo = ref.watch(tournamentRepositoryProvider);
  return repo.watchTournaments(status: status);
});

final myTournamentsStreamProvider = StreamProvider<List<Tournament>>((ref) {
  final authState = ref.watch(authStateProvider);
  final uid = authState.value?.uid;
  if (uid == null || uid.isEmpty) return Stream.value([]);
  final repo = ref.watch(tournamentRepositoryProvider);
  return repo.watchTournaments(onlyMy: true, uid: uid);
});

final tournamentDetailProvider =
    StreamProvider.family<Tournament, String>((ref, id) {
  final repo = ref.watch(tournamentRepositoryProvider);
  return repo.watchTournament(id);
});

final tournamentTeamsProvider =
    StreamProvider.family<List<TournamentTeam>, String>((ref, id) {
  final repo = ref.watch(tournamentRepositoryProvider);
  return repo.watchTeams(id);
});

final tournamentFixturesProvider =
    StreamProvider.family<List<TournamentFixture>, String>((ref, id) {
  final repo = ref.watch(tournamentRepositoryProvider);
  return repo.watchFixtures(id);
});

final tournamentStandingsProvider =
    Provider.family<AsyncValue<List<TournamentStandingRow>>, String>((ref, id) {
  final tournamentAsync = ref.watch(tournamentDetailProvider(id));
  final teamsAsync = ref.watch(tournamentTeamsProvider(id));
  final fixturesAsync = ref.watch(tournamentFixturesProvider(id));

  if (tournamentAsync.isLoading || teamsAsync.isLoading || fixturesAsync.isLoading) {
    return const AsyncValue.loading();
  }

  if (tournamentAsync.hasError) {
    return AsyncValue.error(tournamentAsync.error!, tournamentAsync.stackTrace!);
  }
  if (teamsAsync.hasError) {
    return AsyncValue.error(teamsAsync.error!, teamsAsync.stackTrace!);
  }
  if (fixturesAsync.hasError) {
    return AsyncValue.error(fixturesAsync.error!, fixturesAsync.stackTrace!);
  }

  final tournament = tournamentAsync.value!;
  final teams = teamsAsync.value ?? [];
  final fixtures = fixturesAsync.value ?? [];

  final standings = TournamentStandingsEngine.computeStandings(
    teams: teams,
    fixtures: fixtures,
    pointsConfig: tournament.pointsConfig,
    maxOvers: tournament.overs,
  );

  return AsyncValue.data(standings);
});

final tournamentTopRunScorersProvider =
    FutureProvider.family<List<PlayerMatchStats>, String>((ref, tournamentId) async {
  try {
    final snap = await FirebaseFirestore.instance
        .collectionGroup('player_stats')
        .where('tournament_id', isEqualTo: tournamentId)
        .orderBy('runs', descending: true)
        .limit(10)
        .get();

    return snap.docs.map((d) => PlayerMatchStats.fromMap(d.data())).toList();
  } catch (_) {
    // Graceful fallback while composite index is building or empty
    return [];
  }
});

final tournamentTopWicketTakersProvider =
    FutureProvider.family<List<PlayerMatchStats>, String>((ref, tournamentId) async {
  try {
    final snap = await FirebaseFirestore.instance
        .collectionGroup('player_stats')
        .where('tournament_id', isEqualTo: tournamentId)
        .orderBy('bowling.wickets', descending: true)
        .limit(10)
        .get();

    return snap.docs.map((d) => PlayerMatchStats.fromMap(d.data())).toList();
  } catch (_) {
    // Graceful fallback while composite index is building or empty
    return [];
  }
});

