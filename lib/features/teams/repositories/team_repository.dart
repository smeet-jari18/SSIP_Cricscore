import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/core/utils/code_utils.dart';
import 'package:cricscore_flutter/core/utils/firestore_debug_wrapper.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_player.dart';
import 'package:cricscore_flutter/features/teams/models/team_invite.dart';
import 'package:cricscore_flutter/features/teams/models/join_request.dart';

class TeamRepository {
  final FirebaseFirestore _firestore;

  TeamRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _teamsCol =>
      _firestore.collection('teams');

  CollectionReference<Map<String, dynamic>> get _teamInvitesCol =>
      _firestore.collection('team_invites');

  DocumentReference<Map<String, dynamic>> _teamDoc(String teamId) =>
      _teamsCol.doc(teamId);

  CollectionReference<Map<String, dynamic>> _playersCol(String teamId) =>
      _teamDoc(teamId).collection('players');

  CollectionReference<Map<String, dynamic>> _joinRequestsCol(String teamId) =>
      _teamDoc(teamId).collection('join_requests');

  // ── Teams ──────────────────────────────────────────────────────────

  /// Stream all teams (signed-in users can read all non-quick teams, plus their own quick teams).
  Stream<List<Team>> watchAllTeams({String? currentUserId}) {
    return guardFirestoreStream(
      operation: 'watchAllTeams',
      path: 'teams',
      stream: () => _teamsCol
          .orderBy('created_at', descending: true)
          .snapshots()
          .map((snap) => snap.docs
              .map(Team.fromFirestore)
              .where((t) => !t.isQuick || (currentUserId != null && t.adminUid == currentUserId))
              .toList()),
    );
  }

  /// Stream teams where the user is admin, captain, or a roster member.
  Stream<List<Team>> watchMyTeams(String uid) {
    return guardFirestoreStream(
      operation: 'watchMyTeams',
      path: 'teams?member=$uid',
      stream: () {
        final controller = StreamController<List<Team>>();
        List<Team> adminTeams = [];
        List<Team> memberTeams = [];

        void emitMerged() {
          final map = <String, Team>{};
          for (final t in adminTeams) {
            map[t.id] = t;
          }
          for (final t in memberTeams) {
            map[t.id] = t;
          }
          final list = map.values.toList()
            ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
          if (!controller.isClosed) controller.add(list);
        }

        final sub1 = _teamsCol
            .where('admin_uid', isEqualTo: uid)
            .snapshots()
            .listen((snap) {
          adminTeams = snap.docs.map(Team.fromFirestore).toList();
          emitMerged();
        }, onError: (err) {
          if (!controller.isClosed) controller.addError(err);
        });

        final sub2 = _teamsCol
            .where('member_uids', arrayContains: uid)
            .snapshots()
            .listen((snap) {
          memberTeams = snap.docs.map(Team.fromFirestore).toList();
          emitMerged();
        }, onError: (err) {
          if (!controller.isClosed) controller.addError(err);
        });

        controller.onCancel = () {
          sub1.cancel();
          sub2.cancel();
        };

        return controller.stream;
      },
    );
  }

  /// Search public/opponent teams via search box (min 3 chars, limit 10).
  /// Excludes quick teams and the user's own teams.
  Future<List<Team>> searchOpponents(String query, {String? currentUid}) async {
    final clean = query.trim();
    if (clean.length < 3) return [];

    return guardFirestore(
      operation: 'searchOpponents',
      path: 'teams?query=$clean',
      call: () async {
        final snap = await _teamsCol
            .where('name', isGreaterThanOrEqualTo: clean)
            .where('name', isLessThanOrEqualTo: '$clean\uf8ff')
            .limit(15)
            .get();

        return snap.docs
            .map(Team.fromFirestore)
            .where((t) =>
                !t.isQuick &&
                (currentUid == null ||
                    (t.adminUid != currentUid &&
                        !t.memberUids.contains(currentUid))))
            .take(10)
            .toList();
      },
    );
  }

  Future<Team> getTeam(String teamId) async {
    return guardFirestore(
      operation: 'getTeam',
      path: 'teams/$teamId',
      call: () async {
        final doc = await _teamDoc(teamId).get();
        if (!doc.exists) throw Exception('Team not found');
        return Team.fromFirestore(doc);
      },
    );
  }

  Stream<Team> watchTeam(String teamId) {
    return guardFirestoreStream(
      operation: 'watchTeam',
      path: 'teams/$teamId',
      stream: () => _teamDoc(teamId).snapshots().map(Team.fromFirestore),
    );
  }

  Future<Team> createTeam({
    required String name,
    required String city,
    required String adminUid,
    required String adminName,
    String? captainUid,
  }) async {
    final docRef = _teamsCol.doc();
    final effectiveCaptainUid = captainUid ?? adminUid;
    final inviteCode = CodeUtils.generateInviteCode();

    final team = Team(
      id: docRef.id,
      name: name,
      city: city,
      captainUid: effectiveCaptainUid,
      adminUid: adminUid,
      memberCount: 1,
      inviteCode: inviteCode,
    );

    final player = TeamPlayer(
      uid: adminUid,
      name: adminName,
      role: 'All-rounder',
    );

    final invite = TeamInvite(
      code: inviteCode,
      teamId: docRef.id,
      active: true,
      createdBy: adminUid,
      autoApprove: false,
    );

    // Batch: create team + invite doc + add creator as first player (atomic)
    final batch = _firestore.batch();
    batch.set(docRef, team.toFirestore());
    batch.set(_teamInvitesCol.doc(inviteCode), invite.toFirestore());
    batch.set(
      docRef.collection('players').doc(adminUid),
      player.toFirestore(),
    );
    final ops = [
      FirestoreOp(path: 'teams/${docRef.id}', type: 'set', payload: team.toFirestore()),
      FirestoreOp(path: 'team_invites/$inviteCode', type: 'set', payload: invite.toFirestore()),
      FirestoreOp(path: 'teams/${docRef.id}/players/$adminUid', type: 'set', payload: player.toFirestore()),
    ];
    await guardFirestore(
      operation: 'createTeam (batch)',
      path: 'teams/${docRef.id}',
      payload: team.toFirestore(),
      operations: ops,
      call: () => batch.commit(),
    );

    return team;
  }

  /// Create a Quick Team with all guest players in an atomic batch.
  Future<Team> createQuickTeam({
    required String name,
    required String adminUid,
    required List<String> playerNames,
  }) async {
    final docRef = _teamsCol.doc();
    final batch = _firestore.batch();
    final now = DateTime.now();

    final team = Team(
      id: docRef.id,
      name: name.trim(),
      city: 'Local',
      captainUid: adminUid,
      adminUid: adminUid,
      memberCount: playerNames.length,
      isQuick: true,
      createdAt: now,
    );
    batch.set(docRef, team.toFirestore());

    for (var i = 0; i < playerNames.length; i++) {
      final pName = playerNames[i].trim();
      final guestId = 'guest_${docRef.id}_${i + 1}';
      final playerDoc = docRef.collection('players').doc(guestId);
      final player = TeamPlayer(
        uid: guestId,
        name: pName,
        role: i == 0 ? 'Captain' : 'Player',
        joinedAt: now,
        isGuest: true,
      );
      batch.set(playerDoc, player.toFirestore());
    }

    await guardFirestore(
      operation: 'createQuickTeam (batch)',
      path: 'teams/${docRef.id}',
      payload: team.toFirestore(),
      call: () => batch.commit(),
    );
    return team;
  }

  Future<void> updateTeam(String teamId, {String? name, String? city}) async {
    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (city != null) updates['city'] = city;
    if (updates.isNotEmpty) {
      await guardFirestore(
        operation: 'updateTeam',
        path: 'teams/$teamId',
        payload: updates,
        call: () => _teamDoc(teamId).update(updates),
      );
    }
  }

  Future<void> deleteTeam(String teamId) async {
    // Delete all subcollection docs first
    final playersDocs = await _playersCol(teamId).get();
    final requestsDocs = await _joinRequestsCol(teamId).get();

    final batch = _firestore.batch();
    for (final doc in playersDocs.docs) {
      batch.delete(doc.reference);
    }
    for (final doc in requestsDocs.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_teamDoc(teamId));
    await guardFirestore(
      operation: 'deleteTeam (batch)',
      path: 'teams/$teamId',
      call: () => batch.commit(),
    );
  }

  // ── Players (Roster) ──────────────────────────────────────────────

  Stream<List<TeamPlayer>> watchPlayers(String teamId) {
    return guardFirestoreStream(
      operation: 'watchPlayers',
      path: 'teams/$teamId/players',
      stream: () => _playersCol(teamId)
          .orderBy('joined_at')
          .snapshots()
          .map((snap) => snap.docs.map(TeamPlayer.fromFirestore).toList()),
    );
  }

  Future<List<TeamPlayer>> getPlayers(String teamId) async {
    return guardFirestore(
      operation: 'getPlayers',
      path: 'teams/$teamId/players',
      call: () async {
        final snap = await _playersCol(teamId).orderBy('joined_at').get();
        return snap.docs.map(TeamPlayer.fromFirestore).toList();
      },
    );
  }

  Future<bool> isPlayerInTeam(String teamId, String uid) async {
    return guardFirestore(
      operation: 'isPlayerInTeam',
      path: 'teams/$teamId/players/$uid',
      call: () async {
        final doc = await _playersCol(teamId).doc(uid).get();
        return doc.exists;
      },
    );
  }

  Future<void> addPlayer(String teamId, TeamPlayer player) async {
    // Transaction: add player doc + increment member_count
    await guardFirestore(
      operation: 'addPlayer (txn)',
      path: 'teams/$teamId/players/${player.uid}',
      payload: player.toFirestore(),
      call: () => _firestore.runTransaction((txn) async {
        final teamRef = _teamDoc(teamId);
        final teamSnap = await txn.get(teamRef);
        final currentCount = teamSnap.data()?['member_count'] as int? ?? 0;

        txn.set(
          _playersCol(teamId).doc(player.uid),
          player.toFirestore(),
        );
        txn.update(teamRef, {
          'member_count': currentCount + 1,
          if (!player.uid.startsWith('guest_'))
            'member_uids': FieldValue.arrayUnion([player.uid]),
        });
      }),
    );
  }

  Future<TeamPlayer> addGuestPlayer(
    String teamId,
    String name, {
    String role = 'All-rounder',
  }) async {
    final cleanName = name.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    final guestId = 'guest_${DateTime.now().millisecondsSinceEpoch}_$cleanName';
    final player = TeamPlayer(
      uid: guestId,
      name: name.trim(),
      role: role,
      isGuest: true,
    );
    await addPlayer(teamId, player);
    return player;
  }

  Future<void> updatePlayerName(String teamId, String playerUid, String newName) async {
    final cleanName = newName.trim();
    await _playersCol(teamId).doc(playerUid).update({'name': cleanName});

    // Squad edits (rename a guest) update the snapshot only for matches that have not started.
    try {
      final scheduledSnapA = await _firestore
          .collection('matches')
          .where('team_a_id', isEqualTo: teamId)
          .where('status', isEqualTo: 'scheduled')
          .get();

      for (final doc in scheduledSnapA.docs) {
        final players = (doc.data()['players'] as Map<dynamic, dynamic>?) ?? {};
        if (players.containsKey(playerUid)) {
          final updated = Map<String, dynamic>.from(players);
          final pMap = Map<String, dynamic>.from(updated[playerUid] as Map);
          pMap['name'] = cleanName;
          updated[playerUid] = pMap;
          await doc.reference.update({'players': updated});
        }
      }

      final scheduledSnapB = await _firestore
          .collection('matches')
          .where('team_b_id', isEqualTo: teamId)
          .where('status', isEqualTo: 'scheduled')
          .get();

      for (final doc in scheduledSnapB.docs) {
        final players = (doc.data()['players'] as Map<dynamic, dynamic>?) ?? {};
        if (players.containsKey(playerUid)) {
          final updated = Map<String, dynamic>.from(players);
          final pMap = Map<String, dynamic>.from(updated[playerUid] as Map);
          pMap['name'] = cleanName;
          updated[playerUid] = pMap;
          await doc.reference.update({'players': updated});
        }
      }
    } catch (_) {}
  }

  Future<void> removePlayer(String teamId, String playerUid) async {
    // Transaction: delete player doc + decrement member_count
    await guardFirestore(
      operation: 'removePlayer (txn)',
      path: 'teams/$teamId/players/$playerUid',
      call: () => _firestore.runTransaction((txn) async {
        final teamRef = _teamDoc(teamId);
        final teamSnap = await txn.get(teamRef);
        final currentCount = teamSnap.data()?['member_count'] as int? ?? 0;

        txn.delete(_playersCol(teamId).doc(playerUid));
        txn.update(teamRef, {
          'member_count': currentCount > 0 ? currentCount - 1 : 0,
          'member_uids': FieldValue.arrayRemove([playerUid]),
        });
      }),
    );
  }

  // ── Join Requests ─────────────────────────────────────────────────

  Stream<List<JoinRequest>> watchJoinRequests(String teamId) {
    return guardFirestoreStream(
      operation: 'watchJoinRequests',
      path: 'teams/$teamId/join_requests',
      stream: () => _joinRequestsCol(teamId)
          .orderBy('created_at', descending: true)
          .snapshots()
          .map((snap) => snap.docs.map(JoinRequest.fromFirestore).toList()),
    );
  }

  Stream<JoinRequest?> watchMyJoinRequest(String teamId, String uid) {
    return guardFirestoreStream(
      operation: 'watchMyJoinRequest',
      path: 'teams/$teamId/join_requests/$uid',
      stream: () => _joinRequestsCol(teamId)
          .doc(uid)
          .snapshots()
          .map((snap) => snap.exists ? JoinRequest.fromFirestore(snap) : null),
    );
  }

  Future<JoinRequest?> getMyJoinRequest(
    String teamId,
    String uid,
  ) async {
    return guardFirestore(
      operation: 'getMyJoinRequest',
      path: 'teams/$teamId/join_requests/$uid',
      call: () async {
        final doc = await _joinRequestsCol(teamId).doc(uid).get();
        if (!doc.exists) return null;
        return JoinRequest.fromFirestore(doc);
      },
    );
  }

  static const int maxRosterSize = 25;

  /// Admin directly adds a player by UID, display name, avatar, and player code.
  /// Prevents duplicates and verifies max roster capacity.
  Future<void> addPlayerByAdmin(
    String teamId, {
    required String uid,
    required String name,
    String? avatarUrl,
    String? playerCode,
    String role = 'All-rounder',
  }) async {
    final alreadyIn = await isPlayerInTeam(teamId, uid);
    if (alreadyIn) {
      throw Exception('Player is already on this team roster.');
    }

    await guardFirestore(
      operation: 'addPlayerByAdmin (txn)',
      path: 'teams/$teamId/players/$uid',
      call: () => _firestore.runTransaction((txn) async {
        final teamRef = _teamDoc(teamId);
        final teamSnap = await txn.get(teamRef);
        final currentCount = teamSnap.data()?['member_count'] as int? ?? 0;
        if (currentCount >= maxRosterSize) {
          throw Exception('Team roster is full (max $maxRosterSize players).');
        }

        final player = TeamPlayer(
          uid: uid,
          name: name.trim(),
          role: role,
          isGuest: false,
          avatarUrl: avatarUrl,
          playerCode: playerCode,
          joinedAt: DateTime.now(),
        );

        txn.set(_playersCol(teamId).doc(uid), player.toFirestore());
        txn.update(teamRef, {'member_count': currentCount + 1});
      }),
    );
  }

  // ── Team Invites ──────────────────────────────────────────────────

  Stream<TeamInvite?> watchTeamInvite(String code) {
    return guardFirestoreStream(
      operation: 'watchTeamInvite',
      path: 'team_invites/$code',
      stream: () => _teamInvitesCol
          .doc(code)
          .snapshots()
          .map((snap) => snap.exists ? TeamInvite.fromFirestore(snap) : null),
    );
  }

  Future<TeamInvite?> getTeamInvite(String code) async {
    return guardFirestore(
      operation: 'getTeamInvite',
      path: 'team_invites/$code',
      call: () async {
        final doc = await _teamInvitesCol.doc(code).get();
        if (!doc.exists) return null;
        return TeamInvite.fromFirestore(doc);
      },
    );
  }

  Future<TeamInvite> getOrCreateTeamInvite(String teamId, String adminUid) async {
    final team = await getTeam(teamId);
    if (team.inviteCode != null && team.inviteCode!.isNotEmpty) {
      final existing = await getTeamInvite(team.inviteCode!);
      if (existing != null) {
        return existing;
      }
    }
    return regenerateInviteCode(teamId, adminUid);
  }

  Future<TeamInvite> regenerateInviteCode(String teamId, String adminUid) async {
    final team = await getTeam(teamId);
    final oldCode = team.inviteCode;
    final newCode = CodeUtils.generateInviteCode();

    final newInvite = TeamInvite(
      code: newCode,
      teamId: teamId,
      active: true,
      createdBy: adminUid,
      createdAt: DateTime.now(),
      autoApprove: false,
    );

    final batch = _firestore.batch();
    if (oldCode != null && oldCode.isNotEmpty) {
      batch.update(_teamInvitesCol.doc(oldCode), {'active': false});
    }
    batch.set(_teamInvitesCol.doc(newCode), newInvite.toFirestore());
    batch.update(_teamDoc(teamId), {'invite_code': newCode});

    await guardFirestore(
      operation: 'regenerateInviteCode (batch)',
      path: 'teams/$teamId/invite_code',
      call: () => batch.commit(),
    );

    return newInvite;
  }

  Future<void> setInviteActive(String code, bool active) async {
    await guardFirestore(
      operation: 'setInviteActive',
      path: 'team_invites/$code',
      call: () => _teamInvitesCol.doc(code).update({'active': active}),
    );
  }

  Future<void> setInviteExpiry(String code, DateTime? expiresAt) async {
    await guardFirestore(
      operation: 'setInviteExpiry',
      path: 'team_invites/$code',
      call: () => _teamInvitesCol.doc(code).update({
        'expires_at': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
      }),
    );
  }

  Future<InviteResolutionResult> resolveInvite(String rawInput) async {
    final code = CodeUtils.normalizeInviteCode(rawInput);
    if (!CodeUtils.isValidInviteCode(code)) {
      return const InviteResolutionResult(
        status: 'invalid',
        message: 'Invalid invite code format. Expected 6 characters.',
      );
    }

    final inviteDoc = await _teamInvitesCol.doc(code).get();
    if (!inviteDoc.exists) {
      return const InviteResolutionResult(
        status: 'invalid',
        message: 'Team invite code not found.',
      );
    }

    final invite = TeamInvite.fromFirestore(inviteDoc);
    if (!invite.active) {
      return InviteResolutionResult(
        status: 'inactive',
        message: 'This team invite is currently paused.',
        invite: invite,
      );
    }

    if (invite.isExpired) {
      return InviteResolutionResult(
        status: 'expired',
        message: 'This invite link has expired.',
        invite: invite,
      );
    }

    final teamDoc = await _teamDoc(invite.teamId).get();
    if (!teamDoc.exists) {
      return InviteResolutionResult(
        status: 'invalid',
        message: 'Team no longer exists.',
        invite: invite,
      );
    }

    final team = Team.fromFirestore(teamDoc);
    return InviteResolutionResult(
      status: 'valid',
      invite: invite,
      team: team,
    );
  }

  Future<void> sendJoinRequest(String teamId, JoinRequest request) async {
    final alreadyIn = await isPlayerInTeam(teamId, request.uid);
    if (alreadyIn) {
      throw Exception('You are already a member of this team.');
    }
    final existingRequest = await getMyJoinRequest(teamId, request.uid);
    if (existingRequest != null &&
        existingRequest.status == JoinRequestStatus.pending) {
      throw Exception('You already have a pending join request for this team.');
    }

    await guardFirestore(
      operation: 'sendJoinRequest',
      path: 'teams/$teamId/join_requests/${request.uid}',
      payload: request.toFirestore(),
      call: () => _joinRequestsCol(teamId).doc(request.uid).set(request.toFirestore()),
    );
  }

  Future<void> cancelJoinRequest(String teamId, String uid) async {
    await guardFirestore(
      operation: 'cancelJoinRequest',
      path: 'teams/$teamId/join_requests/$uid',
      call: () => _joinRequestsCol(teamId).doc(uid).delete(),
    );
  }

  /// Accept a join request: atomically create player doc, update status,
  /// and increment member_count.
  Future<void> acceptJoinRequest(
    String teamId,
    JoinRequest request,
  ) async {
    await guardFirestore(
      operation: 'acceptJoinRequest (txn)',
      path: 'teams/$teamId/join_requests/${request.uid}',
      call: () => _firestore.runTransaction((txn) async {
        final teamRef = _teamDoc(teamId);
        final teamSnap = await txn.get(teamRef);
        final currentCount = teamSnap.data()?['member_count'] as int? ?? 0;

        // Create the player doc
        final player = TeamPlayer(
          uid: request.uid,
          name: request.requesterName,
        );
        txn.set(
          _playersCol(teamId).doc(request.uid),
          player.toFirestore(),
        );

        // Update the join request status
        txn.update(
          _joinRequestsCol(teamId).doc(request.uid),
          {'status': 'accepted'},
        );

        // Increment member_count and maintain member_uids
        txn.update(teamRef, {
          'member_count': currentCount + 1,
          'member_uids': FieldValue.arrayUnion([request.uid]),
        });
      }),
    );
  }

  Future<void> rejectJoinRequest(String teamId, String uid) async {
    await guardFirestore(
      operation: 'rejectJoinRequest',
      path: 'teams/$teamId/join_requests/$uid',
      call: () => _joinRequestsCol(teamId).doc(uid).update({'status': 'rejected'}),
    );
  }

  // ── User Search ───────────────────────────────────────────────────

  /// Search users by name (prefix match) for the add-player flow.
  /// Includes Player ID and city for duplicate disambiguation.
  /// Never exposes phone numbers or emails.
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    if (query.trim().isEmpty) return [];
    final q = query.trim();
    return guardFirestore(
      operation: 'searchUsers',
      path: 'users?name_prefix=$q',
      call: () async {
        final results = await _firestore
            .collection('users')
            .where('name', isGreaterThanOrEqualTo: q)
            .where('name', isLessThanOrEqualTo: '$q\uf8ff')
            .limit(20)
            .get();
        return results.docs.map((d) {
          final data = d.data();
          return {
            'id': d.id,
            'name': data['name'] as String? ?? '',
            'role': data['role'] as String? ?? '',
            'avatarUrl': data['avatarUrl'] as String?,
            'playerCode': data['player_code'] as String? ?? '',
            'city': data['city'] as String? ?? '',
          };
        }).toList();
      },
    );
  }

  /// Search users by phone from private subcollection.
  /// Note: this requires iterating; in production use Cloud Functions.
  /// For now returns empty – phone search is best-effort.
  Future<List<Map<String, dynamic>>> searchUsersByPhone(String phone) async {
    return [];
  }
}
