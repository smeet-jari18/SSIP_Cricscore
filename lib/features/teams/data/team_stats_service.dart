import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TeamStats {
  final int matches;
  final int wins;
  final int losses;
  final int ties;
  final double winPercentage;
  final int highestTotal;
  final int lowestTotal;
  final String topRunScorerName;
  final int topRunScorerRuns;
  final String topWicketTakerName;
  final int topWicketTakerWickets;
  final bool hasPlayed;

  const TeamStats({
    this.matches = 0,
    this.wins = 0,
    this.losses = 0,
    this.ties = 0,
    this.winPercentage = 0.0,
    this.highestTotal = 0,
    this.lowestTotal = 0,
    this.topRunScorerName = '-',
    this.topRunScorerRuns = 0,
    this.topWicketTakerName = '-',
    this.topWicketTakerWickets = 0,
    this.hasPlayed = false,
  });
}

class TeamStatsService {
  final FirebaseFirestore _firestore;

  TeamStatsService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<TeamStats> fetchTeamStats(String teamId) async {
    try {
      // 1. Fetch completed matches where this team participated
      // Matches as Team A
      final teamASnap = await _firestore
          .collection('matches')
          .where('team_a_id', isEqualTo: teamId)
          .where('status', isEqualTo: 'completed')
          .get();

      // Matches as Team B
      final teamBSnap = await _firestore
          .collection('matches')
          .where('team_b_id', isEqualTo: teamId)
          .where('status', isEqualTo: 'completed')
          .get();

      final allMatchDocs = [...teamASnap.docs, ...teamBSnap.docs];
      // Deduplicate by ID
      final Map<String, DocumentSnapshot<Map<String, dynamic>>> uniqueMatches = {
        for (var doc in allMatchDocs) doc.id: doc,
      };

      if (uniqueMatches.isEmpty) {
        return const TeamStats(hasPlayed: false);
      }

      int matches = uniqueMatches.length;
      int wins = 0;
      int losses = 0;
      int ties = 0;
      int highestTotal = 0;
      int lowestTotal = 999999;

      for (final doc in uniqueMatches.values) {
        final data = doc.data() ?? {};
        final res = data['result'] as Map<String, dynamic>?;
        if (res == null) continue;

        final winningTeamId = res['winning_team_id']?.toString();
        final isTied = res['is_tied'] as bool? ?? false;
        final isAbandoned = res['is_abandoned'] as bool? ?? false;

        if (isAbandoned) {
          // not counted as win/loss
        } else if (isTied) {
          ties++;
        } else if (winningTeamId == teamId) {
          wins++;
        } else if (winningTeamId != null && winningTeamId.isNotEmpty) {
          losses++;
        }

        // Totals
        final battingFirstTeamId = data['batting_first_team_id']?.toString() ??
            data['team_a_id']?.toString();
        final isBattingFirst = battingFirstTeamId == teamId;
        final teamRuns = isBattingFirst
            ? (res['innings1_runs'] as num?)?.toInt() ?? 0
            : (res['innings2_runs'] as num?)?.toInt() ?? 0;

        if (teamRuns > highestTotal) highestTotal = teamRuns;
        if (teamRuns < lowestTotal && teamRuns > 0) lowestTotal = teamRuns;
      }

      if (lowestTotal == 999999) lowestTotal = 0;

      final double winPct =
          matches > 0 ? (wins / (wins + losses + ties > 0 ? wins + losses + ties : matches)) * 100.0 : 0.0;

      // 2. Top Run Scorer & Top Wicket Taker from player_stats by team_id
      String topScorerName = '-';
      int topScorerRuns = 0;
      String topBowlerName = '-';
      int topBowlerWickets = 0;

      try {
        final statsSnap = await _firestore
            .collectionGroup('player_stats')
            .where('team_id', isEqualTo: teamId)
            .get();

        final Map<String, int> playerRuns = {};
        final Map<String, int> playerWickets = {};
        final Map<String, String> playerNames = {};

        for (final doc in statsSnap.docs) {
          final data = doc.data();
          final pid = data['player_id']?.toString() ?? doc.id;
          final pname = data['player_name']?.toString() ?? 'Player';
          playerNames[pid] = pname;

          final r = (data['runs'] as num?)?.toInt() ?? 0;
          playerRuns[pid] = (playerRuns[pid] ?? 0) + r;

          final bMap = data['bowling'] as Map<String, dynamic>?;
          final w = (bMap?['wickets'] as num?)?.toInt() ?? 0;
          playerWickets[pid] = (playerWickets[pid] ?? 0) + w;
        }

        // Top scorer
        if (playerRuns.isNotEmpty) {
          final sortedRuns = playerRuns.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final topR = sortedRuns.first;
          topScorerName = playerNames[topR.key] ?? 'Player';
          topScorerRuns = topR.value;
        }

        // Top bowler
        if (playerWickets.isNotEmpty) {
          final sortedWickets = playerWickets.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          final topW = sortedWickets.first;
          topBowlerName = playerNames[topW.key] ?? 'Player';
          topBowlerWickets = topW.value;
        }
      } catch (_) {}

      return TeamStats(
        matches: matches,
        wins: wins,
        losses: losses,
        ties: ties,
        winPercentage: double.parse(winPct.toStringAsFixed(1)),
        highestTotal: highestTotal,
        lowestTotal: lowestTotal,
        topRunScorerName: topScorerName,
        topRunScorerRuns: topScorerRuns,
        topWicketTakerName: topBowlerName,
        topWicketTakerWickets: topBowlerWickets,
        hasPlayed: true,
      );
    } catch (e) {
      rethrow;
    }
  }
}

final teamStatsServiceProvider = Provider<TeamStatsService>((ref) {
  return TeamStatsService();
});

final teamStatsProvider =
    FutureProvider.family<TeamStats, String>((ref, teamId) async {
  final service = ref.watch(teamStatsServiceProvider);
  return service.fetchTeamStats(teamId);
});

