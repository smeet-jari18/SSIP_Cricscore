import 'package:cloud_firestore/cloud_firestore.dart';

class TournamentPointsConfig {
  final int win;
  final int tie;
  final int noResult;
  final int loss;

  const TournamentPointsConfig({
    this.win = 2,
    this.tie = 1,
    this.noResult = 1,
    this.loss = 0,
  });

  Map<String, dynamic> toMap() => {
        'win': win,
        'tie': tie,
        'no_result': noResult,
        'loss': loss,
      };

  factory TournamentPointsConfig.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const TournamentPointsConfig();
    return TournamentPointsConfig(
      win: (map['win'] as num?)?.toInt() ?? 2,
      tie: (map['tie'] as num?)?.toInt() ?? 1,
      noResult: (map['no_result'] as num?)?.toInt() ?? 1,
      loss: (map['loss'] as num?)?.toInt() ?? 0,
    );
  }
}

class Tournament {
  final String id;
  final String name;
  final String shortName;
  final String location;
  final DateTime startDate;
  final DateTime endDate;
  final String format; // 'round_robin' | 'knockout' | 'group_stage_knockout'
  final int overs;
  final String ballType; // 'tennis' | 'leather'
  final String matchType; // 'T20' | 'ODI' | 'Practice'
  final TournamentPointsConfig pointsConfig;
  final int qualifiersCount;
  final int groupsCount;
  final bool doubleRoundRobin;
  final String organizerUid;
  final List<String> adminUids;
  final String status; // 'draft' | 'registration' | 'live' | 'completed'
  final List<String> teamIds;
  final String visibility; // 'public' | 'private'
  final String joinCode;
  final String? banner;
  final String rulesText;
  final DateTime createdAt;

  const Tournament({
    required this.id,
    required this.name,
    this.shortName = '',
    this.location = '',
    required this.startDate,
    required this.endDate,
    this.format = 'round_robin',
    this.overs = 20,
    this.ballType = 'tennis',
    this.matchType = 'T20',
    this.pointsConfig = const TournamentPointsConfig(),
    this.qualifiersCount = 4,
    this.groupsCount = 2,
    this.doubleRoundRobin = false,
    required this.organizerUid,
    this.adminUids = const [],
    this.status = 'draft',
    this.teamIds = const [],
    this.visibility = 'public',
    this.joinCode = '',
    this.banner,
    this.rulesText = '',
    required this.createdAt,
  });

  bool isOrganizer(String? uid) => uid != null && uid == organizerUid;
  bool isAdmin(String? uid) =>
      uid != null && (uid == organizerUid || adminUids.contains(uid));
  bool isPublic() => visibility == 'public';

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'short_name': shortName,
      'location': location,
      'start_date': Timestamp.fromDate(startDate),
      'end_date': Timestamp.fromDate(endDate),
      'format': format,
      'overs': overs,
      'ball_type': ballType,
      'match_type': matchType,
      'points_config': pointsConfig.toMap(),
      'qualifiers_count': qualifiersCount,
      'groups_count': groupsCount,
      'double_round_robin': doubleRoundRobin,
      'organizer_uid': organizerUid,
      'owner_id': organizerUid, // backwards-compatibility alias
      'admin_uids': adminUids.isEmpty ? [organizerUid] : adminUids,
      'status': status,
      'team_ids': teamIds,
      'visibility': visibility,
      'join_code': joinCode,
      if (banner != null) 'banner': banner,
      'rules_text': rulesText,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  factory Tournament.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};

    // Format normalization (support legacy league/group_knockout)
    var rawFormat = data['format'] as String? ?? 'round_robin';
    if (rawFormat == 'league') rawFormat = 'round_robin';
    if (rawFormat == 'group_knockout') rawFormat = 'group_stage_knockout';

    final orgUid = (data['organizer_uid'] ?? data['owner_id'] ?? data['admin_uid'])?.toString() ?? '';
    final adminsRaw = data['admin_uids'] as List<dynamic>?;
    final admins = adminsRaw?.map((e) => e.toString()).toList() ?? (orgUid.isNotEmpty ? [orgUid] : <String>[]);

    return Tournament(
      id: snapshot.id,
      name: data['name'] as String? ?? 'Unnamed Tournament',
      shortName: data['short_name'] as String? ?? '',
      location: data['location'] as String? ?? '',
      startDate: (data['start_date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['end_date'] as Timestamp?)?.toDate() ?? DateTime.now().add(const Duration(days: 7)),
      format: rawFormat,
      overs: (data['overs'] as num?)?.toInt() ?? 20,
      ballType: data['ball_type'] as String? ?? 'tennis',
      matchType: data['match_type'] as String? ?? 'T20',
      pointsConfig: TournamentPointsConfig.fromMap(data['points_config'] as Map<String, dynamic>?),
      qualifiersCount: (data['qualifiers_count'] as num?)?.toInt() ?? 4,
      groupsCount: (data['groups_count'] as num?)?.toInt() ?? 2,
      doubleRoundRobin: data['double_round_robin'] as bool? ?? false,
      organizerUid: orgUid,
      adminUids: admins,
      status: data['status'] as String? ?? 'draft',
      teamIds: (data['team_ids'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      visibility: data['visibility'] as String? ?? 'public',
      joinCode: data['join_code'] as String? ?? '',
      banner: data['banner'] as String?,
      rulesText: data['rules_text'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Tournament copyWith({
    String? id,
    String? name,
    String? shortName,
    String? location,
    DateTime? startDate,
    DateTime? endDate,
    String? format,
    int? overs,
    String? ballType,
    String? matchType,
    TournamentPointsConfig? pointsConfig,
    int? qualifiersCount,
    int? groupsCount,
    bool? doubleRoundRobin,
    String? organizerUid,
    List<String>? adminUids,
    String? status,
    List<String>? teamIds,
    String? visibility,
    String? joinCode,
    String? banner,
    String? rulesText,
    DateTime? createdAt,
  }) {
    return Tournament(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      format: format ?? this.format,
      overs: overs ?? this.overs,
      ballType: ballType ?? this.ballType,
      matchType: matchType ?? this.matchType,
      pointsConfig: pointsConfig ?? this.pointsConfig,
      qualifiersCount: qualifiersCount ?? this.qualifiersCount,
      groupsCount: groupsCount ?? this.groupsCount,
      doubleRoundRobin: doubleRoundRobin ?? this.doubleRoundRobin,
      organizerUid: organizerUid ?? this.organizerUid,
      adminUids: adminUids ?? this.adminUids,
      status: status ?? this.status,
      teamIds: teamIds ?? this.teamIds,
      visibility: visibility ?? this.visibility,
      joinCode: joinCode ?? this.joinCode,
      banner: banner ?? this.banner,
      rulesText: rulesText ?? this.rulesText,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TournamentTeam {
  final String teamId;
  final String teamName;
  final String? group; // "A", "B", etc.
  final int? seed;
  final String status; // 'invited' | 'joined' | 'removed'
  final String registeredBy;
  final DateTime createdAt;

  const TournamentTeam({
    required this.teamId,
    required this.teamName,
    this.group,
    this.seed,
    this.status = 'joined',
    required this.registeredBy,
    required this.createdAt,
  });

  Map<String, dynamic> toFirestore() => {
        'team_id': teamId,
        'team_name': teamName,
        if (group != null) 'group': group,
        if (seed != null) 'seed': seed,
        'status': status,
        'registered_by': registeredBy,
        'created_at': Timestamp.fromDate(createdAt),
      };

  factory TournamentTeam.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return TournamentTeam(
      teamId: snapshot.id,
      teamName: data['team_name'] as String? ?? 'Team',
      group: data['group'] as String?,
      seed: (data['seed'] as num?)?.toInt(),
      status: data['status'] as String? ?? 'joined',
      registeredBy: data['registered_by'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  TournamentTeam copyWith({
    String? teamId,
    String? teamName,
    String? group,
    int? seed,
    String? status,
    String? registeredBy,
    DateTime? createdAt,
  }) {
    return TournamentTeam(
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      group: group ?? this.group,
      seed: seed ?? this.seed,
      status: status ?? this.status,
      registeredBy: registeredBy ?? this.registeredBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TournamentFixtureResultSummary {
  final String? winnerTeamId;
  final String marginText;
  final int teamARuns;
  final int teamABalls;
  final bool teamAAllOut;
  final int teamBRuns;
  final int teamBBalls;
  final bool teamBAllOut;

  const TournamentFixtureResultSummary({
    this.winnerTeamId,
    this.marginText = '',
    this.teamARuns = 0,
    this.teamABalls = 0,
    this.teamAAllOut = false,
    this.teamBRuns = 0,
    this.teamBBalls = 0,
    this.teamBAllOut = false,
  });

  Map<String, dynamic> toMap() => {
        'winner_team_id': winnerTeamId,
        'margin': marginText,
        'team_a_runs': teamARuns,
        'team_a_balls': teamABalls,
        'team_a_all_out': teamAAllOut,
        'team_b_runs': teamBRuns,
        'team_b_balls': teamBBalls,
        'team_b_all_out': teamBAllOut,
      };

  factory TournamentFixtureResultSummary.fromMap(Map<String, dynamic>? map) {
    if (map == null) return const TournamentFixtureResultSummary();
    return TournamentFixtureResultSummary(
      winnerTeamId: map['winner_team_id'] as String?,
      marginText: map['margin'] as String? ?? '',
      teamARuns: (map['team_a_runs'] as num?)?.toInt() ?? 0,
      teamABalls: (map['team_a_balls'] as num?)?.toInt() ?? 0,
      teamAAllOut: map['team_a_all_out'] as bool? ?? false,
      teamBRuns: (map['team_b_runs'] as num?)?.toInt() ?? 0,
      teamBBalls: (map['team_b_balls'] as num?)?.toInt() ?? 0,
      teamBAllOut: map['team_b_all_out'] as bool? ?? false,
    );
  }
}

class TournamentFixture {
  final String id;
  final String tournamentId;
  final int round;
  final String stage; // 'league' | 'quarter' | 'semi' | 'final' | 'third_place'
  final String? group; // "A", "B", etc.
  final String teamAId;
  final String teamBId;
  final String teamAName;
  final String teamBName;
  final DateTime scheduledAt;
  final String groundName;
  final String? matchId;
  final String status; // 'scheduled' | 'live' | 'completed' | 'no_result' | 'walkover' | 'cancelled'
  final TournamentFixtureResultSummary? resultSummary;
  final String? walkoverReason;
  final String? noResultReason;

  const TournamentFixture({
    required this.id,
    required this.tournamentId,
    required this.round,
    this.stage = 'league',
    this.group,
    required this.teamAId,
    required this.teamBId,
    required this.teamAName,
    required this.teamBName,
    required this.scheduledAt,
    this.groundName = 'Tournament Ground',
    this.matchId,
    this.status = 'scheduled',
    this.resultSummary,
    this.walkoverReason,
    this.noResultReason,
  });

  bool get isCompleted => status == 'completed' || status == 'walkover' || status == 'no_result';

  Map<String, dynamic> toFirestore() => {
        'tournament_id': tournamentId,
        'round': round,
        'stage': stage,
        if (group != null) 'group': group,
        'team_a_id': teamAId,
        'team_b_id': teamBId,
        'team_a_name': teamAName,
        'team_b_name': teamBName,
        'scheduled_at': Timestamp.fromDate(scheduledAt),
        'ground_name': groundName,
        if (matchId != null) 'match_id': matchId,
        'status': status,
        if (resultSummary != null) 'result_summary': resultSummary!.toMap(),
        if (walkoverReason != null) 'walkover_reason': walkoverReason,
        if (noResultReason != null) 'no_result_reason': noResultReason,
      };

  factory TournamentFixture.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return TournamentFixture(
      id: snapshot.id,
      tournamentId: data['tournament_id'] as String? ?? '',
      round: (data['round'] as num?)?.toInt() ?? 1,
      stage: data['stage'] as String? ?? 'league',
      group: data['group'] as String?,
      teamAId: data['team_a_id'] as String? ?? '',
      teamBId: data['team_b_id'] as String? ?? '',
      teamAName: data['team_a_name'] as String? ?? 'Team A',
      teamBName: data['team_b_name'] as String? ?? 'Team B',
      scheduledAt: (data['scheduled_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      groundName: data['ground_name'] as String? ?? 'Tournament Ground',
      matchId: data['match_id'] as String?,
      status: data['status'] as String? ?? 'scheduled',
      resultSummary: TournamentFixtureResultSummary.fromMap(data['result_summary'] as Map<String, dynamic>?),
      walkoverReason: data['walkover_reason'] as String?,
      noResultReason: data['no_result_reason'] as String?,
    );
  }

  TournamentFixture copyWith({
    String? id,
    String? tournamentId,
    int? round,
    String? stage,
    String? group,
    String? teamAId,
    String? teamBId,
    String? teamAName,
    String? teamBName,
    DateTime? scheduledAt,
    String? groundName,
    String? matchId,
    String? status,
    TournamentFixtureResultSummary? resultSummary,
    String? walkoverReason,
    String? noResultReason,
  }) {
    return TournamentFixture(
      id: id ?? this.id,
      tournamentId: tournamentId ?? this.tournamentId,
      round: round ?? this.round,
      stage: stage ?? this.stage,
      group: group ?? this.group,
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      groundName: groundName ?? this.groundName,
      matchId: matchId ?? this.matchId,
      status: status ?? this.status,
      resultSummary: resultSummary ?? this.resultSummary,
      walkoverReason: walkoverReason ?? this.walkoverReason,
      noResultReason: noResultReason ?? this.noResultReason,
    );
  }
}

