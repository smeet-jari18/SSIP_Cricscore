import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';

class MatchSetupState {
  final int step; // 1 to 4
  final String matchType; // 'T20', 'ODI', 'Practice'
  final int overs;
  final String ballType; // 'tennis', 'leather'
  final String teamAId;
  final String teamBId;
  final String teamAName;
  final String teamBName;
  final String groundName;
  final DateTime scheduledAt;
  final String scorerUid;
  final String scorerName;

  // Playing XI
  final List<String> teamAPlayerIds;
  final List<String> teamBPlayerIds;
  final String teamACaptainId;
  final String teamBCaptainId;

  // Toss
  final String tossWinnerTeamId;
  final String tossChoice; // 'bat', 'bowl'

  // Openers
  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;

  // Tournament metadata
  final String? tournamentId;
  final String? fixtureId;
  final String? tournamentAdminUid;

  const MatchSetupState({
    this.step = 1,
    this.matchType = 'T20',
    this.overs = 20,
    this.ballType = 'tennis',
    this.teamAId = '',
    this.teamBId = '',
    this.teamAName = '',
    this.teamBName = '',
    this.groundName = 'Local Ground',
    required this.scheduledAt,
    this.scorerUid = '',
    this.scorerName = '',
    this.teamAPlayerIds = const [],
    this.teamBPlayerIds = const [],
    this.teamACaptainId = '',
    this.teamBCaptainId = '',
    this.tossWinnerTeamId = '',
    this.tossChoice = 'bat',
    this.strikerId = '',
    this.nonStrikerId = '',
    this.bowlerId = '',
    this.tournamentId,
    this.fixtureId,
    this.tournamentAdminUid,
  });

  String get battingFirstTeamId {
    if (tossWinnerTeamId.isEmpty) return teamAId;
    if (tossChoice == 'bat') {
      return tossWinnerTeamId;
    } else {
      return tossWinnerTeamId == teamAId ? teamBId : teamAId;
    }
  }

  String get bowlingFirstTeamId {
    return battingFirstTeamId == teamAId ? teamBId : teamAId;
  }

  MatchSetupState copyWith({
    int? step,
    String? matchType,
    int? overs,
    String? ballType,
    String? teamAId,
    String? teamBId,
    String? teamAName,
    String? teamBName,
    String? groundName,
    DateTime? scheduledAt,
    String? scorerUid,
    String? scorerName,
    List<String>? teamAPlayerIds,
    List<String>? teamBPlayerIds,
    String? teamACaptainId,
    String? teamBCaptainId,
    String? tossWinnerTeamId,
    String? tossChoice,
    String? strikerId,
    String? nonStrikerId,
    String? bowlerId,
    String? tournamentId,
    String? fixtureId,
    String? tournamentAdminUid,
  }) {
    return MatchSetupState(
      step: step ?? this.step,
      matchType: matchType ?? this.matchType,
      overs: overs ?? this.overs,
      ballType: ballType ?? this.ballType,
      teamAId: teamAId ?? this.teamAId,
      teamBId: teamBId ?? this.teamBId,
      teamAName: teamAName ?? this.teamAName,
      teamBName: teamBName ?? this.teamBName,
      groundName: groundName ?? this.groundName,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      scorerUid: scorerUid ?? this.scorerUid,
      scorerName: scorerName ?? this.scorerName,
      teamAPlayerIds: teamAPlayerIds ?? this.teamAPlayerIds,
      teamBPlayerIds: teamBPlayerIds ?? this.teamBPlayerIds,
      teamACaptainId: teamACaptainId ?? this.teamACaptainId,
      teamBCaptainId: teamBCaptainId ?? this.teamBCaptainId,
      tossWinnerTeamId: tossWinnerTeamId ?? this.tossWinnerTeamId,
      tossChoice: tossChoice ?? this.tossChoice,
      strikerId: strikerId ?? this.strikerId,
      nonStrikerId: nonStrikerId ?? this.nonStrikerId,
      bowlerId: bowlerId ?? this.bowlerId,
      tournamentId: tournamentId ?? this.tournamentId,
      fixtureId: fixtureId ?? this.fixtureId,
      tournamentAdminUid: tournamentAdminUid ?? this.tournamentAdminUid,
    );
  }

  CricketMatch toCricketMatch({
    required String matchId,
    required String ownerUid,
  }) {
    return CricketMatch(
      id: matchId,
      status: 'live',
      matchType: matchType,
      overs: overs,
      ballType: ballType,
      teamAId: teamAId,
      teamBId: teamBId,
      teamAName: teamAName,
      teamBName: teamBName,
      groundName: groundName,
      scheduledAt: scheduledAt,
      ownerUid: ownerUid,
      scorerUid: scorerUid.isNotEmpty ? scorerUid : ownerUid,
      toss: MatchToss(
        winnerId: tossWinnerTeamId,
        electedTo: tossChoice,
      ),
      squads: MatchSquads(
        teamA: teamAPlayerIds,
        teamB: teamBPlayerIds,
      ),
      battingFirstTeamId: battingFirstTeamId,
      currentInnings: 1,
      currentSummary: CurrentSummary(
        score: 0,
        wickets: 0,
        overs: 0.0,
        strikerId: strikerId,
        nonStrikerId: nonStrikerId,
        bowlerId: bowlerId,
      ),
      createdAt: DateTime.now(),
      tournamentId: tournamentId,
      fixtureId: fixtureId,
      tournamentAdminUid: tournamentAdminUid,
    );
  }
}

class MatchSetupNotifier extends Notifier<MatchSetupState> {
  @override
  MatchSetupState build() {
    return MatchSetupState(scheduledAt: DateTime.now());
  }

  void setStep(int step) => state = state.copyWith(step: step);

  void setFormat({
    required String matchType,
    required int overs,
    required String ballType,
  }) {
    state = state.copyWith(
      matchType: matchType,
      overs: overs,
      ballType: ballType,
    );
  }

  void setTeams({
    required String teamAId,
    required String teamAName,
    required String teamBId,
    required String teamBName,
  }) {
    state = state.copyWith(
      teamAId: teamAId,
      teamAName: teamAName,
      teamBId: teamBId,
      teamBName: teamBName,
    );
  }

  void setGroundAndDate({
    required String groundName,
    required DateTime scheduledAt,
  }) {
    state = state.copyWith(
      groundName: groundName,
      scheduledAt: scheduledAt,
    );
  }

  void setScorer({
    required String scorerUid,
    required String scorerName,
  }) {
    state = state.copyWith(
      scorerUid: scorerUid,
      scorerName: scorerName,
    );
  }

  void setSquads({
    required List<String> teamAPlayerIds,
    required List<String> teamBPlayerIds,
    String? teamACaptainId,
    String? teamBCaptainId,
  }) {
    state = state.copyWith(
      teamAPlayerIds: teamAPlayerIds,
      teamBPlayerIds: teamBPlayerIds,
      teamACaptainId: teamACaptainId,
      teamBCaptainId: teamBCaptainId,
    );
  }

  void setToss({
    required String winnerTeamId,
    required String electedTo,
  }) {
    state = state.copyWith(
      tossWinnerTeamId: winnerTeamId,
      tossChoice: electedTo,
    );
  }

  void setOpeners({
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
  }) {
    state = state.copyWith(
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
    );
  }

  void prefillFromFixture({
    required String tournamentId,
    required String fixtureId,
    required String tournamentAdminUid,
    required String teamAId,
    required String teamAName,
    required String teamBId,
    required String teamBName,
    required int overs,
    required String ballType,
    required String matchType,
    String? groundName,
    DateTime? scheduledAt,
  }) {
    state = MatchSetupState(
      step: 1,
      tournamentId: tournamentId,
      fixtureId: fixtureId,
      tournamentAdminUid: tournamentAdminUid,
      teamAId: teamAId,
      teamAName: teamAName,
      teamBId: teamBId,
      teamBName: teamBName,
      overs: overs,
      ballType: ballType,
      matchType: matchType,
      groundName: groundName ?? 'Tournament Ground',
      scheduledAt: scheduledAt ?? DateTime.now(),
    );
  }

  void reset() {
    state = MatchSetupState(scheduledAt: DateTime.now());
  }
}

final matchSetupProvider =
    NotifierProvider<MatchSetupNotifier, MatchSetupState>(
        MatchSetupNotifier.new);
