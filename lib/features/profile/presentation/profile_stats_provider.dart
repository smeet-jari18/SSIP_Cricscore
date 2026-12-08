import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';

class ProfileStats {
  final int teams;
  final int matches;
  final int bookings;

  const ProfileStats({
    required this.teams,
    required this.matches,
    required this.bookings,
  });
}

final profileStatsProvider = FutureProvider.autoDispose<ProfileStats>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) {
    return const ProfileStats(teams: 0, matches: 0, bookings: 0);
  }

  final uid = user.uid;
  final firestore = FirebaseFirestore.instance;

  // 1. Teams count via collectionGroup('players') where uid == my uid
  // (AggregateQuery .count() only, never downloads documents)
  final teamsCountQuery = firestore
      .collectionGroup('players')
      .where('uid', isEqualTo: uid)
      .count();

  // 2. Matches count where participant_uids contains my uid
  final matchesCountQuery = firestore
      .collection('matches')
      .where('participant_uids', arrayContains: uid)
      .count();

  // 3. Bookings count where user_id == my uid
  final bookingsCountQuery = firestore
      .collection('bookings')
      .where('user_id', isEqualTo: uid)
      .count();

  // Lazy backfill: for existing matches where owner_uid or scorer_uid is me,
  // add my uid to participant_uids lazily once.
  _lazyBackfillParticipantUid(firestore, uid);

  final results = await Future.wait([
    teamsCountQuery.get().then((res) => res.count ?? 0),
    matchesCountQuery.get().then((res) => res.count ?? 0),
    bookingsCountQuery.get().then((res) => res.count ?? 0).catchError((_) => 0),
  ]);

  return ProfileStats(
    teams: results[0],
    matches: results[1],
    bookings: results[2],
  );
});

void _lazyBackfillParticipantUid(FirebaseFirestore firestore, String uid) async {
  try {
    // Check recent matches owned by me
    final ownedSnap = await firestore
        .collection('matches')
        .where('owner_uid', isEqualTo: uid)
        .limit(20)
        .get();

    for (final doc in ownedSnap.docs) {
      final data = doc.data();
      final participants = (data['participant_uids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          <String>[];
      if (!participants.contains(uid)) {
        final updated = {...participants, uid}.toList();
        await doc.reference.update({'participant_uids': updated});
      }
    }

    // Check recent matches scored by me
    final scoredSnap = await firestore
        .collection('matches')
        .where('scorer_uid', isEqualTo: uid)
        .limit(20)
        .get();

    for (final doc in scoredSnap.docs) {
      final data = doc.data();
      final participants = (data['participant_uids'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          <String>[];
      if (!participants.contains(uid)) {
        final updated = {...participants, uid}.toList();
        await doc.reference.update({'participant_uids': updated});
      }
    }
  } catch (_) {
    // Fail silently in background backfill
  }
}
