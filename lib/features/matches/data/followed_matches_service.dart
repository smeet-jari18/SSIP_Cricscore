import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';

class InAppNotification {
  final String id;
  final String matchId;
  final String title;
  final String message;
  final DateTime timestamp;
  final String type; // 'wicket' | 'milestone' | 'result' | 'start'

  const InAppNotification({
    required this.id,
    required this.matchId,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.type,
  });
}

class FollowedMatchesService {
  final FirebaseFirestore _firestore;

  FollowedMatchesService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _userFollowedCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('followed_matches');

  Future<void> toggleFollow(String uid, String matchId) async {
    final docRef = _userFollowedCol(uid).doc(matchId);
    final doc = await docRef.get();
    if (doc.exists) {
      await docRef.delete();
    } else {
      await docRef.set({
        'match_id': matchId,
        'created_at': FieldValue.serverTimestamp(),
      });
    }
  }

  Stream<bool> watchIsFollowing(String? uid, String matchId) {
    if (uid == null || uid.isEmpty) return Stream.value(false);
    return _userFollowedCol(uid)
        .doc(matchId)
        .snapshots()
        .map((snap) => snap.exists);
  }

  Stream<List<String>> watchFollowedMatchIds(String? uid) {
    if (uid == null || uid.isEmpty) return Stream.value([]);
    return _userFollowedCol(uid)
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toList());
  }
}

final followedMatchesServiceProvider = Provider<FollowedMatchesService>((ref) {
  return FollowedMatchesService();
});

final isFollowingMatchProvider =
    StreamProvider.family<bool, String>((ref, matchId) {
  final user = ref.watch(authStateProvider).value;
  return ref
      .watch(followedMatchesServiceProvider)
      .watchIsFollowing(user?.uid, matchId);
});

final followedMatchIdsProvider = StreamProvider<List<String>>((ref) {
  final user = ref.watch(authStateProvider).value;
  return ref
      .watch(followedMatchesServiceProvider)
      .watchFollowedMatchIds(user?.uid);
});

/// Client-side in-app notifications notifier for followed live matches
class InAppNotificationNotifier extends Notifier<List<InAppNotification>> {
  final Map<String, CricketMatch> _previousMatchStates = {};

  @override
  List<InAppNotification> build() {
    return [];
  }

  void processMatchUpdate(CricketMatch match) {
    final prev = _previousMatchStates[match.id];
    _previousMatchStates[match.id] = match;

    if (prev == null) return;

    final now = DateTime.now();

    // 1. Match started
    if (prev.status != 'live' && match.status == 'live') {
      _addNotification(InAppNotification(
        id: '${match.id}_start_${now.millisecondsSinceEpoch}',
        matchId: match.id,
        title: 'Match Started! 🏏',
        message: '${match.teamAName} vs ${match.teamBName} is now LIVE!',
        timestamp: now,
        type: 'start',
      ));
    }

    // 2. Wicket fallen
    final currWickets = match.currentSummary?.wickets ?? 0;
    final prevWickets = prev.currentSummary?.wickets ?? 0;
    if (currWickets > prevWickets) {
      _addNotification(InAppNotification(
        id: '${match.id}_wicket_${now.millisecondsSinceEpoch}',
        matchId: match.id,
        title: 'Wicket Fallen! 🔴',
        message: 'Wicket down! Score: ${match.currentSummary?.score}/$currWickets in ${match.currentSummary?.overs} ov.',
        timestamp: now,
        type: 'wicket',
      ));
    }

    // 3. Match completed
    if (prev.status != 'completed' && match.status == 'completed') {
      _addNotification(InAppNotification(
        id: '${match.id}_result_${now.millisecondsSinceEpoch}',
        matchId: match.id,
        title: 'Match Result 🏆',
        message: match.result ?? 'Match has completed.',
        timestamp: now,
        type: 'result',
      ));
    }
  }

  void _addNotification(InAppNotification notification) {
    state = [notification, ...state];
  }

  void clearAll() {
    state = [];
  }
}

final inAppNotificationsProvider =
    NotifierProvider<InAppNotificationNotifier, List<InAppNotification>>(
  InAppNotificationNotifier.new,
);

