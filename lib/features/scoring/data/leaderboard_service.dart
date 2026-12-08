import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum LeaderboardCategory {
  mostRuns,
  mostWickets,
  highestScore,
  bestStrikeRate,
  bestEconomy,
}

enum LeaderboardTimeFilter {
  allTime,
  thisMonth,
  thisYear,
}

class LeaderboardEntry {
  final int rank;
  final String playerId;
  final String? uid;
  final String playerName;
  final String teamId;
  final String mainValue;
  final String subValue;
  final bool isPerMatchRecord;

  const LeaderboardEntry({
    required this.rank,
    required this.playerId,
    this.uid,
    required this.playerName,
    required this.teamId,
    required this.mainValue,
    required this.subValue,
    required this.isPerMatchRecord,
  });
}

class LeaderboardService {
  final FirebaseFirestore _firestore;

  LeaderboardService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<List<LeaderboardEntry>> fetchLeaderboard({
    required LeaderboardCategory category,
    LeaderboardTimeFilter timeFilter = LeaderboardTimeFilter.allTime,
    String? teamId,
    int limit = 20,
  }) async {
    final now = DateTime.now();
    DateTime? filterDate;
    if (timeFilter == LeaderboardTimeFilter.thisMonth) {
      filterDate = DateTime(now.year, now.month, 1);
    } else if (timeFilter == LeaderboardTimeFilter.thisYear) {
      filterDate = DateTime(now.year, 1, 1);
    }

    try {
      switch (category) {
        // Career Totals: Most Runs (from players_stats_summary when all-time and no team filter, or player_stats)
        case LeaderboardCategory.mostRuns:
          if (timeFilter == LeaderboardTimeFilter.allTime && (teamId == null || teamId.isEmpty)) {
            try {
              final snap = await _firestore
                  .collection('players_stats_summary')
                  .orderBy('runs', descending: true)
                  .limit(limit)
                  .get();

              if (snap.docs.isNotEmpty) {
                return snap.docs.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final data = entry.value.data();
                  final runs = (data['runs'] as num?)?.toInt() ?? 0;
                  final matches = (data['matches'] as num?)?.toInt() ?? 0;
                  final hs = (data['highest_score'] as num?)?.toInt() ?? 0;
                  return LeaderboardEntry(
                    rank: idx,
                    playerId: data['uid']?.toString() ?? entry.value.id,
                    uid: data['uid']?.toString(),
                    playerName: data['name']?.toString() ?? 'Player',
                    teamId: '',
                    mainValue: '$runs runs',
                    subValue: '$matches matches • HS: $hs',
                    isPerMatchRecord: false,
                  );
                }).toList();
              }
            } catch (e) {
              debugPrint('Leaderboard: players_stats_summary mostRuns error: $e');
            }
          }

          // Fallback / Filtered by team/date on collectionGroup('player_stats')
          return _fetchFromPlayerStats(
            orderByField: 'runs',
            descending: true,
            filterDate: filterDate,
            teamId: teamId,
            limit: limit,
            formatMain: (d) => '${(d['runs'] as num?)?.toInt() ?? 0} runs',
            formatSub: (d) =>
                '${d['balls'] ?? 0} balls • SR: ${d['batting_strike_rate'] ?? 0.0}',
            isPerMatch: false,
          );

        // Career Totals: Most Wickets
        case LeaderboardCategory.mostWickets:
          if (timeFilter == LeaderboardTimeFilter.allTime && (teamId == null || teamId.isEmpty)) {
            try {
              final snap = await _firestore
                  .collection('players_stats_summary')
                  .orderBy('wickets', descending: true)
                  .limit(limit)
                  .get();

              if (snap.docs.isNotEmpty) {
                return snap.docs.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final data = entry.value.data();
                  final wkts = (data['wickets'] as num?)?.toInt() ?? 0;
                  final matches = (data['matches'] as num?)?.toInt() ?? 0;
                  final maidens = (data['maidens'] as num?)?.toInt() ?? 0;
                  return LeaderboardEntry(
                    rank: idx,
                    playerId: data['uid']?.toString() ?? entry.value.id,
                    uid: data['uid']?.toString(),
                    playerName: data['name']?.toString() ?? 'Player',
                    teamId: '',
                    mainValue: '$wkts wkts',
                    subValue: '$matches matches • $maidens maidens',
                    isPerMatchRecord: false,
                  );
                }).toList();
              }
            } catch (e) {
              debugPrint('Leaderboard: players_stats_summary mostWickets error: $e');
            }
          }

          return _fetchFromPlayerStats(
            orderByField: 'bowling.wickets',
            descending: true,
            filterDate: filterDate,
            teamId: teamId,
            limit: limit,
            formatMain: (d) {
              final b = d['bowling'] as Map<String, dynamic>?;
              return '${(b?['wickets'] as num?)?.toInt() ?? 0} wkts';
            },
            formatSub: (d) {
              final b = d['bowling'] as Map<String, dynamic>?;
              final runs = (b?['runs_conceded'] as num?)?.toInt() ?? 0;
              final econ = (b?['economy'] as num?)?.toDouble() ?? 0.0;
              return '$runs runs • Econ: $econ';
            },
            isPerMatch: false,
          );

        // Per-Match Record: Highest Score
        case LeaderboardCategory.highestScore:
          return _fetchFromPlayerStats(
            orderByField: 'runs',
            descending: true,
            filterDate: filterDate,
            teamId: teamId,
            limit: limit,
            formatMain: (d) {
              final r = (d['runs'] as num?)?.toInt() ?? 0;
              final notOut = d['not_out'] as bool? ?? false;
              return '$r${notOut ? '*' : ''} runs';
            },
            formatSub: (d) =>
                '${d['balls'] ?? 0} balls • SR: ${d['batting_strike_rate'] ?? 0.0}',
            isPerMatch: true,
          );

        // Per-Match Record: Best Strike Rate (min 20 balls)
        case LeaderboardCategory.bestStrikeRate:
          return _fetchFromPlayerStats(
            orderByField: 'batting_strike_rate',
            descending: true,
            filterDate: filterDate,
            teamId: teamId,
            minBalls: 20,
            limit: limit,
            formatMain: (d) =>
                '${(d['batting_strike_rate'] as num?)?.toDouble() ?? 0.0} SR',
            formatSub: (d) =>
                '${d['runs'] ?? 0} runs (${d['balls'] ?? 0} balls)',
            isPerMatch: true,
          );

        // Per-Match Record: Best Economy (min 12 legal balls / 2 overs)
        case LeaderboardCategory.bestEconomy:
          return _fetchFromPlayerStats(
            orderByField: 'bowling.economy',
            descending: false,
            filterDate: filterDate,
            teamId: teamId,
            minOversBalls: 12,
            limit: limit,
            formatMain: (d) {
              final b = d['bowling'] as Map<String, dynamic>?;
              return '${(b?['economy'] as num?)?.toDouble() ?? 0.0} Econ';
            },
            formatSub: (d) {
              final b = d['bowling'] as Map<String, dynamic>?;
              final w = b?['wickets'] ?? 0;
              final r = b?['runs_conceded'] ?? 0;
              final balls = (b?['overs_balls'] as num?)?.toInt() ?? 0;
              final overs = '${balls ~/ 6}.${balls % 6} ov';
              return '$w/$r ($overs)';
            },
            isPerMatch: true,
          );
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<LeaderboardEntry>> _fetchFromPlayerStats({
    required String orderByField,
    required bool descending,
    DateTime? filterDate,
    String? teamId,
    int? minBalls,
    int? minOversBalls,
    required int limit,
    required String Function(Map<String, dynamic>) formatMain,
    required String Function(Map<String, dynamic>) formatSub,
    required bool isPerMatch,
  }) async {
    try {
      // Query player_stats safely without causing Firestore inequality ordering conflicts
      Query<Map<String, dynamic>> query =
          _firestore.collectionGroup('player_stats');

      if (teamId != null && teamId.isNotEmpty) {
        query = query.where('team_id', isEqualTo: teamId);
      }

      // If no inequality conflict exists, we can try orderBy with limit
      final snap = await query.limit(200).get();
      final docs = snap.docs.map((d) {
        final data = d.data();
        data['_id'] = d.id;
        return data;
      }).toList();

      // Filter in Dart memory safely
      final filtered = docs.where((data) {
        if (filterDate != null) {
          final md = data['match_date'];
          if (md is String) {
            final parsed = DateTime.tryParse(md);
            if (parsed != null && parsed.isBefore(filterDate)) return false;
          }
        }
        if (minBalls != null) {
          final balls = (data['balls'] as num?)?.toInt() ?? 0;
          if (balls < minBalls) return false;
        }
        if (minOversBalls != null) {
          final b = data['bowling'] as Map<String, dynamic>?;
          final ob = (b?['overs_balls'] as num?)?.toInt() ?? 0;
          if (ob < minOversBalls) return false;
        }
        return true;
      }).toList();

      // Sort in Dart memory safely
      filtered.sort((a, b) {
        final valA = _extractSortValue(a, orderByField);
        final valB = _extractSortValue(b, orderByField);
        return descending ? valB.compareTo(valA) : valA.compareTo(valB);
      });

      final sliced = filtered.take(limit).toList();
      return sliced.asMap().entries.map((entry) {
        final idx = entry.key + 1;
        final data = entry.value;
        return LeaderboardEntry(
          rank: idx,
          playerId: data['player_id']?.toString() ?? (data['_id']?.toString() ?? 'unknown'),
          uid: data['uid']?.toString(),
          playerName: data['player_name']?.toString() ?? 'Player',
          teamId: data['team_id']?.toString() ?? '',
          mainValue: formatMain(data),
          subValue: formatSub(data),
          isPerMatchRecord: isPerMatch,
        );
      }).toList();
    } catch (e) {
      debugPrint('Leaderboard: _fetchFromPlayerStats error: $e');
      return [];
    }
  }

  num _extractSortValue(Map<String, dynamic> data, String field) {
    if (field.startsWith('bowling.')) {
      final sub = field.substring('bowling.'.length);
      final b = data['bowling'] as Map<String, dynamic>?;
      return (b?[sub] as num?) ?? 0;
    }
    return (data[field] as num?) ?? 0;
  }
}

final leaderboardServiceProvider = Provider<LeaderboardService>((ref) {
  return LeaderboardService();
});

