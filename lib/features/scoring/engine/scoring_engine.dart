import 'dart:math';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';

/// Types of extras recognized in cricket.
enum ExtraType {
  none,
  wide,
  noBall,
  bye,
  legBye,
  penalty,
}

/// Types of wickets.
enum WicketType {
  bowled,
  caught,
  lbw,
  runOut,
  stumped,
  hitWicket,
  retiredHurt,
}

/// Information about a dismissal on a ball.
class WicketEvent {
  final WicketType type;
  final String playerOutId;
  final String? fielderId;
  final bool batsmenCrossed;
  final int runOutCompletedRuns;

  const WicketEvent({
    required this.type,
    required this.playerOutId,
    this.fielderId,
    this.batsmenCrossed = false,
    this.runOutCompletedRuns = 0,
  });

  Map<String, dynamic> toMap() => {
        'type': type.name,
        'player_out_id': playerOutId,
        'fielder_id': fielderId,
        'batsmen_crossed': batsmenCrossed,
        'run_out_completed_runs': runOutCompletedRuns,
      };

  factory WicketEvent.fromMap(Map<String, dynamic> map) {
    return WicketEvent(
      type: WicketType.values.firstWhere(
        (e) => e.name == map['type'],
        orElse: () => WicketType.bowled,
      ),
      playerOutId: map['player_out_id'] as String? ?? '',
      fielderId: map['fielder_id'] as String?,
      batsmenCrossed: map['batsmen_crossed'] as bool? ?? false,
      runOutCompletedRuns: (map['run_out_completed_runs'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Atomic event representing a delivery or innings lifecycle event.
class BallEvent {
  final int seq;
  final int inningsNo;
  final int overNo; // 0-indexed
  final int ballNo; // legal ball number in current over (1..6)
  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;
  final int runsBat;
  final ExtraType extraType;
  final int extraRuns;
  final WicketEvent? wicket;
  final bool isFreeHit;
  final String? commentary;
  final DateTime timestamp;
  final String eventType; // 'ball' | 'innings_start' | 'innings_end'
  final String? endReason; // 'all_out' | 'overs' | 'target'
  final int? target;
  final String? battingTeamId;
  final String? bowlingTeamId;

  const BallEvent({
    required this.seq,
    required this.inningsNo,
    required this.overNo,
    required this.ballNo,
    required this.strikerId,
    required this.nonStrikerId,
    required this.bowlerId,
    this.runsBat = 0,
    this.extraType = ExtraType.none,
    this.extraRuns = 0,
    this.wicket,
    this.isFreeHit = false,
    this.commentary,
    required this.timestamp,
    this.eventType = 'ball',
    this.endReason,
    this.target,
    this.battingTeamId,
    this.bowlingTeamId,
  });

  bool get isLegal =>
      extraType != ExtraType.wide && extraType != ExtraType.noBall;

  bool get isWicket => wicket != null;
  bool get isBallDelivery => eventType == 'ball';
  bool get isInningsStart => eventType == 'innings_start';
  bool get isInningsEnd => eventType == 'innings_end';

  int get totalRuns => runsBat + extraRuns;

  Map<String, dynamic> toMap() => {
        'seq': seq,
        'innings_no': inningsNo,
        'over_no': overNo,
        'ball_no': ballNo,
        'striker_id': strikerId,
        'non_striker_id': nonStrikerId,
        'bowler_id': bowlerId,
        'runs_bat': runsBat,
        'extra_type': extraType == ExtraType.none ? null : extraType.name,
        'extra_runs': extraRuns,
        'is_wicket': isWicket,
        'wicket': wicket?.toMap(),
        'is_free_hit': isFreeHit,
        'commentary': commentary,
        'timestamp': timestamp.toIso8601String(),
        'event_type': eventType,
        if (endReason != null) 'end_reason': endReason,
        if (target != null) 'target': target,
        if (battingTeamId != null) 'batting_team_id': battingTeamId,
        if (bowlingTeamId != null) 'bowling_team_id': bowlingTeamId,
      };

  factory BallEvent.fromMap(Map<String, dynamic> map) {
    ExtraType parsedExtra = ExtraType.none;
    if (map['extra_type'] != null) {
      parsedExtra = ExtraType.values.firstWhere(
        (e) => e.name == map['extra_type'],
        orElse: () => ExtraType.none,
      );
    }

    return BallEvent(
      seq: (map['seq'] as num?)?.toInt() ?? 0,
      inningsNo: (map['innings_no'] as num?)?.toInt() ?? 1,
      overNo: (map['over_no'] as num?)?.toInt() ?? 0,
      ballNo: (map['ball_no'] as num?)?.toInt() ?? 1,
      strikerId: map['striker_id'] as String? ?? '',
      nonStrikerId: map['non_striker_id'] as String? ?? '',
      bowlerId: map['bowler_id'] as String? ?? '',
      runsBat: (map['runs_bat'] as num?)?.toInt() ?? 0,
      extraType: parsedExtra,
      extraRuns: (map['extra_runs'] as num?)?.toInt() ?? 0,
      wicket: map['wicket'] is Map<String, dynamic>
          ? WicketEvent.fromMap(map['wicket'] as Map<String, dynamic>)
          : null,
      isFreeHit: map['is_free_hit'] as bool? ?? false,
      commentary: map['commentary'] as String?,
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
      eventType: map['event_type'] as String? ?? 'ball',
      endReason: map['end_reason'] as String?,
      target: (map['target'] as num?)?.toInt(),
      battingTeamId: map['batting_team_id'] as String?,
      bowlingTeamId: map['bowling_team_id'] as String?,
    );
  }
}

/// Fall of wicket tracking record.
class FallOfWicket {
  final int wicketNumber;
  final int score;
  final double overs;
  final String playerOutId;

  const FallOfWicket({
    required this.wicketNumber,
    required this.score,
    required this.overs,
    required this.playerOutId,
  });

  Map<String, dynamic> toMap() => {
        'wicket_number': wicketNumber,
        'score': score,
        'overs': overs,
        'player_out_id': playerOutId,
      };

  factory FallOfWicket.fromMap(Map<String, dynamic> map) {
    return FallOfWicket(
      wicketNumber: (map['wicket_number'] as num?)?.toInt() ?? 0,
      score: (map['score'] as num?)?.toInt() ?? 0,
      overs: (map['overs'] as num?)?.toDouble() ?? 0.0,
      playerOutId: map['player_out_id'] as String? ?? '',
    );
  }
}

/// Batting statistics for a player in this innings.
class BatterStats {
  final String playerId;
  final int runs;
  final int balls;
  final int fours;
  final int sixes;
  final bool isOut;
  final String? howOut; // e.g. "b Bowler", "c Fielder b Bowler", "run out"

  const BatterStats({
    required this.playerId,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.isOut = false,
    this.howOut,
  });

  double get strikeRate => balls == 0 ? 0.0 : (runs / balls) * 100.0;

  BatterStats copyWith({
    int? runs,
    int? balls,
    int? fours,
    int? sixes,
    bool? isOut,
    String? howOut,
  }) {
    return BatterStats(
      playerId: playerId,
      runs: runs ?? this.runs,
      balls: balls ?? this.balls,
      fours: fours ?? this.fours,
      sixes: sixes ?? this.sixes,
      isOut: isOut ?? this.isOut,
      howOut: howOut ?? this.howOut,
    );
  }
}

/// Bowling statistics for a player in this innings.
class BowlerStats {
  final String playerId;
  final int legalBalls;
  final int runsConceded;
  final int wickets;
  final int maidens;
  final int wides;
  final int noBalls;

  const BowlerStats({
    required this.playerId,
    this.legalBalls = 0,
    this.runsConceded = 0,
    this.wickets = 0,
    this.maidens = 0,
    this.wides = 0,
    this.noBalls = 0,
  });

  int get completedOvers => legalBalls ~/ 6;
  int get remainingBalls => legalBalls % 6;
  double get oversDisplay => completedOvers + (remainingBalls / 10.0);

  double get economy =>
      legalBalls == 0 ? 0.0 : (runsConceded / legalBalls) * 6.0;

  BowlerStats copyWith({
    int? legalBalls,
    int? runsConceded,
    int? wickets,
    int? maidens,
    int? wides,
    int? noBalls,
  }) {
    return BowlerStats(
      playerId: playerId,
      legalBalls: legalBalls ?? this.legalBalls,
      runsConceded: runsConceded ?? this.runsConceded,
      wickets: wickets ?? this.wickets,
      maidens: maidens ?? this.maidens,
      wides: wides ?? this.wides,
      noBalls: noBalls ?? this.noBalls,
    );
  }
}

/// Breakdown of extras in this innings.
class ExtrasSummary {
  final int wides;
  final int noBalls;
  final int byes;
  final int legByes;
  final int penalty;

  const ExtrasSummary({
    this.wides = 0,
    this.noBalls = 0,
    this.byes = 0,
    this.legByes = 0,
    this.penalty = 0,
  });

  int get total => wides + noBalls + byes + legByes + penalty;

  ExtrasSummary copyWith({
    int? wides,
    int? noBalls,
    int? byes,
    int? legByes,
    int? penalty,
  }) {
    return ExtrasSummary(
      wides: wides ?? this.wides,
      noBalls: noBalls ?? this.noBalls,
      byes: byes ?? this.byes,
      legByes: legByes ?? this.legByes,
      penalty: penalty ?? this.penalty,
    );
  }
}

/// Snapshot record of an innings summary and statistics.
class InningsRecord {
  final int inningsNo;
  final String battingTeamId;
  final String bowlingTeamId;
  final int totalRuns;
  final int wickets;
  final int legalBallsBowled;
  final int totalDeliveries;
  final ExtrasSummary extras;
  final Map<String, BatterStats> battingStats;
  final Map<String, BowlerStats> bowlingStats;
  final List<FallOfWicket> fallOfWickets;

  const InningsRecord({
    required this.inningsNo,
    required this.battingTeamId,
    required this.bowlingTeamId,
    required this.totalRuns,
    required this.wickets,
    required this.legalBallsBowled,
    required this.totalDeliveries,
    required this.extras,
    required this.battingStats,
    required this.bowlingStats,
    required this.fallOfWickets,
  });

  int get completedOvers => legalBallsBowled ~/ 6;
  int get ballsInCurrentOver => legalBallsBowled % 6;
  double get oversDisplay => completedOvers + (ballsInCurrentOver / 10.0);
  double get currentRunRate =>
      legalBallsBowled == 0 ? 0.0 : (totalRuns / legalBallsBowled) * 6.0;
}

enum MatchPhase {
  live,
  inningsBreak,
  completed,
}

/// Full immutable state of the scoring engine for the current match.
class ScoringState {
  final String matchId;
  final int inningsNo;
  final String battingTeamId;
  final String bowlingTeamId;
  final String? battingTeamName;
  final String? bowlingTeamName;
  final int totalRuns;
  final int wickets;
  final int legalBallsBowled;
  final int totalDeliveries;
  final String strikerId;
  final String nonStrikerId;
  final String bowlerId;
  final String? previousBowlerId;
  final bool isFreeHit;
  final ExtrasSummary extras;
  final Map<String, BatterStats> battingStats;
  final Map<String, BowlerStats> bowlingStats;
  final List<FallOfWicket> fallOfWickets;
  final List<BallEvent> currentOverBalls;
  final List<BallEvent> allBalls;
  final int? target;
  final int maxOvers;
  final int maxWickets;
  final MatchPhase phase;
  final String? matchResult;
  final bool needsNewBowler;
  final bool needsNewBatter;
  final String? dismissedBatterEnd; // 'striker' or 'nonStriker'
  final InningsRecord? firstInningsRecord;

  const ScoringState({
    required this.matchId,
    required this.inningsNo,
    required this.battingTeamId,
    required this.bowlingTeamId,
    this.battingTeamName,
    this.bowlingTeamName,
    required this.totalRuns,
    required this.wickets,
    required this.legalBallsBowled,
    required this.totalDeliveries,
    required this.strikerId,
    required this.nonStrikerId,
    required this.bowlerId,
    this.previousBowlerId,
    this.isFreeHit = false,
    this.extras = const ExtrasSummary(),
    this.battingStats = const {},
    this.bowlingStats = const {},
    this.fallOfWickets = const [],
    this.currentOverBalls = const [],
    this.allBalls = const [],
    this.target,
    required this.maxOvers,
    required this.maxWickets,
    this.phase = MatchPhase.live,
    this.matchResult,
    this.needsNewBowler = false,
    this.needsNewBatter = false,
    this.dismissedBatterEnd,
    this.firstInningsRecord,
  });

  int get completedOvers => legalBallsBowled ~/ 6;
  int get ballsInCurrentOver => legalBallsBowled % 6;
  double get oversDisplay => completedOvers + (ballsInCurrentOver / 10.0);

  double get currentRunRate =>
      legalBallsBowled == 0 ? 0.0 : (totalRuns / legalBallsBowled) * 6.0;

  int? get runsNeeded => target != null ? max(0, target! - totalRuns) : null;
  int? get ballsRemaining =>
      target != null ? max(0, (maxOvers * 6) - legalBallsBowled) : null;

  double? get requiredRunRate {
    if (runsNeeded == null || ballsRemaining == null || ballsRemaining == 0) {
      return null;
    }
    return (runsNeeded! / ballsRemaining!) * 6.0;
  }

  ScoringState copyWith({
    String? matchId,
    int? inningsNo,
    String? battingTeamId,
    String? bowlingTeamId,
    String? battingTeamName,
    String? bowlingTeamName,
    int? totalRuns,
    int? wickets,
    int? legalBallsBowled,
    int? totalDeliveries,
    String? strikerId,
    String? nonStrikerId,
    String? bowlerId,
    String? previousBowlerId,
    bool? isFreeHit,
    ExtrasSummary? extras,
    Map<String, BatterStats>? battingStats,
    Map<String, BowlerStats>? bowlingStats,
    List<FallOfWicket>? fallOfWickets,
    List<BallEvent>? currentOverBalls,
    List<BallEvent>? allBalls,
    int? target,
    int? maxOvers,
    int? maxWickets,
    MatchPhase? phase,
    String? matchResult,
    bool? needsNewBowler,
    bool? needsNewBatter,
    String? dismissedBatterEnd,
    InningsRecord? firstInningsRecord,
  }) {
    return ScoringState(
      matchId: matchId ?? this.matchId,
      inningsNo: inningsNo ?? this.inningsNo,
      battingTeamId: battingTeamId ?? this.battingTeamId,
      bowlingTeamId: bowlingTeamId ?? this.bowlingTeamId,
      battingTeamName: battingTeamName ?? this.battingTeamName,
      bowlingTeamName: bowlingTeamName ?? this.bowlingTeamName,
      totalRuns: totalRuns ?? this.totalRuns,
      wickets: wickets ?? this.wickets,
      legalBallsBowled: legalBallsBowled ?? this.legalBallsBowled,
      totalDeliveries: totalDeliveries ?? this.totalDeliveries,
      strikerId: strikerId ?? this.strikerId,
      nonStrikerId: nonStrikerId ?? this.nonStrikerId,
      bowlerId: bowlerId ?? this.bowlerId,
      previousBowlerId: previousBowlerId ?? this.previousBowlerId,
      isFreeHit: isFreeHit ?? this.isFreeHit,
      extras: extras ?? this.extras,
      battingStats: battingStats ?? this.battingStats,
      bowlingStats: bowlingStats ?? this.bowlingStats,
      fallOfWickets: fallOfWickets ?? this.fallOfWickets,
      currentOverBalls: currentOverBalls ?? this.currentOverBalls,
      allBalls: allBalls ?? this.allBalls,
      target: target ?? this.target,
      maxOvers: maxOvers ?? this.maxOvers,
      maxWickets: maxWickets ?? this.maxWickets,
      phase: phase ?? this.phase,
      matchResult: matchResult ?? this.matchResult,
      needsNewBowler: needsNewBowler ?? this.needsNewBowler,
      needsNewBatter: needsNewBatter ?? this.needsNewBatter,
      dismissedBatterEnd: dismissedBatterEnd ?? this.dismissedBatterEnd,
      firstInningsRecord: firstInningsRecord ?? this.firstInningsRecord,
    );
  }
}

/// Pure Dart Cricket Scoring Engine.
/// Reconstructs the entire match/innings state deterministically from [BallEvent]s.
class ScoringEngine {
  /// Initial empty state for an innings.
  static ScoringState createInitialState({
    required String matchId,
    required int inningsNo,
    required String battingTeamId,
    required String bowlingTeamId,
    String? battingTeamName,
    String? bowlingTeamName,
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
    required int maxOvers,
    required int maxWickets,
    int? target,
  }) {
    final Map<String, BatterStats> initialBatting = {
      strikerId: BatterStats(playerId: strikerId),
      nonStrikerId: BatterStats(playerId: nonStrikerId),
    };
    final Map<String, BowlerStats> initialBowling = {
      bowlerId: BowlerStats(playerId: bowlerId),
    };

    return ScoringState(
      matchId: matchId,
      inningsNo: inningsNo,
      battingTeamId: battingTeamId,
      bowlingTeamId: bowlingTeamId,
      battingTeamName: battingTeamName,
      bowlingTeamName: bowlingTeamName,
      totalRuns: 0,
      wickets: 0,
      legalBallsBowled: 0,
      totalDeliveries: 0,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
      previousBowlerId: null,
      isFreeHit: false,
      extras: const ExtrasSummary(),
      battingStats: initialBatting,
      bowlingStats: initialBowling,
      fallOfWickets: const [],
      currentOverBalls: const [],
      allBalls: const [],
      target: target,
      maxOvers: maxOvers,
      maxWickets: maxWickets,
      phase: MatchPhase.live,
      matchResult: null,
      needsNewBowler: false,
      needsNewBatter: false,
      dismissedBatterEnd: null,
    );
  }

  /// Fold a list of balls sequentially from initial state to rebuild complete state.
  static ScoringState fold({
    required ScoringState initialState,
    required List<BallEvent> balls,
    String? newBatterId,
    String? newBowlerId,
  }) {
    ScoringState current = initialState;
    for (final ball in balls) {
      current = apply(current, ball);
    }
    if (newBatterId != null && current.needsNewBatter) {
      current = setNewBatter(current, newBatterId);
    }
    if (newBowlerId != null && current.needsNewBowler) {
      current = setNewBowler(current, newBowlerId);
    }
    return current;
  }

  /// Apply a single [BallEvent] to produce a new immutable [ScoringState].
  static ScoringState apply(ScoringState state, BallEvent ball) {
    // 1. Handle innings_end lifecycle event
    if (ball.eventType == 'innings_end') {
      if (state.inningsNo == 1) {
        final record = state.firstInningsRecord ??
            InningsRecord(
              inningsNo: 1,
              battingTeamId: state.battingTeamId,
              bowlingTeamId: state.bowlingTeamId,
              totalRuns: state.totalRuns,
              wickets: state.wickets,
              legalBallsBowled: state.legalBallsBowled,
              totalDeliveries: state.totalDeliveries,
              extras: state.extras,
              battingStats: state.battingStats,
              bowlingStats: state.bowlingStats,
              fallOfWickets: state.fallOfWickets,
            );
        return state.copyWith(
          phase: MatchPhase.inningsBreak,
          firstInningsRecord: record,
          allBalls: [...state.allBalls, ball],
        );
      } else {
        return state.copyWith(
          phase: MatchPhase.completed,
          allBalls: [...state.allBalls, ball],
        );
      }
    }

    // 2. Handle innings_start lifecycle event
    if (ball.eventType == 'innings_start') {
      if (ball.inningsNo == 2) {
        final target = ball.target ?? (state.totalRuns + 1);
        final newBattingTeamId = ball.battingTeamId ?? state.bowlingTeamId;
        final newBowlingTeamId = ball.bowlingTeamId ?? state.battingTeamId;
        final innings1Record = state.firstInningsRecord ??
            InningsRecord(
              inningsNo: 1,
              battingTeamId: state.battingTeamId,
              bowlingTeamId: state.bowlingTeamId,
              totalRuns: state.totalRuns,
              wickets: state.wickets,
              legalBallsBowled: state.legalBallsBowled,
              totalDeliveries: state.totalDeliveries,
              extras: state.extras,
              battingStats: state.battingStats,
              bowlingStats: state.bowlingStats,
              fallOfWickets: state.fallOfWickets,
            );

        final Map<String, BatterStats> initialBatting = {
          ball.strikerId: BatterStats(playerId: ball.strikerId),
          ball.nonStrikerId: BatterStats(playerId: ball.nonStrikerId),
        };
        final Map<String, BowlerStats> initialBowling = {
          ball.bowlerId: BowlerStats(playerId: ball.bowlerId),
        };

        return ScoringState(
          matchId: state.matchId,
          inningsNo: 2,
          firstInningsRecord: innings1Record,
          battingTeamId: newBattingTeamId,
          bowlingTeamId: newBowlingTeamId,
          battingTeamName: state.bowlingTeamName,
          bowlingTeamName: state.battingTeamName,
          totalRuns: 0,
          wickets: 0,
          legalBallsBowled: 0,
          totalDeliveries: 0,
          strikerId: ball.strikerId,
          nonStrikerId: ball.nonStrikerId,
          bowlerId: ball.bowlerId,
          previousBowlerId: null,
          isFreeHit: false,
          extras: const ExtrasSummary(),
          battingStats: initialBatting,
          bowlingStats: initialBowling,
          fallOfWickets: const [],
          currentOverBalls: const [],
          allBalls: [...state.allBalls, ball],
          target: target,
          maxOvers: state.maxOvers,
          maxWickets: state.maxWickets,
          phase: MatchPhase.live,
          matchResult: null,
          needsNewBowler: false,
          needsNewBatter: false,
          dismissedBatterEnd: null,
        );
      } else {
        return state.copyWith(allBalls: [...state.allBalls, ball]);
      }
    }

    if (state.phase == MatchPhase.completed ||
        state.phase == MatchPhase.inningsBreak) {
      return state;
    }

    final bool isLegal = ball.isLegal;
    final int newLegalBalls =
        state.legalBallsBowled + (isLegal ? 1 : 0);
    final int newTotalDeliveries = state.totalDeliveries + 1;

    // Runs calculation
    final int runsBat = ball.runsBat;
    final int extraRuns = ball.extraRuns;
    final int totalRunsOnBall = runsBat + extraRuns;
    final int newTotalRuns = state.totalRuns + totalRunsOnBall;

    // Extras update
    ExtrasSummary newExtras = state.extras;
    switch (ball.extraType) {
      case ExtraType.wide:
        newExtras = newExtras.copyWith(wides: newExtras.wides + extraRuns);
        break;
      case ExtraType.noBall:
        newExtras = newExtras.copyWith(noBalls: newExtras.noBalls + extraRuns);
        break;
      case ExtraType.bye:
        newExtras = newExtras.copyWith(byes: newExtras.byes + extraRuns);
        break;
      case ExtraType.legBye:
        newExtras = newExtras.copyWith(legByes: newExtras.legByes + extraRuns);
        break;
      case ExtraType.penalty:
        newExtras = newExtras.copyWith(penalty: newExtras.penalty + extraRuns);
        break;
      case ExtraType.none:
        break;
    }

    // Batting stats update
    final Map<String, BatterStats> newBattingStats =
        Map.from(state.battingStats);
    final currentStriker = newBattingStats[ball.strikerId] ??
        BatterStats(playerId: ball.strikerId);

    // Balls faced: counts on all legal deliveries, plus no balls (wides do not count as faced)
    final bool countsAsBallFaced = ball.extraType != ExtraType.wide;
    final int addedBallsFaced = countsAsBallFaced ? 1 : 0;
    final int addedBatRuns = runsBat;
    final int addedFours = runsBat == 4 ? 1 : 0;
    final int addedSixes = runsBat == 6 ? 1 : 0;

    newBattingStats[ball.strikerId] = currentStriker.copyWith(
      runs: currentStriker.runs + addedBatRuns,
      balls: currentStriker.balls + addedBallsFaced,
      fours: currentStriker.fours + addedFours,
      sixes: currentStriker.sixes + addedSixes,
    );

    // Bowling stats update
    final Map<String, BowlerStats> newBowlingStats =
        Map.from(state.bowlingStats);
    final currentBowler = newBowlingStats[ball.bowlerId] ??
        BowlerStats(playerId: ball.bowlerId);

    // Runs conceded by bowler: bat runs + wides + no-balls. (Byes & Leg byes are NOT charged to bowler)
    int bowlerRunsConceded = runsBat;
    if (ball.extraType == ExtraType.wide || ball.extraType == ExtraType.noBall) {
      bowlerRunsConceded += extraRuns;
    }

    final bool bowlerGetsWicketCredit = ball.wicket != null &&
        ball.wicket!.type != WicketType.runOut &&
        ball.wicket!.type != WicketType.retiredHurt;

    final int addedBowlerWickets = bowlerGetsWicketCredit ? 1 : 0;
    final int addedLegalBallsBowled = isLegal ? 1 : 0;
    final int addedWidesCount = ball.extraType == ExtraType.wide ? 1 : 0;
    final int addedNoBallsCount = ball.extraType == ExtraType.noBall ? 1 : 0;

    newBowlingStats[ball.bowlerId] = currentBowler.copyWith(
      legalBalls: currentBowler.legalBalls + addedLegalBallsBowled,
      runsConceded: currentBowler.runsConceded + bowlerRunsConceded,
      wickets: currentBowler.wickets + addedBowlerWickets,
      wides: currentBowler.wides + addedWidesCount,
      noBalls: currentBowler.noBalls + addedNoBallsCount,
    );

    // Free hit state determination
    // Rule: Next ball is Free Hit if this ball was No Ball.
    // A wide bowled DURING a free hit keeps the free hit alive.
    // A legal ball on a free hit consumes the free hit.
    bool nextIsFreeHit = false;
    if (ball.extraType == ExtraType.noBall) {
      nextIsFreeHit = true;
    } else if (state.isFreeHit && !isLegal) {
      nextIsFreeHit = true;
    } else {
      nextIsFreeHit = false;
    }

    // Wickets handling
    int newWickets = state.wickets;
    final List<FallOfWicket> newFallOfWickets =
        List.from(state.fallOfWickets);
    bool needsNewBatter = false;
    String? dismissedBatterEnd;

    if (ball.wicket != null) {
      final bool isRetiredHurt = ball.wicket!.type == WicketType.retiredHurt;

      if (!isRetiredHurt) {
        newWickets += 1;
        final double currentOvers =
            (newLegalBalls ~/ 6) + ((newLegalBalls % 6) / 10.0);
        newFallOfWickets.add(
          FallOfWicket(
            wicketNumber: newWickets,
            score: newTotalRuns,
            overs: currentOvers,
            playerOutId: ball.wicket!.playerOutId,
          ),
        );
      }

      final outBatter = newBattingStats[ball.wicket!.playerOutId] ??
          BatterStats(playerId: ball.wicket!.playerOutId);
      newBattingStats[ball.wicket!.playerOutId] = outBatter.copyWith(
        isOut: !isRetiredHurt,
        howOut: _formatHowOut(ball.wicket!, ball.bowlerId),
      );

      needsNewBatter = true;
      dismissedBatterEnd = (ball.wicket!.playerOutId == ball.strikerId)
          ? 'striker'
          : 'nonStriker';
    }

    // Strike Rotation Logic:
    // Physical runs completed:
    // For normal ball: runsBat
    // For wide: runsBat is 0, extraRuns is 1 + runsRun -> runsRun = extraRuns - 1
    // For no-ball: runsBat (if off bat) or runs run
    // For bye / leg bye: extraRuns
    int runsActuallyRun = 0;
    if (ball.extraType == ExtraType.wide) {
      runsActuallyRun = max(0, extraRuns - 1);
    } else if (ball.extraType == ExtraType.noBall) {
      runsActuallyRun = runsBat;
    } else if (ball.extraType == ExtraType.bye ||
        ball.extraType == ExtraType.legBye) {
      runsActuallyRun = extraRuns;
    } else if (ball.wicket != null &&
        ball.wicket!.type == WicketType.runOut) {
      runsActuallyRun = ball.wicket!.runOutCompletedRuns;
    } else {
      // Normal ball
      runsActuallyRun = runsBat;
    }

    String currentStrikerId = ball.strikerId;
    String currentNonStrikerId = ball.nonStrikerId;

    // Odd-run rotation on the delivery
    if (runsActuallyRun % 2 != 0) {
      final temp = currentStrikerId;
      currentStrikerId = currentNonStrikerId;
      currentNonStrikerId = temp;
    }

    // If caught and batsmen crossed, swap
    if (ball.wicket != null &&
        ball.wicket!.type == WicketType.caught &&
        ball.wicket!.batsmenCrossed) {
      final temp = currentStrikerId;
      currentStrikerId = currentNonStrikerId;
      currentNonStrikerId = temp;
      dismissedBatterEnd = (dismissedBatterEnd == 'striker') ? 'nonStriker' : 'striker';
    }

    // Over boundary check (6th legal ball)
    final bool isOverCompleted = isLegal && (newLegalBalls % 6 == 0);
    bool needsNewBowler = false;
    String? previousBowlerId = state.previousBowlerId;

    if (isOverCompleted) {
      // Over-end swap: always swap strike at the end of the 6 legal balls
      final temp = currentStrikerId;
      currentStrikerId = currentNonStrikerId;
      currentNonStrikerId = temp;

      previousBowlerId = ball.bowlerId;
      needsNewBowler = true;
    }

    // Current over ball list tracking
    List<BallEvent> newCurrentOverBalls = List.from(state.currentOverBalls);
    if (isLegal && (state.legalBallsBowled % 6 == 0) && state.legalBallsBowled > 0) {
      // Previous over was finished, new over started on this delivery
      newCurrentOverBalls = [ball];
    } else {
      newCurrentOverBalls.add(ball);
    }

    // Maiden over check on over completion
    if (isOverCompleted) {
      final bowlerBallsThisOver =
          newCurrentOverBalls.where((b) => b.bowlerId == ball.bowlerId).toList();
      int runsInOver = 0;
      for (final b in bowlerBallsThisOver) {
        runsInOver += b.runsBat;
        if (b.extraType == ExtraType.wide || b.extraType == ExtraType.noBall) {
          runsInOver += b.extraRuns;
        }
      }
      if (runsInOver == 0 && bowlerBallsThisOver.isNotEmpty) {
        final bStats = newBowlingStats[ball.bowlerId]!;
        newBowlingStats[ball.bowlerId] =
            bStats.copyWith(maidens: bStats.maidens + 1);
      }
    }

    // Innings end / Chase complete check
    MatchPhase newPhase = MatchPhase.live;
    String? matchResult;

    final bool isAllOut = newWickets >= state.maxWickets;
    final bool isOversComplete = newLegalBalls >= (state.maxOvers * 6);

    if (state.inningsNo == 2 && state.target != null) {
      if (newTotalRuns >= state.target!) {
        // Target chased!
        newPhase = MatchPhase.completed;
        final wicketsInHand = state.maxWickets - newWickets;
        final totalBalls = state.maxOvers * 6;
        final ballsLeft = (totalBalls - newLegalBalls).clamp(0, totalBalls);
        final winnerName = (state.battingTeamName != null && state.battingTeamName!.trim().isNotEmpty)
            ? state.battingTeamName!.trim()
            : 'Winner';
        matchResult = MatchResultCalculator.formatSummary(
          winnerTeamName: winnerName,
          type: 'wickets',
          margin: max(0, wicketsInHand),
          ballsLeft: ballsLeft,
        );
        needsNewBowler = false;
        needsNewBatter = false;
      } else if (isAllOut || isOversComplete) {
        newPhase = MatchPhase.completed;
        final runsShort = (state.target! - 1) - newTotalRuns;
        if (runsShort == 0) {
          matchResult = MatchResultCalculator.formatSummary(
            winnerTeamName: '',
            type: 'tie',
          );
        } else {
          final winnerName = (state.bowlingTeamName != null && state.bowlingTeamName!.trim().isNotEmpty)
              ? state.bowlingTeamName!.trim()
              : 'Winner';
          matchResult = MatchResultCalculator.formatSummary(
            winnerTeamName: winnerName,
            type: 'runs',
            margin: runsShort,
          );
        }
        needsNewBowler = false;
        needsNewBatter = false;
      }
    } else if (state.inningsNo == 1) {
      if (isAllOut || isOversComplete) {
        newPhase = MatchPhase.inningsBreak;
        needsNewBowler = false;
        needsNewBatter = false;
      }
    }

    InningsRecord? newFirstInningsRecord = state.firstInningsRecord;
    if (state.inningsNo == 1 && newPhase == MatchPhase.inningsBreak) {
      newFirstInningsRecord = InningsRecord(
        inningsNo: 1,
        battingTeamId: state.battingTeamId,
        bowlingTeamId: state.bowlingTeamId,
        totalRuns: newTotalRuns,
        wickets: newWickets,
        legalBallsBowled: newLegalBalls,
        totalDeliveries: newTotalDeliveries,
        extras: newExtras,
        battingStats: newBattingStats,
        bowlingStats: newBowlingStats,
        fallOfWickets: newFallOfWickets,
      );
    }

    return ScoringState(
      matchId: state.matchId,
      inningsNo: state.inningsNo,
      battingTeamId: state.battingTeamId,
      bowlingTeamId: state.bowlingTeamId,
      battingTeamName: state.battingTeamName,
      bowlingTeamName: state.bowlingTeamName,
      totalRuns: newTotalRuns,
      wickets: newWickets,
      legalBallsBowled: newLegalBalls,
      totalDeliveries: newTotalDeliveries,
      strikerId: currentStrikerId,
      nonStrikerId: currentNonStrikerId,
      bowlerId: ball.bowlerId,
      previousBowlerId: previousBowlerId,
      isFreeHit: nextIsFreeHit,
      extras: newExtras,
      battingStats: newBattingStats,
      bowlingStats: newBowlingStats,
      fallOfWickets: newFallOfWickets,
      currentOverBalls: newCurrentOverBalls,
      allBalls: [...state.allBalls, ball],
      target: state.target,
      maxOvers: state.maxOvers,
      maxWickets: state.maxWickets,
      phase: newPhase,
      matchResult: matchResult,
      needsNewBowler: needsNewBowler,
      needsNewBatter: needsNewBatter,
      dismissedBatterEnd: dismissedBatterEnd,
      firstInningsRecord: newFirstInningsRecord,
    );
  }

  /// Undo the last delivery by removing the latest ball and refolding.
  static ScoringState undo({
    required ScoringState initialState,
    required List<BallEvent> allBalls,
  }) {
    if (allBalls.isEmpty) return initialState;
    final remainingBalls = allBalls.sublist(0, allBalls.length - 1);
    return fold(initialState: initialState, balls: remainingBalls);
  }

  /// Assign a new batter after a dismissal.
  static ScoringState setNewBatter(ScoringState state, String newBatterId) {
    final Map<String, BatterStats> newBattingStats =
        Map.from(state.battingStats);
    if (!newBattingStats.containsKey(newBatterId)) {
      newBattingStats[newBatterId] = BatterStats(playerId: newBatterId);
    }

    String newStriker = state.strikerId;
    String newNonStriker = state.nonStrikerId;

    if (state.dismissedBatterEnd == 'nonStriker') {
      newNonStriker = newBatterId;
    } else {
      newStriker = newBatterId;
    }

    return state.copyWith(
      strikerId: newStriker,
      nonStrikerId: newNonStriker,
      battingStats: newBattingStats,
      needsNewBatter: false,
      dismissedBatterEnd: null,
    );
  }

  /// Assign a new bowler at the start of a new over.
  static ScoringState setNewBowler(ScoringState state, String newBowlerId) {
    final Map<String, BowlerStats> newBowlingStats =
        Map.from(state.bowlingStats);
    if (!newBowlingStats.containsKey(newBowlerId)) {
      newBowlingStats[newBowlerId] = BowlerStats(playerId: newBowlerId);
    }

    return state.copyWith(
      bowlerId: newBowlerId,
      bowlingStats: newBowlingStats,
      currentOverBalls: [],
      needsNewBowler: false,
    );
  }

  /// Switch to 2nd innings with target = firstInningsRuns + 1.
  static ScoringState startSecondInnings({
    required ScoringState firstInningsState,
    required String newBattingTeamId,
    required String newBowlingTeamId,
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
  }) {
    final int target = firstInningsState.totalRuns + 1;
    final innings1Record = firstInningsState.firstInningsRecord ??
        InningsRecord(
          inningsNo: 1,
          battingTeamId: firstInningsState.battingTeamId,
          bowlingTeamId: firstInningsState.bowlingTeamId,
          totalRuns: firstInningsState.totalRuns,
          wickets: firstInningsState.wickets,
          legalBallsBowled: firstInningsState.legalBallsBowled,
          totalDeliveries: firstInningsState.totalDeliveries,
          extras: firstInningsState.extras,
          battingStats: firstInningsState.battingStats,
          bowlingStats: firstInningsState.bowlingStats,
          fallOfWickets: firstInningsState.fallOfWickets,
        );

    final Map<String, BatterStats> initialBatting = {
      strikerId: BatterStats(playerId: strikerId),
      nonStrikerId: BatterStats(playerId: nonStrikerId),
    };
    final Map<String, BowlerStats> initialBowling = {
      bowlerId: BowlerStats(playerId: bowlerId),
    };

    return ScoringState(
      matchId: firstInningsState.matchId,
      inningsNo: 2,
      firstInningsRecord: innings1Record,
      battingTeamId: newBattingTeamId,
      bowlingTeamId: newBowlingTeamId,
      totalRuns: 0,
      wickets: 0,
      legalBallsBowled: 0,
      totalDeliveries: 0,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
      previousBowlerId: null,
      isFreeHit: false,
      extras: const ExtrasSummary(),
      battingStats: initialBatting,
      bowlingStats: initialBowling,
      fallOfWickets: const [],
      currentOverBalls: const [],
      allBalls: firstInningsState.allBalls,
      target: target,
      maxOvers: firstInningsState.maxOvers,
      maxWickets: firstInningsState.maxWickets,
      phase: MatchPhase.live,
      matchResult: null,
      needsNewBowler: false,
      needsNewBatter: false,
      dismissedBatterEnd: null,
    );
  }

  static String _formatHowOut(WicketEvent wicket, String bowlerId) {
    switch (wicket.type) {
      case WicketType.bowled:
        return 'b $bowlerId';
      case WicketType.caught:
        return wicket.fielderId != null
            ? 'c ${wicket.fielderId} b $bowlerId'
            : 'c & b $bowlerId';
      case WicketType.lbw:
        return 'lbw b $bowlerId';
      case WicketType.stumped:
        return 'st ${wicket.fielderId ?? 'wk'} b $bowlerId';
      case WicketType.runOut:
        return wicket.fielderId != null
            ? 'run out (${wicket.fielderId})'
            : 'run out';
      case WicketType.hitWicket:
        return 'hit wicket b $bowlerId';
      case WicketType.retiredHurt:
        return 'retired hurt';
    }
  }
}
