import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/core/utils/firestore_debug_wrapper.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';

class MatchRepository {
  final FirebaseFirestore _firestore;

  MatchRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _matchesCol =>
      _firestore.collection('matches');

  DocumentReference<Map<String, dynamic>> _matchDoc(String matchId) =>
      _matchesCol.doc(matchId);

  Stream<List<CricketMatch>> watchMatchesByStatus(String status, {int limit = 20}) {
    return guardFirestoreStream(
      operation: 'watchMatchesByStatus',
      path: 'matches?status=$status&limit=$limit',
      stream: () => _matchesCol
          .where('status', isEqualTo: status)
          .orderBy('created_at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snap) => snap.docs.map(CricketMatch.fromFirestore).toList()),
    );
  }

  /// Stream matches where the user is an owner, scorer, or team participant.
  Stream<List<CricketMatch>> watchMyMatches(String uid, {String? status, int limit = 20}) {
    Query<Map<String, dynamic>> query =
        _matchesCol.where('participant_uids', arrayContains: uid);
    if (status != null) {
      query = query.where('status', isEqualTo: status);
    }
    query = query.orderBy('created_at', descending: true).limit(limit);

    return guardFirestoreStream(
      operation: 'watchMyMatches',
      path: 'matches?participant=$uid${status != null ? '&status=$status' : ''}',
      stream: () => query
          .snapshots()
          .map((snap) => snap.docs.map(CricketMatch.fromFirestore).toList()),
    );
  }

  Stream<List<CricketMatch>> watchAllMatches() {
    return guardFirestoreStream(
      operation: 'watchAllMatches',
      path: 'matches',
      stream: () => _matchesCol
          .orderBy('created_at', descending: true)
          .snapshots()
          .map((snap) => snap.docs.map(CricketMatch.fromFirestore).toList()),
    );
  }

  Stream<CricketMatch> watchMatch(String matchId) {
    return guardFirestoreStream(
      operation: 'watchMatch',
      path: 'matches/$matchId',
      stream: () => _matchDoc(matchId).snapshots().map(CricketMatch.fromFirestore),
    );
  }

  Future<CricketMatch> getMatch(String matchId) async {
    return guardFirestore(
      operation: 'getMatch',
      path: 'matches/$matchId',
      call: () async {
        final doc = await _matchDoc(matchId).get();
        if (!doc.exists) throw Exception('Match not found');
        return CricketMatch.fromFirestore(doc);
      },
    );
  }

  Future<CricketMatch> createMatch(CricketMatch match) async {
    final docRef = match.id.isEmpty ? _matchesCol.doc() : _matchDoc(match.id);

    // Build player snapshot map and participant_uids
    final playersSnapshot = Map<String, Map<String, dynamic>>.from(match.players ?? {});
    final participantUidsSet = Set<String>.from(match.participantUids);

    if (match.ownerUid.isNotEmpty && !match.ownerUid.startsWith('guest_')) {
      participantUidsSet.add(match.ownerUid);
    }
    if (match.scorerUid.isNotEmpty && !match.scorerUid.startsWith('guest_')) {
      participantUidsSet.add(match.scorerUid);
    }

    try {
      if (match.teamAId.isNotEmpty) {
        final snapA = await _firestore.collection('teams').doc(match.teamAId).collection('players').get();
        for (final doc in snapA.docs) {
          final data = doc.data();
          final pId = doc.id;
          final pName = data['name']?.toString() ?? 'Player';
          final isGuest = data['is_guest'] == true || pId.startsWith('guest_');
          playersSnapshot[pId] = {
            'name': pName,
            'is_guest': isGuest,
            'team_id': match.teamAId,
            if (data['avatar_url'] != null) 'avatar_url': data['avatar_url'],
            if (data['player_code'] != null) 'player_code': data['player_code'],
          };
          final uid = data['uid']?.toString() ?? pId;
          if (!isGuest && uid.isNotEmpty && !uid.startsWith('guest_')) {
            participantUidsSet.add(uid);
          }
        }
      }
      if (match.teamBId.isNotEmpty) {
        final snapB = await _firestore.collection('teams').doc(match.teamBId).collection('players').get();
        for (final doc in snapB.docs) {
          final data = doc.data();
          final pId = doc.id;
          final pName = data['name']?.toString() ?? 'Player';
          final isGuest = data['is_guest'] == true || pId.startsWith('guest_');
          playersSnapshot[pId] = {
            'name': pName,
            'is_guest': isGuest,
            'team_id': match.teamBId,
            if (data['avatar_url'] != null) 'avatar_url': data['avatar_url'],
            if (data['player_code'] != null) 'player_code': data['player_code'],
          };
          final uid = data['uid']?.toString() ?? pId;
          if (!isGuest && uid.isNotEmpty && !uid.startsWith('guest_')) {
            participantUidsSet.add(uid);
          }
        }
      }
    } catch (_) {
      // Continue with whatever snapshot info is available
    }

    final matchWithId = match.copyWith(
      id: docRef.id,
      players: playersSnapshot,
      participantUids: participantUidsSet.toList(),
    );
    final matchPayload = matchWithId.toFirestore();
    final batch = _firestore.batch();
    batch.set(docRef, matchPayload);

    Map<String, dynamic>? inningsPayload;
    if (matchWithId.isLive || matchWithId.battingFirstTeamId != null) {
      final inningsRef = docRef.collection('innings').doc('1');
      inningsPayload = {
        'innings_no': 1,
        'batting_team_id': matchWithId.battingFirstTeamId ?? matchWithId.teamAId,
        'bowling_team_id': matchWithId.battingFirstTeamId == matchWithId.teamAId
            ? matchWithId.teamBId
            : matchWithId.teamAId,
        'score': 0,
        'wickets': 0,
        'overs': 0.0,
        'created_at': FieldValue.serverTimestamp(),
      };
      batch.set(inningsRef, inningsPayload);
    }

    await guardFirestore(
      operation: 'createMatch (batch)',
      path: 'matches/${matchWithId.id}',
      payload: {
        'match': matchPayload,
        'innings': ?inningsPayload,
      },
      call: () => batch.commit(),
    );
    return matchWithId;
  }

  Future<CricketMatch> ensureMatchMetadata(CricketMatch match, String? currentUserId) async {
    final isOwnerOrScorer = currentUserId != null &&
        (currentUserId == match.ownerUid || currentUserId == match.scorerUid);
    if (!isOwnerOrScorer) return match;

    final needsPlayers = match.players == null || match.players!.isEmpty;
    final needsParticipants = match.participantUids.isEmpty ||
        !match.participantUids.contains(currentUserId);
    final needsResultRebuild = match.isCompleted &&
        (match.result != null && MatchResultCalculator.isGenericSummary(match.result!));

    if (!needsPlayers && !needsParticipants && !needsResultRebuild) {
      return match;
    }

    try {
      final playersSnapshot = Map<String, Map<String, dynamic>>.from(match.players ?? {});
      final participantUidsSet = Set<String>.from(match.participantUids);

      if (match.ownerUid.isNotEmpty && !match.ownerUid.startsWith('guest_')) {
        participantUidsSet.add(match.ownerUid);
      }
      if (match.scorerUid.isNotEmpty && !match.scorerUid.startsWith('guest_')) {
        participantUidsSet.add(match.scorerUid);
      }

      if (needsPlayers) {
        if (match.teamAId.isNotEmpty) {
          final snapA = await _firestore.collection('teams').doc(match.teamAId).collection('players').get();
          for (final doc in snapA.docs) {
            final data = doc.data();
            final pId = doc.id;
            final pName = data['name']?.toString() ?? 'Player';
            final isGuest = data['is_guest'] == true || pId.startsWith('guest_');
            playersSnapshot[pId] = {
              'name': pName,
              'is_guest': isGuest,
              'team_id': match.teamAId,
              if (data['avatar_url'] != null) 'avatar_url': data['avatar_url'],
              if (data['player_code'] != null) 'player_code': data['player_code'],
            };
            final uid = data['uid']?.toString() ?? pId;
            if (!isGuest && uid.isNotEmpty && !uid.startsWith('guest_')) {
              participantUidsSet.add(uid);
            }
          }
        }
        if (match.teamBId.isNotEmpty) {
          final snapB = await _firestore.collection('teams').doc(match.teamBId).collection('players').get();
          for (final doc in snapB.docs) {
            final data = doc.data();
            final pId = doc.id;
            final pName = data['name']?.toString() ?? 'Player';
            final isGuest = data['is_guest'] == true || pId.startsWith('guest_');
            playersSnapshot[pId] = {
              'name': pName,
              'is_guest': isGuest,
              'team_id': match.teamBId,
              if (data['avatar_url'] != null) 'avatar_url': data['avatar_url'],
              if (data['player_code'] != null) 'player_code': data['player_code'],
            };
            final uid = data['uid']?.toString() ?? pId;
            if (!isGuest && uid.isNotEmpty && !uid.startsWith('guest_')) {
              participantUidsSet.add(uid);
            }
          }
        }
      }

      final updates = <String, dynamic>{
        'players': playersSnapshot,
        'participant_uids': participantUidsSet.toList(),
      };

      if (needsResultRebuild) {
        final snap = await _matchDoc(match.id).get();
        if (snap.exists && snap.data() != null) {
          final rebuilt = MatchResultCalculator.rebuildFromData(snap.data()!, matchId: match.id);
          updates['result'] = rebuilt.toMap();
        }
      }

      await updateMatch(match.id, updates);

      return match.copyWith(
        players: playersSnapshot,
        participantUids: participantUidsSet.toList(),
      );
    } catch (_) {
      return match;
    }
  }

  Future<void> updateMatch(String matchId, Map<String, dynamic> updates) async {
    await guardFirestore(
      operation: 'updateMatch',
      path: 'matches/$matchId',
      payload: updates,
      call: () => _matchDoc(matchId).update(updates),
    );
  }
}
