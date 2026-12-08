import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';

class TournamentStandingRow {
  final String teamId;
  final String teamName;
  final String? group;
  final int played;
  final int won;
  final int lost;
  final int tied;
  final int noResult;
  final int points;
  final int runsFor;
  final int ballsFaced;
  final double oversForDecimal;
  final int runsAgainst;
  final int ballsBowled;
  final double oversAgainstDecimal;
  final double nrr;
  final List<String> form; // Last 5 results: 'W', 'L', 'T', 'N'

  const TournamentStandingRow({
    required this.teamId,
    required this.teamName,
    this.group,
    this.played = 0,
    this.won = 0,
    this.lost = 0,
    this.tied = 0,
    this.noResult = 0,
    this.points = 0,
    this.runsFor = 0,
    this.ballsFaced = 0,
    this.oversForDecimal = 0.0,
    this.runsAgainst = 0,
    this.ballsBowled = 0,
    this.oversAgainstDecimal = 0.0,
    this.nrr = 0.0,
    this.form = const [],
  });

  String get nrrFormatted {
    final prefix = nrr > 0 ? '+' : '';
    return '$prefix${nrr.toStringAsFixed(3)}';
  }

  TournamentStandingRow copyWith({
    String? teamId,
    String? teamName,
    String? group,
    int? played,
    int? won,
    int? lost,
    int? tied,
    int? noResult,
    int? points,
    int? runsFor,
    int? ballsFaced,
    double? oversForDecimal,
    int? runsAgainst,
    int? ballsBowled,
    double? oversAgainstDecimal,
    double? nrr,
    List<String>? form,
  }) {
    return TournamentStandingRow(
      teamId: teamId ?? this.teamId,
      teamName: teamName ?? this.teamName,
      group: group ?? this.group,
      played: played ?? this.played,
      won: won ?? this.won,
      lost: lost ?? this.lost,
      tied: tied ?? this.tied,
      noResult: noResult ?? this.noResult,
      points: points ?? this.points,
      runsFor: runsFor ?? this.runsFor,
      ballsFaced: ballsFaced ?? this.ballsFaced,
      oversForDecimal: oversForDecimal ?? this.oversForDecimal,
      runsAgainst: runsAgainst ?? this.runsAgainst,
      ballsBowled: ballsBowled ?? this.ballsBowled,
      oversAgainstDecimal: oversAgainstDecimal ?? this.oversAgainstDecimal,
      nrr: nrr ?? this.nrr,
      form: form ?? this.form,
    );
  }
}

class TournamentStandingsEngine {
  /// Computes standings and exact NRR for a list of teams and fixtures.
  /// Follows official ICC / standard cricket rules:
  /// - Overs as decimals: balls / 6.0 (never 3.4 display)
  /// - If a team is all out, the FULL quota of overs (maxOvers * 6 balls) is used for overs faced.
  /// - Team batting second reaching target uses actual balls faced.
  /// - Excludes matches marked 'no_result', 'walkover', or 'cancelled' from NRR.
  /// - Walkover awards win points with zero NRR effect.
  /// - Sort order: Points -> Wins -> NRR -> Head-to-Head -> Team Name.
  static List<TournamentStandingRow> computeStandings({
    required List<TournamentTeam> teams,
    required List<TournamentFixture> fixtures,
    required TournamentPointsConfig pointsConfig,
    required int maxOvers,
  }) {
    // 1. Initialize stats accumulator for each team
    final Map<String, _TeamAccumulator> map = {};
    for (final t in teams) {
      map[t.teamId] = _TeamAccumulator(
        teamId: t.teamId,
        teamName: t.teamName,
        group: t.group,
      );
    }

    final int maxBallsQuota = maxOvers * 6;

    // Sort fixtures chronologically for proper Form guide (last 5 results)
    final sortedFixtures = List<TournamentFixture>.from(fixtures)
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

    // Map for Head-to-Head tracking: 'teamA_teamB' -> winnerTeamId
    final Map<String, String> headToHeadWinners = {};

    for (final fix in sortedFixtures) {
      final aAcc = map[fix.teamAId];
      final bAcc = map[fix.teamBId];
      if (aAcc == null || bAcc == null) continue;

      // Handle Cancelled: completely ignored
      if (fix.status == 'cancelled') continue;

      // Handle Walkover: winner gets win points, loser gets loss points, NO NRR impact
      if (fix.status == 'walkover') {
        aAcc.played++;
        bAcc.played++;

        final winnerId = fix.resultSummary?.winnerTeamId;
        if (winnerId == fix.teamAId) {
          aAcc.won++;
          aAcc.points += pointsConfig.win;
          aAcc.addForm('W');
          bAcc.lost++;
          bAcc.points += pointsConfig.loss;
          bAcc.addForm('L');
          headToHeadWinners['${fix.teamAId}_${fix.teamBId}'] = fix.teamAId;
          headToHeadWinners['${fix.teamBId}_${fix.teamAId}'] = fix.teamAId;
        } else if (winnerId == fix.teamBId) {
          bAcc.won++;
          bAcc.points += pointsConfig.win;
          bAcc.addForm('W');
          aAcc.lost++;
          aAcc.points += pointsConfig.loss;
          aAcc.addForm('L');
          headToHeadWinners['${fix.teamAId}_${fix.teamBId}'] = fix.teamBId;
          headToHeadWinners['${fix.teamBId}_${fix.teamAId}'] = fix.teamBId;
        }
        continue;
      }

      // Handle No Result: both teams receive no_result points, NO NRR impact
      if (fix.status == 'no_result') {
        aAcc.played++;
        bAcc.played++;
        aAcc.noResult++;
        bAcc.noResult++;
        aAcc.points += pointsConfig.noResult;
        bAcc.points += pointsConfig.noResult;
        aAcc.addForm('N');
        bAcc.addForm('N');
        continue;
      }

      // Handle Completed match: updates Played, Points, Form, and NRR
      if (fix.status == 'completed' && fix.resultSummary != null) {
        final res = fix.resultSummary!;
        aAcc.played++;
        bAcc.played++;

        // Outcome (Points & Form)
        final winnerId = res.winnerTeamId;
        if (winnerId == null || winnerId.isEmpty || winnerId == 'tie') {
          // Tied match
          aAcc.tied++;
          bAcc.tied++;
          aAcc.points += pointsConfig.tie;
          bAcc.points += pointsConfig.tie;
          aAcc.addForm('T');
          bAcc.addForm('T');
        } else if (winnerId == fix.teamAId) {
          aAcc.won++;
          aAcc.points += pointsConfig.win;
          aAcc.addForm('W');
          bAcc.lost++;
          bAcc.points += pointsConfig.loss;
          bAcc.addForm('L');
          headToHeadWinners['${fix.teamAId}_${fix.teamBId}'] = fix.teamAId;
          headToHeadWinners['${fix.teamBId}_${fix.teamAId}'] = fix.teamAId;
        } else if (winnerId == fix.teamBId) {
          bAcc.won++;
          bAcc.points += pointsConfig.win;
          bAcc.addForm('W');
          aAcc.lost++;
          aAcc.points += pointsConfig.loss;
          aAcc.addForm('L');
          headToHeadWinners['${fix.teamAId}_${fix.teamBId}'] = fix.teamBId;
          headToHeadWinners['${fix.teamBId}_${fix.teamAId}'] = fix.teamBId;
        }

        // NRR Accumulation:
        // Team A Batting:
        // If team A all out, full overs quota (maxBallsQuota) is charged to Team A faced & Team B bowled.
        // Otherwise, actual balls faced are charged.
        final int teamABallsCharged = res.teamAAllOut
            ? maxBallsQuota
            : (res.teamABalls > 0 ? res.teamABalls : maxBallsQuota);

        aAcc.runsFor += res.teamARuns;
        aAcc.ballsFaced += teamABallsCharged;

        bAcc.runsAgainst += res.teamARuns;
        bAcc.ballsBowled += teamABallsCharged;

        // Team B Batting:
        // If team B all out, full overs quota is charged to Team B faced & Team A bowled.
        // Otherwise, actual balls faced are charged.
        final int teamBBallsCharged = res.teamBAllOut
            ? maxBallsQuota
            : (res.teamBBalls > 0 ? res.teamBBalls : maxBallsQuota);

        bAcc.runsFor += res.teamBRuns;
        bAcc.ballsFaced += teamBBallsCharged;

        aAcc.runsAgainst += res.teamBRuns;
        aAcc.ballsBowled += teamBBallsCharged;
      }
    }

    // 2. Finalize NRR and convert to StandingRow objects
    final rows = map.values.map((acc) {
      final double oversFor = acc.ballsFaced > 0 ? acc.ballsFaced / 6.0 : 0.0;
      final double oversAgainst = acc.ballsBowled > 0 ? acc.ballsBowled / 6.0 : 0.0;

      final double runRateFor = oversFor > 0 ? acc.runsFor / oversFor : 0.0;
      final double runRateAgainst = oversAgainst > 0 ? acc.runsAgainst / oversAgainst : 0.0;

      final double nrr = double.parse((runRateFor - runRateAgainst).toStringAsFixed(3));

      return TournamentStandingRow(
        teamId: acc.teamId,
        teamName: acc.teamName,
        group: acc.group,
        played: acc.played,
        won: acc.won,
        lost: acc.lost,
        tied: acc.tied,
        noResult: acc.noResult,
        points: acc.points,
        runsFor: acc.runsFor,
        ballsFaced: acc.ballsFaced,
        oversForDecimal: oversFor,
        runsAgainst: acc.runsAgainst,
        ballsBowled: acc.ballsBowled,
        oversAgainstDecimal: oversAgainst,
        nrr: nrr,
        form: acc.form.reversed.take(5).toList(), // Last 5 matches (most recent first)
      );
    }).toList();

    // 3. Multi-tier Sorting:
    // 1) Points desc
    // 2) Wins desc
    // 3) NRR desc
    // 4) Head-to-head between tied teams
    // 5) Team Name asc
    rows.sort((a, b) {
      if (b.points != a.points) {
        return b.points.compareTo(a.points);
      }
      if (b.won != a.won) {
        return b.won.compareTo(a.won);
      }
      if (b.nrr != a.nrr) {
        return b.nrr.compareTo(a.nrr);
      }
      // Head-to-head check
      final h2hKey = '${a.teamId}_${b.teamId}';
      if (headToHeadWinners.containsKey(h2hKey)) {
        final winner = headToHeadWinners[h2hKey];
        if (winner == a.teamId) return -1;
        if (winner == b.teamId) return 1;
      }
      // Alphabetical fallback
      return a.teamName.toLowerCase().compareTo(b.teamName.toLowerCase());
    });

    return rows;
  }
}

class _TeamAccumulator {
  final String teamId;
  final String teamName;
  final String? group;
  int played = 0;
  int won = 0;
  int lost = 0;
  int tied = 0;
  int noResult = 0;
  int points = 0;
  int runsFor = 0;
  int ballsFaced = 0;
  int runsAgainst = 0;
  int ballsBowled = 0;
  final List<String> form = [];

  _TeamAccumulator({
    required this.teamId,
    required this.teamName,
    this.group,
  });

  void addForm(String outcome) {
    form.add(outcome);
  }
}
