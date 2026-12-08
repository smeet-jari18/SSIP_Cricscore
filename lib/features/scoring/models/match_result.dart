import 'package:cloud_firestore/cloud_firestore.dart';

class MatchResult {
  final String type; // 'runs' | 'wickets' | 'tie' | 'no_result'
  final String? winnerTeamId;
  final String? winnerTeamName;
  final int? margin;
  final String? marginUnit; // 'runs' | 'wickets' | null
  final int? ballsLeft;
  final String summaryText;
  final String teamAScore;
  final String teamBScore;
  final DateTime completedAt;
  final String? reason;
  final String? playerOfTheMatch;
  final String? playerOfTheMatchReason;

  const MatchResult({
    required this.type,
    this.winnerTeamId,
    this.winnerTeamName,
    this.margin,
    this.marginUnit,
    this.ballsLeft,
    required this.summaryText,
    required this.teamAScore,
    required this.teamBScore,
    required this.completedAt,
    this.reason,
    this.playerOfTheMatch,
    this.playerOfTheMatchReason,
  });

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      if (winnerTeamId != null) 'winner_team_id': winnerTeamId,
      if (winnerTeamName != null) 'winner_team_name': winnerTeamName,
      if (margin != null) 'margin': margin,
      if (marginUnit != null) 'margin_unit': marginUnit,
      if (ballsLeft != null) 'balls_left': ballsLeft,
      'summary_text': summaryText,
      'team_a_score': teamAScore,
      'team_b_score': teamBScore,
      'completed_at': completedAt.toIso8601String(),
      if (reason != null) 'reason': reason,
      if (playerOfTheMatch != null) 'player_of_the_match': playerOfTheMatch,
      if (playerOfTheMatchReason != null)
        'player_of_the_match_reason': playerOfTheMatchReason,
    };
  }

  factory MatchResult.fromMap(Map<dynamic, dynamic> map) {
    DateTime completedDate = DateTime.now();
    final rawDate = map['completed_at'];
    if (rawDate is Timestamp) {
      completedDate = rawDate.toDate();
    } else if (rawDate is String) {
      completedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    }

    return MatchResult(
      type: map['type']?.toString() ?? 'no_result',
      winnerTeamId: map['winner_team_id']?.toString(),
      winnerTeamName: map['winner_team_name']?.toString(),
      margin: (map['margin'] as num?)?.toInt(),
      marginUnit: map['margin_unit']?.toString(),
      ballsLeft: (map['balls_left'] as num?)?.toInt(),
      summaryText: map['summary_text']?.toString() ?? 'Match completed',
      teamAScore: map['team_a_score']?.toString() ?? '',
      teamBScore: map['team_b_score']?.toString() ?? '',
      completedAt: completedDate,
      reason: map['reason']?.toString(),
      playerOfTheMatch: map['player_of_the_match']?.toString(),
      playerOfTheMatchReason: map['player_of_the_match_reason']?.toString(),
    );
  }

  MatchResult copyWith({
    String? type,
    String? winnerTeamId,
    String? winnerTeamName,
    int? margin,
    String? marginUnit,
    int? ballsLeft,
    String? summaryText,
    String? teamAScore,
    String? teamBScore,
    DateTime? completedAt,
    String? reason,
    String? playerOfTheMatch,
    String? playerOfTheMatchReason,
  }) {
    return MatchResult(
      type: type ?? this.type,
      winnerTeamId: winnerTeamId ?? this.winnerTeamId,
      winnerTeamName: winnerTeamName ?? this.winnerTeamName,
      margin: margin ?? this.margin,
      marginUnit: marginUnit ?? this.marginUnit,
      ballsLeft: ballsLeft ?? this.ballsLeft,
      summaryText: summaryText ?? this.summaryText,
      teamAScore: teamAScore ?? this.teamAScore,
      teamBScore: teamBScore ?? this.teamBScore,
      completedAt: completedAt ?? this.completedAt,
      reason: reason ?? this.reason,
      playerOfTheMatch: playerOfTheMatch ?? this.playerOfTheMatch,
      playerOfTheMatchReason:
          playerOfTheMatchReason ?? this.playerOfTheMatchReason,
    );
  }
}
