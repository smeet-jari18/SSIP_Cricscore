import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CareerStats {
  final int matches;
  final int innings;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final int highestScore;
  final bool highestScoreNotOut;
  final double average;
  final double strikeRate;
  final int fifties;
  final int hundreds;
  final int notOuts;
  final int wickets;
  final int oversBalls;
  final int runsConceded;
  final String bestBowling; // e.g. "3/18" or "-"
  final double economy;
  final int catches;
  final int stumpings;
  final int runOuts;
  final bool hasPlayed;

  const CareerStats({
    this.matches = 0,
    this.innings = 0,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.highestScore = 0,
    this.highestScoreNotOut = false,
    this.average = 0.0,
    this.strikeRate = 0.0,
    this.fifties = 0,
    this.hundreds = 0,
    this.notOuts = 0,
    this.wickets = 0,
    this.oversBalls = 0,
    this.runsConceded = 0,
    this.bestBowling = '-',
    this.economy = 0.0,
    this.catches = 0,
    this.stumpings = 0,
    this.runOuts = 0,
    this.hasPlayed = false,
  });

  int get completedOvers => oversBalls ~/ 6;
  int get remainingBalls => oversBalls % 6;
  double get oversDisplay => completedOvers + (remainingBalls / 10.0);
}

class CareerStatsService {
  final FirebaseFirestore _firestore;

  CareerStatsService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Fetches aggregated career stats for a player using collectionGroup aggregate queries.
  Future<CareerStats> fetchCareerStats({String? uid, String? playerId}) async {
    Query<Map<String, dynamic>> query = _firestore.collectionGroup('player_stats');
    if (uid != null && uid.isNotEmpty) {
      query = query.where('uid', isEqualTo: uid);
    } else if (playerId != null && playerId.isNotEmpty) {
      query = query.where('player_id', isEqualTo: playerId);
    } else {
      return const CareerStats(hasPlayed: false);
    }

    try {
      // 1. Primary aggregates
      final aggSnap = await query.aggregate(
        count(),
        sum('runs'),
        sum('balls'),
        sum('fours'),
        sum('sixes'),
        sum('innings_batted'),
        sum('bowling.wickets'),
        sum('bowling.overs_balls'),
        sum('bowling.runs_conceded'),
        sum('fielding.catches'),
        sum('fielding.stumpings'),
        sum('fielding.run_outs'),
      ).get();

      final matches = aggSnap.count ?? 0;
      if (matches == 0) {
        return const CareerStats(hasPlayed: false);
      }

      final runs = (aggSnap.getSum('runs') as num?)?.toInt() ?? 0;
      final balls = (aggSnap.getSum('balls') as num?)?.toInt() ?? 0;
      final fours = (aggSnap.getSum('fours') as num?)?.toInt() ?? 0;
      final sixes = (aggSnap.getSum('sixes') as num?)?.toInt() ?? 0;
      final innings = (aggSnap.getSum('innings_batted') as num?)?.toInt() ?? 0;
      final wickets = (aggSnap.getSum('bowling.wickets') as num?)?.toInt() ?? 0;
      final oversBalls = (aggSnap.getSum('bowling.overs_balls') as num?)?.toInt() ?? 0;
      final runsConceded = (aggSnap.getSum('bowling.runs_conceded') as num?)?.toInt() ?? 0;
      final catches = (aggSnap.getSum('fielding.catches') as num?)?.toInt() ?? 0;
      final stumpings = (aggSnap.getSum('fielding.stumpings') as num?)?.toInt() ?? 0;
      final runOuts = (aggSnap.getSum('fielding.run_outs') as num?)?.toInt() ?? 0;

      // 2. Count queries: 50s, 100s, notOuts
      int fifties = 0;
      int hundreds = 0;
      int notOuts = 0;
      try {
        final fSnap = await query
            .where('runs', isGreaterThanOrEqualTo: 50)
            .where('runs', isLessThan: 100)
            .count()
            .get();
        fifties = fSnap.count ?? 0;
      } catch (e) {
        debugPrint('CareerStats: fifties query fallback: $e');
      }

      try {
        final hSnap = await query
            .where('runs', isGreaterThanOrEqualTo: 100)
            .count()
            .get();
        hundreds = hSnap.count ?? 0;
      } catch (e) {
        debugPrint('CareerStats: hundreds query fallback: $e');
      }

      try {
        final noSnap = await query.where('not_out', isEqualTo: true).count().get();
        notOuts = noSnap.count ?? 0;
      } catch (e) {
        debugPrint('CareerStats: notOuts query fallback: $e');
      }

      // 3. Best Score (runs desc, limit 1)
      int highestScore = 0;
      bool highestScoreNotOut = false;
      try {
        final bestScoreSnap = await query.orderBy('runs', descending: true).limit(1).get();
        if (bestScoreSnap.docs.isNotEmpty) {
          final data = bestScoreSnap.docs.first.data();
          highestScore = (data['runs'] as num?)?.toInt() ?? 0;
          highestScoreNotOut = data['not_out'] as bool? ?? false;
        }
      } catch (e) {
        debugPrint('CareerStats: bestScore query fallback: $e');
      }

      // 4. Best Bowling (wickets desc, runs_conceded asc, limit 1)
      String bestBowling = '-';
      try {
        final bestBowlingSnap = await query
            .orderBy('bowling.wickets', descending: true)
            .orderBy('bowling.runs_conceded', descending: false)
            .limit(1)
            .get();
        if (bestBowlingSnap.docs.isNotEmpty) {
          final data = bestBowlingSnap.docs.first.data();
          final bMap = data['bowling'] as Map<String, dynamic>?;
          final bw = (bMap?['wickets'] as num?)?.toInt() ?? 0;
          final br = (bMap?['runs_conceded'] as num?)?.toInt() ?? 0;
          if (bw > 0 || (bMap?['overs_balls'] as num? ?? 0) > 0) {
            bestBowling = '$bw/$br';
          }
        }
      } catch (e) {
        debugPrint('CareerStats: bestBowling query fallback: $e');
      }

      // Calculate Derived metrics
      final dismissals = innings - notOuts;
      final average = dismissals > 0
          ? runs / dismissals
          : (innings > 0 ? runs.toDouble() : 0.0);
      final strikeRate = balls > 0 ? (runs / balls) * 100.0 : 0.0;
      final economy = oversBalls > 0 ? (runsConceded / (oversBalls / 6.0)) : 0.0;

      return CareerStats(
        matches: matches,
        innings: innings,
        runs: runs,
        balls: balls,
        fours: fours,
        sixes: sixes,
        highestScore: highestScore,
        highestScoreNotOut: highestScoreNotOut,
        average: double.parse(average.toStringAsFixed(2)),
        strikeRate: double.parse(strikeRate.toStringAsFixed(2)),
        fifties: fifties,
        hundreds: hundreds,
        notOuts: notOuts,
        wickets: wickets,
        oversBalls: oversBalls,
        runsConceded: runsConceded,
        bestBowling: bestBowling,
        economy: double.parse(economy.toStringAsFixed(2)),
        catches: catches,
        stumpings: stumpings,
        runOuts: runOuts,
        hasPlayed: true,
      );
    } catch (e) {
      debugPrint('CareerStats: aggregate failed ($e), falling back to in-memory calculation');
      return _fetchCareerStatsInMemory(query);
    }
  }

  Future<CareerStats> _fetchCareerStatsInMemory(
      Query<Map<String, dynamic>> query) async {
    try {
      final snap = await query.limit(250).get();
      if (snap.docs.isEmpty) {
        return const CareerStats(hasPlayed: false);
      }

      final matches = snap.docs.length;
      int innings = 0;
      int runs = 0;
      int balls = 0;
      int fours = 0;
      int sixes = 0;
      int highestScore = 0;
      bool highestScoreNotOut = false;
      int fifties = 0;
      int hundreds = 0;
      int notOuts = 0;

      int wickets = 0;
      int oversBalls = 0;
      int runsConceded = 0;
      int bestBowlingWickets = -1;
      int bestBowlingRuns = 999999;
      String bestBowling = '-';

      int catches = 0;
      int stumpings = 0;
      int runOuts = 0;

      for (final doc in snap.docs) {
        final d = doc.data();
        final r = (d['runs'] as num?)?.toInt() ?? 0;
        final b = (d['balls'] as num?)?.toInt() ?? 0;
        final f = (d['fours'] as num?)?.toInt() ?? 0;
        final s = (d['sixes'] as num?)?.toInt() ?? 0;
        final inn = (d['innings_batted'] as num?)?.toInt() ?? (b > 0 || r > 0 ? 1 : 0);
        final no = d['not_out'] as bool? ?? false;

        runs += r;
        balls += b;
        fours += f;
        sixes += s;
        innings += inn;

        if (no) notOuts++;
        if (r >= 100) {
          hundreds++;
        } else if (r >= 50) {
          fifties++;
        }

        if (r > highestScore || (r == highestScore && no && !highestScoreNotOut)) {
          highestScore = r;
          highestScoreNotOut = no;
        }

        // Bowling
        final bowling = d['bowling'] as Map<String, dynamic>?;
        if (bowling != null) {
          final w = (bowling['wickets'] as num?)?.toInt() ?? 0;
          final ob = (bowling['overs_balls'] as num?)?.toInt() ?? 0;
          final rc = (bowling['runs_conceded'] as num?)?.toInt() ?? 0;

          wickets += w;
          oversBalls += ob;
          runsConceded += rc;

          if (ob > 0) {
            if (w > bestBowlingWickets ||
                (w == bestBowlingWickets && rc < bestBowlingRuns)) {
              bestBowlingWickets = w;
              bestBowlingRuns = rc;
              bestBowling = '$w/$rc';
            }
          }
        }

        // Fielding
        final fielding = d['fielding'] as Map<String, dynamic>?;
        if (fielding != null) {
          catches += (fielding['catches'] as num?)?.toInt() ?? 0;
          stumpings += (fielding['stumpings'] as num?)?.toInt() ?? 0;
          runOuts += (fielding['run_outs'] as num?)?.toInt() ?? 0;
        }
      }

      final dismissals = innings - notOuts;
      final average = dismissals > 0
          ? runs / dismissals
          : (innings > 0 ? runs.toDouble() : 0.0);
      final strikeRate = balls > 0 ? (runs / balls) * 100.0 : 0.0;
      final economy =
          oversBalls > 0 ? (runsConceded / (oversBalls / 6.0)) : 0.0;

      return CareerStats(
        matches: matches,
        innings: innings,
        runs: runs,
        balls: balls,
        fours: fours,
        sixes: sixes,
        highestScore: highestScore,
        highestScoreNotOut: highestScoreNotOut,
        average: double.parse(average.toStringAsFixed(2)),
        strikeRate: double.parse(strikeRate.toStringAsFixed(2)),
        fifties: fifties,
        hundreds: hundreds,
        notOuts: notOuts,
        wickets: wickets,
        oversBalls: oversBalls,
        runsConceded: runsConceded,
        bestBowling: bestBowling,
        economy: double.parse(economy.toStringAsFixed(2)),
        catches: catches,
        stumpings: stumpings,
        runOuts: runOuts,
        hasPlayed: true,
      );
    } catch (e2) {
      debugPrint('CareerStats: in-memory calculation fallback failed: $e2');
      return const CareerStats(hasPlayed: false);
    }
  }

  /// Fetches paginated match history for a player
  Future<List<Map<String, dynamic>>> fetchPlayerMatchHistory({
    String? uid,
    String? playerId,
    int limit = 10,
    DocumentSnapshot? startAfter,
  }) async {
    Query<Map<String, dynamic>> query = _firestore
        .collectionGroup('player_stats')
        .orderBy('match_date', descending: true);

    if (uid != null && uid.isNotEmpty) {
      query = query.where('uid', isEqualTo: uid);
    } else if (playerId != null && playerId.isNotEmpty) {
      query = query.where('player_id', isEqualTo: playerId);
    } else {
      return [];
    }

    if (startAfter != null) {
      query = query.startAfterDocument(startAfter);
    }
    query = query.limit(limit);

    final snap = await query.get();
    return snap.docs.map((doc) {
      final data = doc.data();
      data['_id'] = doc.id;
      data['_doc'] = doc;
      return data;
    }).toList();
  }
}

final careerStatsServiceProvider = Provider<CareerStatsService>((ref) {
  return CareerStatsService();
});

final userCareerStatsProvider =
    FutureProvider.family<CareerStats, String>((ref, uid) async {
  final service = ref.watch(careerStatsServiceProvider);
  return service.fetchCareerStats(uid: uid);
});

final playerCareerStatsProvider =
    FutureProvider.family<CareerStats, String>((ref, playerId) async {
  final service = ref.watch(careerStatsServiceProvider);
  return service.fetchCareerStats(playerId: playerId);
});

