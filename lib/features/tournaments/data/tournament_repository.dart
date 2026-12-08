import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_fixture_engine.dart';

class TournamentRepository {
  final FirebaseFirestore _firestore;

  TournamentRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tournamentsRef =>
      _firestore.collection('tournaments');

  Stream<List<Tournament>> watchTournaments({
    String? status,
    bool onlyMy = false,
    String? uid,
  }) {
    Query<Map<String, dynamic>> query = _tournamentsRef;

    if (status != null && status.isNotEmpty) {
      query = query.where('status', isEqualTo: status);
    }

    if (onlyMy && uid != null && uid.isNotEmpty) {
      query = query.where('organizer_uid', isEqualTo: uid);
    }

    return query
        .orderBy('created_at', descending: true)
        .limit(30)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => Tournament.fromFirestore(d)).toList());
  }

  Future<Tournament> getTournament(String id) async {
    final doc = await _tournamentsRef.doc(id).get();
    if (!doc.exists) {
      throw Exception('Tournament not found');
    }
    return Tournament.fromFirestore(doc);
  }

  Stream<Tournament> watchTournament(String id) {
    return _tournamentsRef
        .doc(id)
        .snapshots()
        .map((doc) => Tournament.fromFirestore(doc));
  }

  Future<Tournament> createTournament(Tournament tournament) async {
    final docRef = _tournamentsRef.doc(tournament.id.isEmpty ? null : tournament.id);
    final data = tournament.toFirestore();
    await docRef.set(data);
    return tournament.copyWith(id: docRef.id);
  }

  Future<void> updateTournament(Tournament tournament) async {
    await _tournamentsRef.doc(tournament.id).update(tournament.toFirestore());
  }

  Future<void> deleteTournament(String id) async {
    // Delete allowed only in draft status per security rules
    await _tournamentsRef.doc(id).delete();
  }

  Stream<List<TournamentTeam>> watchTeams(String tournamentId) {
    return _tournamentsRef
        .doc(tournamentId)
        .collection('teams')
        .orderBy('created_at')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => TournamentTeam.fromFirestore(d)).toList());
  }

  Future<void> addTeam(String tournamentId, TournamentTeam team) async {
    final batch = _firestore.batch();
    final teamDoc = _tournamentsRef.doc(tournamentId).collection('teams').doc(team.teamId);
    batch.set(teamDoc, team.toFirestore());

    // Also append teamId to tournament.team_ids array
    batch.update(_tournamentsRef.doc(tournamentId), {
      'team_ids': FieldValue.arrayUnion([team.teamId]),
    });

    await batch.commit();
  }

  Future<void> removeTeam(String tournamentId, String teamId) async {
    final batch = _firestore.batch();
    final teamDoc = _tournamentsRef.doc(tournamentId).collection('teams').doc(teamId);
    batch.delete(teamDoc);

    // Also remove teamId from tournament.team_ids array
    batch.update(_tournamentsRef.doc(tournamentId), {
      'team_ids': FieldValue.arrayRemove([teamId]),
    });

    await batch.commit();
  }

  Stream<List<TournamentFixture>> watchFixtures(String tournamentId) {
    return _tournamentsRef
        .doc(tournamentId)
        .collection('fixtures')
        .orderBy('round')
        .orderBy('scheduled_at')
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => TournamentFixture.fromFirestore(d)).toList());
  }

  Future<void> batchCreateFixtures(
    String tournamentId,
    List<TournamentFixture> fixtures,
  ) async {
    const int batchLimit = 400;
    for (int i = 0; i < fixtures.length; i += batchLimit) {
      final chunk = fixtures.sublist(
        i,
        i + batchLimit > fixtures.length ? fixtures.length : i + batchLimit,
      );
      final batch = _firestore.batch();
      for (final fix in chunk) {
        final docRef = _tournamentsRef
            .doc(tournamentId)
            .collection('fixtures')
            .doc(fix.id);
        batch.set(docRef, fix.toFirestore());
      }
      await batch.commit();
    }
  }

  Future<void> updateFixture(TournamentFixture fixture) async {
    await _tournamentsRef
        .doc(fixture.tournamentId)
        .collection('fixtures')
        .doc(fixture.id)
        .update(fixture.toFirestore());
  }

  Future<void> markFixtureWalkover({
    required String tournamentId,
    required String fixtureId,
    required String winnerTeamId,
    required String reason,
  }) async {
    final fixRef = _tournamentsRef
        .doc(tournamentId)
        .collection('fixtures')
        .doc(fixtureId);

    await fixRef.update({
      'status': 'walkover',
      'walkover_reason': reason,
      'result_summary': {
        'winner_team_id': winnerTeamId,
        'margin': 'Walkover: $reason',
        'team_a_runs': 0,
        'team_a_balls': 0,
        'team_a_all_out': false,
        'team_b_runs': 0,
        'team_b_balls': 0,
        'team_b_all_out': false,
      },
    });
  }

  Future<void> markFixtureNoResult({
    required String tournamentId,
    required String fixtureId,
    required String reason,
  }) async {
    final fixRef = _tournamentsRef
        .doc(tournamentId)
        .collection('fixtures')
        .doc(fixtureId);

    await fixRef.update({
      'status': 'no_result',
      'no_result_reason': reason,
      'result_summary': {
        'winner_team_id': 'no_result',
        'margin': 'No Result: $reason',
        'team_a_runs': 0,
        'team_a_balls': 0,
        'team_a_all_out': false,
        'team_b_runs': 0,
        'team_b_balls': 0,
        'team_b_all_out': false,
      },
    });
  }

  Future<void> markFixtureCancelled({
    required String tournamentId,
    required String fixtureId,
    required String reason,
  }) async {
    final fixRef = _tournamentsRef
        .doc(tournamentId)
        .collection('fixtures')
        .doc(fixtureId);

    await fixRef.update({
      'status': 'cancelled',
      'no_result_reason': reason,
    });
  }

  Future<void> advanceNextKnockoutStage({
    required String tournamentId,
    required String nextStage,
    required List<({String teamId, String teamName})> qualifiedTeams,
    bool isCrossGroup = false,
  }) async {
    final nextFixtures = TournamentFixtureEngine.generateNextKnockoutStage(
      tournamentId: tournamentId,
      nextStage: nextStage,
      qualifiedTeams: qualifiedTeams,
      isCrossGroup: isCrossGroup,
    );

    await batchCreateFixtures(tournamentId, nextFixtures);
  }
}
