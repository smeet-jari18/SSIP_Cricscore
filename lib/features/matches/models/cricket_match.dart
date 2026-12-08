import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';
import 'package:cricscore_flutter/features/scoring/models/match_result.dart';

class MatchToss {
  final String winnerId;
  final String electedTo; // 'bat' | 'bowl'

  const MatchToss({
    required this.winnerId,
    required this.electedTo,
  });

  Map<String, dynamic> toMap() => {
        'winner_id': winnerId,
        'elected_to': electedTo,
      };

  factory MatchToss.fromMap(Map<dynamic, dynamic> map) {
    return MatchToss(
      winnerId: map['winner_id']?.toString() ?? '',
      electedTo: map['elected_to']?.toString() ?? 'bat',
    );
  }
}

class MatchSquads {
  final List<String> teamA;
  final List<String> teamB;

  const MatchSquads({
    required this.teamA,
    required this.teamB,
  });

  Map<String, dynamic> toMap() => {
        'team_a': teamA,
        'team_b': teamB,
      };

  factory MatchSquads.fromMap(Map<dynamic, dynamic> map) {
    return MatchSquads(
      teamA: (map['team_a'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      teamB: (map['team_b'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}

class CurrentSummary {
  final int score;
  final int wickets;
  final double overs;
  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;

  const CurrentSummary({
    this.score = 0,
    this.wickets = 0,
    this.overs = 0.0,
    this.strikerId = '',
    this.nonStrikerId = '',
    this.bowlerId = '',
  });

  Map<String, dynamic> toMap() => {
        'score': score,
        'wickets': wickets,
        'overs': overs,
        'striker_id': strikerId,
        'non_striker_id': nonStrikerId,
        'bowler_id': bowlerId,
      };

  factory CurrentSummary.fromMap(Map<dynamic, dynamic> map) {
    return CurrentSummary(
      score: (map['score'] as num?)?.toInt() ?? 0,
      wickets: (map['wickets'] as num?)?.toInt() ?? 0,
      overs: (map['overs'] as num?)?.toDouble() ?? 0.0,
      strikerId: map['striker_id']?.toString() ?? '',
      nonStrikerId: map['non_striker_id']?.toString() ?? '',
      bowlerId: map['bowler_id']?.toString() ?? '',
    );
  }
}

class CricketMatch {
  final String id;
  final String status; // 'scheduled' | 'live' | 'completed' | 'abandoned'
  final String matchType; // 'T20' | 'ODI' | 'Practice'
  final int overs;
  final String ballType; // 'tennis' | 'leather'
  final String teamAId;
  final String teamBId;
  final String teamAName;
  final String teamBName;
  final String groundName;
  final DateTime scheduledAt;
  final String ownerUid;
  final String scorerUid;
  final MatchToss? toss;
  final MatchSquads? squads;
  final String? battingFirstTeamId;
  final int currentInnings;
  final CurrentSummary? currentSummary;
  final CurrentSummary? innings1Summary;
  final int? target;
  final String? _rawResult;
  final MatchResult? matchResult;
  final DateTime? createdAt;
  final List<String> participantUids;
  final Map<String, Map<String, dynamic>>? players;
  final String? tournamentId;
  final String? fixtureId;
  final String? tournamentAdminUid;

  const CricketMatch({
    required this.id,
    required this.status,
    required this.matchType,
    required this.overs,
    this.ballType = 'tennis',
    required this.teamAId,
    required this.teamBId,
    required this.teamAName,
    required this.teamBName,
    this.groundName = 'Local Ground',
    required this.scheduledAt,
    required this.ownerUid,
    required this.scorerUid,
    this.toss,
    this.squads,
    this.battingFirstTeamId,
    this.currentInnings = 1,
    this.currentSummary,
    this.innings1Summary,
    this.target,
    String? result,
    this.matchResult,
    this.createdAt,
    this.participantUids = const [],
    this.players,
    this.tournamentId,
    this.fixtureId,
    this.tournamentAdminUid,
  }) : _rawResult = result;

  bool get isLive => status == 'live';
  bool get isCompleted => status == 'completed';
  bool get isScheduled => status == 'scheduled';
  String? get result => matchResult?.summaryText ?? _rawResult;

  /// Resolves player name according to priority:
  /// 1. Embedded `players` map on the match
  /// 2. `fallbackRosterNames` from team roster doc
  /// Resolves a player's display name following:
  /// 1. Snapshot in [players] map on the match.
  /// 2. Fallback roster names from teams/{teamId}/players/{id}.
  /// 3. "Player" (never returns a raw id or guest id).
  String resolvePlayerName(String? playerId, {Map<String, String>? fallbackRosterNames}) {
    if (playerId == null || playerId.trim().isEmpty) return 'Player';
    final trimmedId = playerId.trim();

    if (players != null && players!.containsKey(trimmedId)) {
      final p = players![trimmedId];
      final name = p?['name']?.toString();
      if (name != null && name.trim().isNotEmpty && !name.trim().startsWith('guest_')) {
        return name.trim();
      }
    }

    if (fallbackRosterNames != null && fallbackRosterNames.containsKey(trimmedId)) {
      final name = fallbackRosterNames[trimmedId];
      if (name != null && name.trim().isNotEmpty && !name.trim().startsWith('guest_')) {
        return name.trim();
      }
    }

    return 'Player';
  }

  Map<String, dynamic> toFirestore() {
    return {
      'status': status,
      'match_type': matchType,
      'overs': overs,
      'ball_type': ballType,
      'team_a_id': teamAId,
      'team_b_id': teamBId,
      'team_a_name': teamAName,
      'team_b_name': teamBName,
      'ground_name': groundName,
      'scheduled_at': Timestamp.fromDate(scheduledAt),
      'owner_uid': ownerUid,
      'scorer_uid': scorerUid,
      'participant_uids': participantUids,
      if (players != null) 'players': players,
      if (toss != null) 'toss': toss!.toMap(),
      if (squads != null) 'squads': squads!.toMap(),
      if (battingFirstTeamId != null) 'batting_first_team_id': battingFirstTeamId,
      'current_innings': currentInnings,
      if (currentSummary != null) 'current_summary': currentSummary!.toMap(),
      if (innings1Summary != null) 'innings1_summary': innings1Summary!.toMap(),
      if (target != null) 'target': target,
      if (matchResult != null)
        'result': matchResult!.toMap()
      else if (_rawResult != null)
        'result': _rawResult,
      if (tournamentId != null) 'tournament_id': tournamentId,
      if (fixtureId != null) 'fixture_id': fixtureId,
      if (tournamentAdminUid != null) 'tournament_admin_uid': tournamentAdminUid,
      'created_at': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  static List<String> _deriveParticipantUids(Map<String, dynamic> data) {
    final set = <String>{};
    final owner = data['owner_uid']?.toString() ?? '';
    final scorer = data['scorer_uid']?.toString() ?? '';
    if (owner.isNotEmpty && !owner.startsWith('guest_')) set.add(owner);
    if (scorer.isNotEmpty && !scorer.startsWith('guest_')) set.add(scorer);
    if (data['squads'] is Map) {
      final s = data['squads'] as Map;
      for (final id in (s['team_a'] as List<dynamic>? ?? [])) {
        final sid = id.toString();
        if (sid.isNotEmpty && !sid.startsWith('guest_')) set.add(sid);
      }
      for (final id in (s['team_b'] as List<dynamic>? ?? [])) {
        final sid = id.toString();
        if (sid.isNotEmpty && !sid.startsWith('guest_')) set.add(sid);
      }
    }
    return set.toList();
  }

  factory CricketMatch.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};

    MatchResult? matchResult;
    String? rawResult;
    if (data['result'] is Map) {
      matchResult = MatchResult.fromMap(data['result'] as Map);
      rawResult = matchResult.summaryText;
    } else if (data['result'] is String) {
      rawResult = data['result'] as String;
      matchResult = MatchResult(
        type: 'runs',
        summaryText: rawResult,
        teamAScore: '',
        teamBScore: '',
        completedAt: DateTime.now(),
      );
    }

    final status = data['status'] as String? ?? 'scheduled';
    if (status == 'completed' &&
        (matchResult == null ||
            MatchResultCalculator.isGenericSummary(matchResult.summaryText))) {
      final rebuilt = MatchResultCalculator.rebuildFromData(data, matchId: snapshot.id);
      matchResult = rebuilt;
      rawResult = rebuilt.summaryText;
    }

    final rawParticipants = (data['participant_uids'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList();
    final participantUids = rawParticipants ?? _deriveParticipantUids(data);

    Map<String, Map<String, dynamic>>? players;
    if (data['players'] is Map) {
      players = (data['players'] as Map).map(
        (k, v) => MapEntry(k.toString(), Map<String, dynamic>.from(v as Map)),
      );
    }

    return CricketMatch(
      id: snapshot.id,
      status: status,
      matchType: data['match_type'] as String? ?? 'T20',
      overs: (data['overs'] as num?)?.toInt() ?? 20,
      ballType: data['ball_type'] as String? ?? 'tennis',
      teamAId: data['team_a_id'] as String? ?? '',
      teamBId: data['team_b_id'] as String? ?? '',
      teamAName: data['team_a_name'] as String? ?? '',
      teamBName: data['team_b_name'] as String? ?? '',
      groundName: data['ground_name'] as String? ?? '',
      scheduledAt: (data['scheduled_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      ownerUid: data['owner_uid'] as String? ?? '',
      scorerUid: data['scorer_uid'] as String? ?? '',
      toss: data['toss'] is Map ? MatchToss.fromMap(data['toss'] as Map) : null,
      squads: data['squads'] is Map ? MatchSquads.fromMap(data['squads'] as Map) : null,
      battingFirstTeamId: data['batting_first_team_id'] as String?,
      currentInnings: (data['current_innings'] as num?)?.toInt() ?? 1,
      currentSummary: data['current_summary'] is Map
          ? CurrentSummary.fromMap(data['current_summary'] as Map)
          : null,
      innings1Summary: data['innings1_summary'] is Map
          ? CurrentSummary.fromMap(data['innings1_summary'] as Map)
          : null,
      target: (data['target'] as num?)?.toInt(),
      result: rawResult,
      matchResult: matchResult,
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      participantUids: participantUids,
      players: players,
      tournamentId: data['tournament_id'] as String?,
      fixtureId: data['fixture_id'] as String?,
      tournamentAdminUid: data['tournament_admin_uid'] as String?,
    );
  }

  CricketMatch copyWith({
    String? id,
    String? status,
    String? matchType,
    int? overs,
    String? ballType,
    String? teamAId,
    String? teamBId,
    String? teamAName,
    String? teamBName,
    String? groundName,
    DateTime? scheduledAt,
    String? ownerUid,
    String? scorerUid,
    MatchToss? toss,
    MatchSquads? squads,
    String? battingFirstTeamId,
    int? currentInnings,
    CurrentSummary? currentSummary,
    CurrentSummary? innings1Summary,
    int? target,
    String? result,
    MatchResult? matchResult,
    DateTime? createdAt,
    List<String>? participantUids,
    Map<String, Map<String, dynamic>>? players,
    String? tournamentId,
    String? fixtureId,
    String? tournamentAdminUid,
  }) {
    return CricketMatch(
      id: id ?? this.id,
      status: status ?? this.status,
      matchType: matchType ?? this.matchType,
      overs: overs ?? this.overs,
      ballType: ballType ?? this.ballType,
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      groundName: groundName ?? this.groundName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      ownerUid: ownerUid ?? this.ownerUid,
      scorerUid: scorerUid ?? this.scorerUid,
      toss: toss ?? this.toss,
      squads: squads ?? this.squads,
      battingFirstTeamId: battingFirstTeamId ?? this.battingFirstTeamId,
      currentInnings: currentInnings ?? this.currentInnings,
      currentSummary: currentSummary ?? this.currentSummary,
      innings1Summary: innings1Summary ?? this.innings1Summary,
      target: target ?? this.target,
      result: result ?? _rawResult,
      matchResult: matchResult ?? this.matchResult,
      createdAt: createdAt ?? this.createdAt,
      participantUids: participantUids ?? this.participantUids,
      players: players ?? this.players,
      tournamentId: tournamentId ?? this.tournamentId,
      fixtureId: fixtureId ?? this.fixtureId,
      tournamentAdminUid: tournamentAdminUid ?? this.tournamentAdminUid,
    );
  }
}
