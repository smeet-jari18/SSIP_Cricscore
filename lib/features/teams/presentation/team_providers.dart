import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_player.dart';
import 'package:cricscore_flutter/features/teams/models/team_invite.dart';
import 'package:cricscore_flutter/features/teams/models/join_request.dart';
import 'package:cricscore_flutter/features/teams/repositories/team_repository.dart';

// ── Repository provider ─────────────────────────────────────────────

final teamRepositoryProvider = Provider<TeamRepository>((ref) {
  return TeamRepository();
});

// ── Teams list ──────────────────────────────────────────────────────

final allTeamsProvider = StreamProvider<List<Team>>((ref) {
  final user = ref.watch(authStateProvider).value;
  return ref.watch(teamRepositoryProvider).watchAllTeams(currentUserId: user?.uid);
});

final myTeamsProvider = StreamProvider<List<Team>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(teamRepositoryProvider).watchMyTeams(user.uid);
});

final searchOpponentsProvider =
    FutureProvider.family<List<Team>, String>((ref, query) async {
  final user = ref.watch(authStateProvider).value;
  return ref.watch(teamRepositoryProvider).searchOpponents(query, currentUid: user?.uid);
});

// ── Single team ─────────────────────────────────────────────────────

final teamProvider =
    StreamProvider.family<Team, String>((ref, teamId) {
  return ref.watch(teamRepositoryProvider).watchTeam(teamId);
});

// ── Players ─────────────────────────────────────────────────────────

final teamPlayersProvider =
    StreamProvider.family<List<TeamPlayer>, String>((ref, teamId) {
  return ref.watch(teamRepositoryProvider).watchPlayers(teamId);
});

// ── Join Requests ───────────────────────────────────────────────────

final teamJoinRequestsProvider =
    StreamProvider.family<List<JoinRequest>, String>((ref, teamId) {
  return ref.watch(teamRepositoryProvider).watchJoinRequests(teamId);
});

// ── My join request for a specific team ─────────────────────────────

final myJoinRequestProvider =
    StreamProvider.family<JoinRequest?, String>((ref, teamId) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(teamRepositoryProvider).watchMyJoinRequest(teamId, user.uid);
});

// ── User search ─────────────────────────────────────────────────────

final userSearchProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, query) async {
  return ref.watch(teamRepositoryProvider).searchUsers(query);
});

// ── Team Invite ─────────────────────────────────────────────────────

final teamInviteProvider =
    StreamProvider.family<TeamInvite?, String>((ref, code) {
  return ref.watch(teamRepositoryProvider).watchTeamInvite(code);
});

// ── Player by Code Lookup ───────────────────────────────────────────

final playerByCodeLookupProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, code) async {
  return ref.watch(authRepositoryProvider).lookupPlayerByCode(code);
});
