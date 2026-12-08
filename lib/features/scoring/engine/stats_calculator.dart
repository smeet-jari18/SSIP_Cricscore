import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/models/match_result.dart';

class BowlingMatchStats {
  final int oversBalls; // count of legal balls bowled
  final int maidens;
  final int runsConceded;
  final int wickets;
  final int wides;
  final int noBalls;
  final double economy;

  const BowlingMatchStats({
    this.oversBalls = 0,
    this.maidens = 0,
    this.runsConceded = 0,
    this.wickets = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.economy = 0.0,
  });

  int get completedOvers => oversBalls ~/ 6;
  int get remainingBalls => oversBalls % 6;
  double get oversDisplay => completedOvers + (remainingBalls / 10.0);

  Map<String, dynamic> toMap() => {
        'overs_balls': oversBalls,
        'maidens': maidens,
        'runs_conceded': runsConceded,
        'wickets': wickets,
        'wides': wides,
        'no_balls': noBalls,
        'economy': economy,
      };

  factory BowlingMatchStats.fromMap(Map<String, dynamic> map) {
    return BowlingMatchStats(
      oversBalls: (map['overs_balls'] as num?)?.toInt() ?? 0,
      maidens: (map['maidens'] as num?)?.toInt() ?? 0,
      runsConceded: (map['runs_conceded'] as num?)?.toInt() ?? 0,
      wickets: (map['wickets'] as num?)?.toInt() ?? 0,
      wides: (map['wides'] as num?)?.toInt() ?? 0,
      noBalls: (map['no_balls'] as num?)?.toInt() ?? 0,
      economy: (map['economy'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class FieldingMatchStats {
  final int catches;
  final int stumpings;
  final int runOuts;

  const FieldingMatchStats({
    this.catches = 0,
    this.stumpings = 0,
    this.runOuts = 0,
  });

  Map<String, dynamic> toMap() => {
        'catches': catches,
        'stumpings': stumpings,
        'run_outs': runOuts,
      };

  factory FieldingMatchStats.fromMap(Map<String, dynamic> map) {
    return FieldingMatchStats(
      catches: (map['catches'] as num?)?.toInt() ?? 0,
      stumpings: (map['stumpings'] as num?)?.toInt() ?? 0,
      runOuts: (map['run_outs'] as num?)?.toInt() ?? 0,
    );
  }
}

class PlayerMatchStats {
  final String playerId;
  final String playerName;
  final String? uid;
  final String teamId;
  final String matchId;
  final DateTime matchDate;
  final int inningsBatted; // 1 if batted, 0 if DNB
  final int runs;
  final int balls; // wides and no-balls not counted as balls faced
  final int fours;
  final int sixes;
  final bool notOut;
  final String? outType;
  final double battingStrikeRate;
  final BowlingMatchStats bowling;
  final FieldingMatchStats fielding;
  final bool didPlay;
  final String result; // 'won' | 'lost' | 'tied' | 'no_result'
  final String? tournamentId;

  const PlayerMatchStats({
    required this.playerId,
    required this.playerName,
    this.uid,
    required this.teamId,
    required this.matchId,
    required this.matchDate,
    this.inningsBatted = 0,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.notOut = false,
    this.outType,
    this.battingStrikeRate = 0.0,
    this.bowling = const BowlingMatchStats(),
    this.fielding = const FieldingMatchStats(),
    this.didPlay = true,
    required this.result,
    this.tournamentId,
  });

  Map<String, dynamic> toMap() => {
        'player_id': playerId,
        'player_name': playerName,
        'uid': uid,
        'team_id': teamId,
        'match_id': matchId,
        'match_date': matchDate.toIso8601String(),
        'innings_batted': inningsBatted,
        'runs': runs,
        'balls': balls,
        'fours': fours,
        'sixes': sixes,
        'not_out': notOut,
        'out_type': outType,
        'batting_strike_rate': battingStrikeRate,
        'bowling': bowling.toMap(),
        'fielding': fielding.toMap(),
        'did_play': didPlay,
        'result': result,
        if (tournamentId != null) 'tournament_id': tournamentId,
      };

  factory PlayerMatchStats.fromMap(Map<String, dynamic> map) {
    return PlayerMatchStats(
      playerId: map['player_id'] as String? ?? '',
      playerName: map['player_name'] as String? ?? 'Player',
      uid: map['uid'] as String?,
      teamId: map['team_id'] as String? ?? '',
      matchId: map['match_id'] as String? ?? '',
      matchDate: map['match_date'] != null
          ? DateTime.tryParse(map['match_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      inningsBatted: (map['innings_batted'] as num?)?.toInt() ?? 0,
      runs: (map['runs'] as num?)?.toInt() ?? 0,
      balls: (map['balls'] as num?)?.toInt() ?? 0,
      fours: (map['fours'] as num?)?.toInt() ?? 0,
      sixes: (map['sixes'] as num?)?.toInt() ?? 0,
      notOut: map['not_out'] as bool? ?? false,
      outType: map['out_type'] as String?,
      battingStrikeRate: (map['batting_strike_rate'] as num?)?.toDouble() ?? 0.0,
      bowling: map['bowling'] != null
          ? BowlingMatchStats.fromMap(map['bowling'] as Map<String, dynamic>)
          : const BowlingMatchStats(),
      fielding: map['fielding'] != null
          ? FieldingMatchStats.fromMap(map['fielding'] as Map<String, dynamic>)
          : const FieldingMatchStats(),
      didPlay: map['did_play'] as bool? ?? true,
      result: map['result'] as String? ?? 'tied',
      tournamentId: map['tournament_id'] as String?,
    );
  }
}

class StatsCalculator {
  /// Pure Dart computation of PlayerMatchStats for all players in a completed match.
  static Map<String, PlayerMatchStats> compute({
    required CricketMatch match,
    required List<BallEvent> allBalls,
    required MatchResult result,
  }) {
    final Map<String, PlayerMatchStats> stats = {};

    // 1. Identify all players in the match squads
    final teamAPlayers = match.squads?.teamA ?? [];
    final teamBPlayers = match.squads?.teamB ?? [];
    final allPlayerIds = {...teamAPlayers, ...teamBPlayers};

    // If no explicit squads, extract from balls
    for (final b in allBalls) {
      if (b.isBallDelivery) {
        if (b.strikerId.isNotEmpty) allPlayerIds.add(b.strikerId);
        if (b.nonStrikerId.isNotEmpty) allPlayerIds.add(b.nonStrikerId);
        if (b.bowlerId.isNotEmpty) allPlayerIds.add(b.bowlerId);
        if (b.wicket?.playerOutId != null && b.wicket!.playerOutId.isNotEmpty) {
          allPlayerIds.add(b.wicket!.playerOutId);
        }
        if (b.wicket?.fielderId != null && b.wicket!.fielderId!.isNotEmpty) {
          allPlayerIds.add(b.wicket!.fielderId!);
        }
      }
    }

    // Determine result for team A and team B
    String teamAResult = 'tied';
    String teamBResult = 'tied';
    if (result.type == 'no_result') {
      teamAResult = 'no_result';
      teamBResult = 'no_result';
    } else if (result.type == 'tie') {
      teamAResult = 'tied';
      teamBResult = 'tied';
    } else if (result.winnerTeamId == match.teamAId) {
      teamAResult = 'won';
      teamBResult = 'lost';
    } else if (result.winnerTeamId == match.teamBId) {
      teamAResult = 'lost';
      teamBResult = 'won';
    }

    // 2. Aggregate Batting tracking
    final Map<String, int> batterRuns = {};
    final Map<String, int> batterBalls = {};
    final Map<String, int> batterFours = {};
    final Map<String, int> batterSixes = {};
    final Set<String> battersAtCrease = {};
    final Map<String, String> batterOutType = {};
    final Set<String> dismissedBatters = {};

    // 3. Aggregate Bowling tracking
    final Map<String, int> bowlerLegalBalls = {};
    final Map<String, int> bowlerRunsConceded = {};
    final Map<String, int> bowlerWickets = {};
    final Map<String, int> bowlerWides = {};
    final Map<String, int> bowlerNoBalls = {};
    // Over tracking for maidens: bowlerId -> Map<overKey, runsConcededInOver>
    final Map<String, Map<String, int>> bowlerOverRuns = {};
    final Map<String, Map<String, int>> bowlerOverBalls = {};

    // 4. Aggregate Fielding tracking
    final Map<String, int> fielderCatches = {};
    final Map<String, int> fielderStumpings = {};
    final Map<String, int> fielderRunOuts = {};

    // 5. Process every delivery
    for (final ball in allBalls) {
      if (!ball.isBallDelivery) continue;

      final striker = ball.strikerId;
      final nonStriker = ball.nonStrikerId;
      final bowler = ball.bowlerId;

      if (striker.isNotEmpty) battersAtCrease.add(striker);
      if (nonStriker.isNotEmpty) battersAtCrease.add(nonStriker);

      // --- Batting ---
      if (striker.isNotEmpty) {
        // Runs off bat
        batterRuns[striker] = (batterRuns[striker] ?? 0) + ball.runsBat;
        if (ball.runsBat == 4) {
          batterFours[striker] = (batterFours[striker] ?? 0) + 1;
        } else if (ball.runsBat == 6) {
          batterSixes[striker] = (batterSixes[striker] ?? 0) + 1;
        }

        // Balls faced: "wides and no balls not counting as balls faced for the batsman"
        // Byes and leg-byes count as balls faced, legal dot/runs count as balls faced.
        final bool countsAsBallFaced =
            ball.extraType != ExtraType.wide && ball.extraType != ExtraType.noBall;
        if (countsAsBallFaced) {
          batterBalls[striker] = (batterBalls[striker] ?? 0) + 1;
        }
      }

      // --- Bowling ---
      if (bowler.isNotEmpty) {
        // Runs conceded: bat runs + wide runs + no ball runs
        // "byes and leg byes not charged to the bowler"
        int chargedRuns = ball.runsBat;
        if (ball.extraType == ExtraType.wide || ball.extraType == ExtraType.noBall) {
          chargedRuns += ball.extraRuns;
        }
        bowlerRunsConceded[bowler] =
            (bowlerRunsConceded[bowler] ?? 0) + chargedRuns;

        // Legal balls bowled
        if (ball.isLegal) {
          bowlerLegalBalls[bowler] = (bowlerLegalBalls[bowler] ?? 0) + 1;
        }

        // Wides & No balls count
        if (ball.extraType == ExtraType.wide) {
          bowlerWides[bowler] = (bowlerWides[bowler] ?? 0) + 1;
        } else if (ball.extraType == ExtraType.noBall) {
          bowlerNoBalls[bowler] = (bowlerNoBalls[bowler] ?? 0) + 1;
        }

        // Over-level tracking for maidens
        final overKey = '${ball.inningsNo}_${ball.overNo}';
        bowlerOverRuns.putIfAbsent(bowler, () => {});
        bowlerOverRuns[bowler]![overKey] =
            (bowlerOverRuns[bowler]![overKey] ?? 0) + chargedRuns;

        bowlerOverBalls.putIfAbsent(bowler, () => {});
        if (ball.isLegal) {
          bowlerOverBalls[bowler]![overKey] =
              (bowlerOverBalls[bowler]![overKey] ?? 0) + 1;
        }
      }

      // --- Wickets & Fielding ---
      if (ball.isWicket && ball.wicket != null) {
        final w = ball.wicket!;
        final playerOut = w.playerOutId;
        if (playerOut.isNotEmpty) {
          dismissedBatters.add(playerOut);
          batterOutType[playerOut] = w.type.name;
        }

        // Bowler credited wickets:
        // "run out not credited to the bowler"
        // "retired hurt not credited to the bowler"
        final bool creditedToBowler = w.type != WicketType.runOut &&
            w.type != WicketType.retiredHurt;
        if (creditedToBowler && bowler.isNotEmpty) {
          bowlerWickets[bowler] = (bowlerWickets[bowler] ?? 0) + 1;
        }

        // Fielding credit
        final fielder = w.fielderId;
        if (fielder != null && fielder.isNotEmpty) {
          if (w.type == WicketType.caught) {
            fielderCatches[fielder] = (fielderCatches[fielder] ?? 0) + 1;
          } else if (w.type == WicketType.stumped) {
            fielderStumpings[fielder] = (fielderStumpings[fielder] ?? 0) + 1;
          } else if (w.type == WicketType.runOut) {
            fielderRunOuts[fielder] = (fielderRunOuts[fielder] ?? 0) + 1;
          }
        }
      }
    }

    // Maidens calculation: a full completed over (>= 6 legal balls) with 0 charged runs
    final Map<String, int> bowlerMaidens = {};
    for (final bowlerEntry in bowlerOverRuns.entries) {
      final bowlerId = bowlerEntry.key;
      int maidens = 0;
      for (final overEntry in bowlerEntry.value.entries) {
        final overKey = overEntry.key;
        final legalBallsInOver = bowlerOverBalls[bowlerId]?[overKey] ?? 0;
        final runsInOver = overEntry.value;
        if (legalBallsInOver >= 6 && runsInOver == 0) {
          maidens++;
        }
      }
      bowlerMaidens[bowlerId] = maidens;
    }

    // 6. Build PlayerMatchStats for each participant
    for (final playerId in allPlayerIds) {
      // Determine player metadata
      final playerData = match.players?[playerId];
      final String playerName = match.resolvePlayerName(playerId);
      final String? uid = playerData?['uid'] as String?;

      // Determine team
      String playerTeamId = match.teamAId;
      if (teamBPlayers.contains(playerId)) {
        playerTeamId = match.teamBId;
      } else if (playerData?['teamId'] != null) {
        playerTeamId = playerData!['teamId'].toString();
      }

      final String playerResult =
          playerTeamId == match.teamAId ? teamAResult : teamBResult;

      // Batting
      final bool hasBatted = battersAtCrease.contains(playerId) ||
          dismissedBatters.contains(playerId);
      final int inningsBatted = hasBatted ? 1 : 0;
      final int runs = batterRuns[playerId] ?? 0;
      final int balls = batterBalls[playerId] ?? 0;
      final int fours = batterFours[playerId] ?? 0;
      final int sixes = batterSixes[playerId] ?? 0;
      final String? outType = batterOutType[playerId];

      // Not out rule:
      // If player batted and was not dismissed OR was retired hurt: not_out = true
      // If player did not bat: not_out = false
      final bool isOut = dismissedBatters.contains(playerId) &&
          outType != WicketType.retiredHurt.name;
      final bool notOut = hasBatted && !isOut;

      final double battingStrikeRate =
          balls > 0 ? (runs / balls) * 100.0 : 0.0;

      // Bowling
      final int oversBalls = bowlerLegalBalls[playerId] ?? 0;
      final int runsConceded = bowlerRunsConceded[playerId] ?? 0;
      final int wickets = bowlerWickets[playerId] ?? 0;
      final int maidens = bowlerMaidens[playerId] ?? 0;
      final int wides = bowlerWides[playerId] ?? 0;
      final int noBalls = bowlerNoBalls[playerId] ?? 0;
      final double economy = oversBalls > 0
          ? (runsConceded / (oversBalls / 6.0))
          : 0.0;

      final bowlingStats = BowlingMatchStats(
        oversBalls: oversBalls,
        maidens: maidens,
        runsConceded: runsConceded,
        wickets: wickets,
        wides: wides,
        noBalls: noBalls,
        economy: double.parse(economy.toStringAsFixed(2)),
      );

      // Fielding
      final fieldingStats = FieldingMatchStats(
        catches: fielderCatches[playerId] ?? 0,
        stumpings: fielderStumpings[playerId] ?? 0,
        runOuts: fielderRunOuts[playerId] ?? 0,
      );

      stats[playerId] = PlayerMatchStats(
        playerId: playerId,
        playerName: playerName,
        uid: uid,
        teamId: playerTeamId,
        matchId: match.id,
        matchDate: match.scheduledAt,
        inningsBatted: inningsBatted,
        runs: runs,
        balls: balls,
        fours: fours,
        sixes: sixes,
        notOut: notOut,
        outType: outType,
        battingStrikeRate: double.parse(battingStrikeRate.toStringAsFixed(2)),
        bowling: bowlingStats,
        fielding: fieldingStats,
        didPlay: true,
        result: playerResult,
        tournamentId: match.tournamentId,
      );
    }

    return stats;
  }
}
