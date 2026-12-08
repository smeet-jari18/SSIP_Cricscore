import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/models/match_result.dart';

class PlayerMatchPoints {
  final String playerId;
  final String playerName;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final int wickets;
  final int runsConceded;
  final int maidens;
  final double overs;
  final int totalPoints;
  final String pointsBreakdown;

  const PlayerMatchPoints({
    required this.playerId,
    required this.playerName,
    required this.runs,
    required this.balls,
    required this.fours,
    required this.sixes,
    required this.wickets,
    required this.runsConceded,
    required this.maidens,
    required this.overs,
    required this.totalPoints,
    required this.pointsBreakdown,
  });
}

class MatchResultCalculator {
  /// Computes the official match result based on scores, wickets, and balls.
  static MatchResult computeResult({
    required String teamAId,
    required String teamAName,
    required String teamBId,
    required String teamBName,
    required String battingFirstTeamId,
    required int innings1Runs,
    required int innings1Wickets,
    required double innings1Overs,
    required int innings1LegalBalls,
    required int innings2Runs,
    required int innings2Wickets,
    required double innings2Overs,
    required int innings2LegalBalls,
    required int maxOvers,
    required int playersInXI,
    bool isAbandoned = false,
    String? abandonReason,
    DateTime? completedAt,
    String? playerOfTheMatch,
    String? playerOfTheMatchReason,
  }) {
    final effectiveCompletedAt = completedAt ?? DateTime.now();

    final isTeamABattingFirst = battingFirstTeamId == teamAId;
    final teamBattingFirstId = isTeamABattingFirst ? teamAId : teamBId;
    final teamBattingFirstName = isTeamABattingFirst ? teamAName : teamBName;
    final teamBattingSecondId = isTeamABattingFirst ? teamBId : teamAId;
    final teamBattingSecondName = isTeamABattingFirst ? teamBName : teamAName;

    final teamAScore = isTeamABattingFirst
        ? '$innings1Runs/$innings1Wickets ($innings1Overs ov)'
        : '$innings2Runs/$innings2Wickets ($innings2Overs ov)';
    final teamBScore = isTeamABattingFirst
        ? '$innings2Runs/$innings2Wickets ($innings2Overs ov)'
        : '$innings1Runs/$innings1Wickets ($innings1Overs ov)';

    // 1. Abandoned / No Result
    if (isAbandoned) {
      final summary = formatSummary(
        winnerTeamName: '',
        type: 'no_result',
        reason: abandonReason,
      );
      return MatchResult(
        type: 'no_result',
        winnerTeamId: null,
        winnerTeamName: null,
        margin: null,
        marginUnit: null,
        ballsLeft: null,
        summaryText: summary,
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        completedAt: effectiveCompletedAt,
        reason: abandonReason,
        playerOfTheMatch: playerOfTheMatch,
        playerOfTheMatchReason: playerOfTheMatchReason,
      );
    }

    // 2. Chased target (team batting second wins)
    if (innings2Runs > innings1Runs) {
      final maxWickets = (playersInXI > 1 ? playersInXI : 11) - 1;
      final wicketsInHand = maxWickets - innings2Wickets;
      final totalBalls = maxOvers * 6;
      final ballsLeft = (totalBalls - innings2LegalBalls).clamp(0, totalBalls);
      final margin = wicketsInHand < 0 ? 0 : wicketsInHand;

      final summary = formatSummary(
        winnerTeamName: teamBattingSecondName,
        type: 'wickets',
        margin: margin,
        ballsLeft: ballsLeft,
      );

      return MatchResult(
        type: 'wickets',
        winnerTeamId: teamBattingSecondId,
        winnerTeamName: teamBattingSecondName,
        margin: margin,
        marginUnit: 'wickets',
        ballsLeft: ballsLeft,
        summaryText: summary,
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        completedAt: effectiveCompletedAt,
        playerOfTheMatch: playerOfTheMatch,
        playerOfTheMatchReason: playerOfTheMatchReason,
      );
    }

    // 3. Defended total (team batting first wins)
    if (innings1Runs > innings2Runs) {
      final margin = innings1Runs - innings2Runs;
      final summary = formatSummary(
        winnerTeamName: teamBattingFirstName,
        type: 'runs',
        margin: margin,
      );

      return MatchResult(
        type: 'runs',
        winnerTeamId: teamBattingFirstId,
        winnerTeamName: teamBattingFirstName,
        margin: margin,
        marginUnit: 'runs',
        ballsLeft: null,
        summaryText: summary,
        teamAScore: teamAScore,
        teamBScore: teamBScore,
        completedAt: effectiveCompletedAt,
        playerOfTheMatch: playerOfTheMatch,
        playerOfTheMatchReason: playerOfTheMatchReason,
      );
    }

    // 4. Equal scores (Tie)
    return MatchResult(
      type: 'tie',
      winnerTeamId: null,
      winnerTeamName: null,
      margin: 0,
      marginUnit: null,
      ballsLeft: null,
      summaryText: 'Match tied',
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      completedAt: effectiveCompletedAt,
      playerOfTheMatch: playerOfTheMatch,
      playerOfTheMatchReason: playerOfTheMatchReason,
    );
  }

  /// Formats exact result text:
  /// - Batting first team wins: "`<Winner Team>` won by N runs"
  /// - Batting second team wins: "`<Winner Team>` won by N wickets" (and "(B balls left)" where ballsLeft > 0)
  /// - Tie: "Match tied"
  /// - No result: "No result" (or "No result ($reason)")
  static String formatSummary({
    required String winnerTeamName,
    required String type, // 'runs' | 'wickets' | 'tie' | 'no_result'
    int? margin,
    int? ballsLeft,
    String? reason,
  }) {
    if (type == 'no_result') {
      return (reason != null && reason.trim().isNotEmpty)
          ? 'No result ($reason)'
          : 'No result';
    }
    if (type == 'tie') {
      return 'Match tied';
    }
    final name = winnerTeamName.trim().isNotEmpty ? winnerTeamName.trim() : 'Winner';
    if (type == 'wickets') {
      final marginStr = margin != null ? '$margin ${margin == 1 ? 'wicket' : 'wickets'}' : 'wickets';
      final ballsStr = (ballsLeft != null && ballsLeft > 0) ? ' ($ballsLeft balls left)' : '';
      return '$name won by $marginStr$ballsStr';
    }
    final marginStr = margin != null ? '$margin ${margin == 1 ? 'run' : 'runs'}' : 'runs';
    return '$name won by $marginStr';
  }

  /// Checks if a result summary string contains generic labels
  static bool isGenericSummary(String? summary) {
    if (summary == null || summary.trim().isEmpty) return true;
    final lower = summary.toLowerCase().trim();
    final legacyDef = ['defending', 'team'].join(' ');
    final legacyChs = ['chasing', 'team'].join(' ');
    return lower.contains(legacyDef) ||
        lower.contains(legacyChs) ||
        lower.contains('team chased target') ||
        lower.contains('team a') ||
        lower.contains('team b') ||
        lower == 'match completed';
  }

  /// Rebuilds MatchResult from Firestore match document data if summary text is missing or generic
  static MatchResult rebuildFromData(Map<dynamic, dynamic> data, {String matchId = ''}) {
    final rawTeamA = data['team_a_name']?.toString().trim();
    final rawTeamB = data['team_b_name']?.toString().trim();
    final teamAName = (rawTeamA != null && rawTeamA.isNotEmpty) ? rawTeamA : 'Team A';
    final teamBName = (rawTeamB != null && rawTeamB.isNotEmpty) ? rawTeamB : 'Team B';
    final teamAId = data['team_a_id']?.toString() ?? 'team_a';
    final teamBId = data['team_b_id']?.toString() ?? 'team_b';
    final battingFirstId = data['batting_first_team_id']?.toString() ?? teamAId;

    final inn1Map = data['innings1_summary'] as Map?;
    final inn2Map = data['current_summary'] as Map?;

    int inn1Runs = (inn1Map?['score'] as num?)?.toInt() ?? 0;
    int inn1Wickets = (inn1Map?['wickets'] as num?)?.toInt() ?? 0;
    double inn1Overs = (inn1Map?['overs'] as num?)?.toDouble() ?? 0.0;
    int inn1LegalBalls = (inn1Overs.truncate() * 6) + ((inn1Overs * 10).round() % 10);

    int inn2Runs = (inn2Map?['score'] as num?)?.toInt() ?? 0;
    int inn2Wickets = (inn2Map?['wickets'] as num?)?.toInt() ?? 0;
    double inn2Overs = (inn2Map?['overs'] as num?)?.toDouble() ?? 0.0;
    int inn2LegalBalls = (inn2Overs.truncate() * 6) + ((inn2Overs * 10).round() % 10);

    final rawRes = data['result'];
    String? playerOfTheMatch;
    String? playerOfTheMatchReason;
    String? existingReason;
    String? existingType;
    int? existingMargin;
    int? existingBallsLeft;

    if (rawRes is Map) {
      playerOfTheMatch = rawRes['player_of_the_match']?.toString();
      playerOfTheMatchReason = rawRes['player_of_the_match_reason']?.toString();
      existingReason = rawRes['reason']?.toString();
      existingType = rawRes['type']?.toString();
      existingMargin = (rawRes['margin'] as num?)?.toInt();
      existingBallsLeft = (rawRes['balls_left'] as num?)?.toInt();

      if (inn1Runs == 0 && inn2Runs == 0) {
        final teamAScoreStr = rawRes['team_a_score']?.toString() ?? '';
        final teamBScoreStr = rawRes['team_b_score']?.toString() ?? '';
        final runsA = _extractRuns(teamAScoreStr);
        final runsB = _extractRuns(teamBScoreStr);
        final isTeamABattingFirst = battingFirstId == teamAId;
        inn1Runs = isTeamABattingFirst ? runsA : runsB;
        inn2Runs = isTeamABattingFirst ? runsB : runsA;
      }
    }

    if (existingType == 'runs' && existingMargin != null && existingMargin > 0) {
      final isTeamABattingFirst = battingFirstId == teamAId;
      final winnerId = isTeamABattingFirst ? teamAId : teamBId;
      final winnerName = isTeamABattingFirst ? teamAName : teamBName;
      final summary = formatSummary(
        winnerTeamName: winnerName,
        type: 'runs',
        margin: existingMargin,
      );
      return MatchResult(
        type: 'runs',
        winnerTeamId: winnerId,
        winnerTeamName: winnerName,
        margin: existingMargin,
        marginUnit: 'runs',
        ballsLeft: null,
        summaryText: summary,
        teamAScore: rawRes is Map ? (rawRes['team_a_score']?.toString() ?? '') : '',
        teamBScore: rawRes is Map ? (rawRes['team_b_score']?.toString() ?? '') : '',
        completedAt: DateTime.now(),
        playerOfTheMatch: playerOfTheMatch,
        playerOfTheMatchReason: playerOfTheMatchReason,
      );
    }

    if (existingType == 'wickets' && existingMargin != null) {
      final isTeamABattingFirst = battingFirstId == teamAId;
      final winnerId = isTeamABattingFirst ? teamBId : teamAId;
      final winnerName = isTeamABattingFirst ? teamBName : teamAName;
      final summary = formatSummary(
        winnerTeamName: winnerName,
        type: 'wickets',
        margin: existingMargin,
        ballsLeft: existingBallsLeft,
      );
      return MatchResult(
        type: 'wickets',
        winnerTeamId: winnerId,
        winnerTeamName: winnerName,
        margin: existingMargin,
        marginUnit: 'wickets',
        ballsLeft: existingBallsLeft,
        summaryText: summary,
        teamAScore: rawRes is Map ? (rawRes['team_a_score']?.toString() ?? '') : '',
        teamBScore: rawRes is Map ? (rawRes['team_b_score']?.toString() ?? '') : '',
        completedAt: DateTime.now(),
        playerOfTheMatch: playerOfTheMatch,
        playerOfTheMatchReason: playerOfTheMatchReason,
      );
    }

    final maxOvers = (data['overs'] as num?)?.toInt() ?? 20;

    return computeResult(
      teamAId: teamAId,
      teamAName: teamAName,
      teamBId: teamBId,
      teamBName: teamBName,
      battingFirstTeamId: battingFirstId,
      innings1Runs: inn1Runs,
      innings1Wickets: inn1Wickets,
      innings1Overs: inn1Overs,
      innings1LegalBalls: inn1LegalBalls,
      innings2Runs: inn2Runs,
      innings2Wickets: inn2Wickets,
      innings2Overs: inn2Overs,
      innings2LegalBalls: inn2LegalBalls,
      maxOvers: maxOvers > 0 ? maxOvers : 20,
      playersInXI: 11,
      isAbandoned: existingReason != null && inn1Runs == 0 && inn2Runs == 0,
      abandonReason: existingReason,
      playerOfTheMatch: playerOfTheMatch,
      playerOfTheMatchReason: playerOfTheMatchReason,
    );
  }

  static int _extractRuns(String scoreStr) {
    if (scoreStr.isEmpty) return 0;
    final slashIdx = scoreStr.indexOf('/');
    if (slashIdx > 0) {
      return int.tryParse(scoreStr.substring(0, slashIdx).trim()) ?? 0;
    }
    final spaceIdx = scoreStr.indexOf(' ');
    if (spaceIdx > 0) {
      return int.tryParse(scoreStr.substring(0, spaceIdx).trim()) ?? 0;
    }
    return int.tryParse(scoreStr.trim()) ?? 0;
  }

  /// Calculates Player of the Match suggestions using fantasy points formula:
  /// - Runs: 1 pt each
  /// - Fours: 1 pt each
  /// - Sixes: 2 pts each
  /// - Wickets: 20 pts each
  /// - Maidens: 10 pts each
  static List<PlayerMatchPoints> calculatePlayerPoints({
    required Map<String, BatterStats> allBattingStats,
    required Map<String, BowlerStats> allBowlingStats,
    required Map<String, String> playerNames,
  }) {
    final allPlayerIds = <String>{
      ...allBattingStats.keys,
      ...allBowlingStats.keys,
    };

    final List<PlayerMatchPoints> pointsList = [];

    for (final playerId in allPlayerIds) {
      final batter = allBattingStats[playerId];
      final bowler = allBowlingStats[playerId];

      final runs = batter?.runs ?? 0;
      final balls = batter?.balls ?? 0;
      final fours = batter?.fours ?? 0;
      final sixes = batter?.sixes ?? 0;

      final wickets = bowler?.wickets ?? 0;
      final runsConceded = bowler?.runsConceded ?? 0;
      final maidens = bowler?.maidens ?? 0;
      final overs = bowler?.oversDisplay ?? 0.0;

      final battingPoints = (runs * 1) + (fours * 1) + (sixes * 2);
      final bowlingPoints = (wickets * 20) + (maidens * 10);
      final totalPoints = battingPoints + bowlingPoints;

      final List<String> parts = [];
      if (runs > 0 || balls > 0) {
        parts.add('$runs runs ($balls b)');
      }
      if (wickets > 0 || overs > 0) {
        parts.add('$wickets/$runsConceded ($overs ov)');
      }
      final breakdown = parts.isNotEmpty ? parts.join(' & ') : '$totalPoints pts';

      pointsList.add(
        PlayerMatchPoints(
          playerId: playerId,
          playerName: playerNames[playerId] ?? playerId,
          runs: runs,
          balls: balls,
          fours: fours,
          sixes: sixes,
          wickets: wickets,
          runsConceded: runsConceded,
          maidens: maidens,
          overs: overs,
          totalPoints: totalPoints,
          pointsBreakdown: breakdown,
        ),
      );
    }

    pointsList.sort((a, b) => b.totalPoints.compareTo(a.totalPoints));
    return pointsList;
  }
}
