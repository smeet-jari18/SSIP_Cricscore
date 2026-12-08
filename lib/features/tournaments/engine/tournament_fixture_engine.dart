import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';

class TournamentFixtureEngine {
  /// Generates round-robin fixtures using the standard circle method.
  /// Handles odd team counts by inserting a bye; no team plays twice in a round.
  /// If [doubleRoundRobin] is true, generates home and away legs.
  static List<TournamentFixture> generateRoundRobin({
    required String tournamentId,
    required List<String> teamIds,
    required Map<String, String> teamNames,
    bool doubleRoundRobin = false,
    String? group,
    String stage = 'league',
    DateTime? startDate,
    String groundName = 'Tournament Ground',
    Duration intervalBetweenMatches = const Duration(hours: 4),
  }) {
    if (teamIds.length < 2) return [];

    final teams = List<String>.from(teamIds);
    final bool hasBye = teams.length.isOdd;
    if (hasBye) {
      teams.add('__bye__');
    }

    final int n = teams.length;
    final int singleRounds = n - 1;
    final int half = n ~/ 2;
    final fixtures = <TournamentFixture>[];

    final rotation = List<String>.from(teams);
    var currentTime = startDate ?? DateTime.now().add(const Duration(days: 1));
    int fixtureCounter = 1;

    // Single leg (First Half)
    for (int r = 0; r < singleRounds; r++) {
      final roundNumber = r + 1;
      for (int i = 0; i < half; i++) {
        final home = rotation[i];
        final away = rotation[n - 1 - i];

        if (home != '__bye__' && away != '__bye__') {
          // Alternate home/away slightly across rounds for fairness
          final bool swap = (r.isOdd && i == 0);
          final teamA = swap ? away : home;
          final teamB = swap ? home : away;

          fixtures.add(TournamentFixture(
            id: 'fix_${stage}_${group ?? "all"}_r${roundNumber}_$fixtureCounter',
            tournamentId: tournamentId,
            round: roundNumber,
            stage: stage,
            group: group,
            teamAId: teamA,
            teamBId: teamB,
            teamAName: teamNames[teamA] ?? 'Team $teamA',
            teamBName: teamNames[teamB] ?? 'Team $teamB',
            scheduledAt: currentTime,
            groundName: groundName,
            status: 'scheduled',
          ));
          fixtureCounter++;
          currentTime = currentTime.add(intervalBetweenMatches);
        }
      }

      // Circle rotation: keep index 0 fixed, rotate others clockwise
      final fixed = rotation[0];
      final rest = rotation.sublist(1);
      final last = rest.removeLast();
      rest.insert(0, last);
      rotation
        ..clear()
        ..add(fixed)
        ..addAll(rest);
    }

    // Double round-robin (Second Leg: reverse home/away)
    if (doubleRoundRobin) {
      final int firstLegCount = fixtures.length;
      for (int i = 0; i < firstLegCount; i++) {
        final firstLeg = fixtures[i];
        final secondRoundNumber = firstLeg.round + singleRounds;

        fixtures.add(TournamentFixture(
          id: 'fix_${stage}_${group ?? "all"}_r${secondRoundNumber}_$fixtureCounter',
          tournamentId: tournamentId,
          round: secondRoundNumber,
          stage: stage,
          group: group,
          teamAId: firstLeg.teamBId,
          teamBId: firstLeg.teamAId,
          teamAName: firstLeg.teamBName,
          teamBName: firstLeg.teamAName,
          scheduledAt: currentTime,
          groundName: groundName,
          status: 'scheduled',
        ));
        fixtureCounter++;
        currentTime = currentTime.add(intervalBetweenMatches);
      }
    }

    return fixtures;
  }

  /// Splits teams into balanced groups by seed (Snake distribution).
  static Map<String, List<TournamentTeam>> distributeGroups({
    required List<TournamentTeam> teams,
    int groupsCount = 2,
  }) {
    if (groupsCount <= 1) {
      return {'A': List<TournamentTeam>.from(teams)};
    }

    // Sort by seed if available, then by name
    final sorted = List<TournamentTeam>.from(teams)
      ..sort((a, b) {
        if (a.seed != null && b.seed != null) {
          return a.seed!.compareTo(b.seed!);
        }
        if (a.seed != null) return -1;
        if (b.seed != null) return 1;
        return a.teamName.compareTo(b.teamName);
      });

    final Map<String, List<TournamentTeam>> groups = {};
    for (int i = 0; i < groupsCount; i++) {
      final label = String.fromCharCode('A'.codeUnitAt(0) + i);
      groups[label] = [];
    }

    // Snake draft distribution: 1->A, 2->B, 3->B, 4->A
    bool forward = true;
    int groupIdx = 0;
    for (final team in sorted) {
      final label = String.fromCharCode('A'.codeUnitAt(0) + groupIdx);
      groups[label]!.add(team.copyWith(group: label));

      if (forward) {
        if (groupIdx == groupsCount - 1) {
          forward = false;
        } else {
          groupIdx++;
        }
      } else {
        if (groupIdx == 0) {
          forward = true;
        } else {
          groupIdx--;
        }
      }
    }

    return groups;
  }

  /// Generates group stage fixtures for all groups.
  static List<TournamentFixture> generateGroupStage({
    required String tournamentId,
    required Map<String, List<TournamentTeam>> groups,
    bool doubleRoundRobin = false,
    DateTime? startDate,
    String groundName = 'Tournament Ground',
  }) {
    final allFixtures = <TournamentFixture>[];
    DateTime currentStart = startDate ?? DateTime.now().add(const Duration(days: 1));

    for (final entry in groups.entries) {
      final groupLabel = entry.key;
      final groupTeams = entry.value;
      final teamIds = groupTeams.map((t) => t.teamId).toList();
      final teamNames = {for (var t in groupTeams) t.teamId: t.teamName};

      final groupFixtures = generateRoundRobin(
        tournamentId: tournamentId,
        teamIds: teamIds,
        teamNames: teamNames,
        doubleRoundRobin: doubleRoundRobin,
        group: groupLabel,
        stage: 'league',
        startDate: currentStart,
        groundName: groundName,
      );

      allFixtures.addAll(groupFixtures);
      currentStart = currentStart.add(const Duration(days: 1));
    }

    return allFixtures;
  }

  /// Generates initial knockout round fixtures for seeded teams.
  /// Handles non-power-of-two team counts with byes for top seeds.
  static List<TournamentFixture> generateKnockoutBracket({
    required String tournamentId,
    required List<TournamentTeam> seededTeams,
    DateTime? startDate,
    String groundName = 'Tournament Ground',
    bool includeThirdPlace = false,
  }) {
    if (seededTeams.length < 2) return [];

    final count = seededTeams.length;
    final int p = nextPowerOfTwo(count);
    final int byesCount = p - count;

    // Team ordering: Seed 1 to N
    final sorted = List<TournamentTeam>.from(seededTeams)
      ..sort((a, b) => (a.seed ?? 999).compareTo(b.seed ?? 999));

    final String initialStage = _stageForPowerOfTwo(p);
    final fixtures = <TournamentFixture>[];
    var scheduled = startDate ?? DateTime.now().add(const Duration(days: 1));
    int fixtureNum = 1;

    if (byesCount == 0) {
      // Clean power of two: 1 vs P, 2 vs P-1, etc. or traditional bracket pairing
      final pairs = _standardBracketPairs(sorted);
      for (final pair in pairs) {
        fixtures.add(TournamentFixture(
          id: 'fix_${initialStage}_$fixtureNum',
          tournamentId: tournamentId,
          round: 1,
          stage: initialStage,
          teamAId: pair[0].teamId,
          teamBId: pair[1].teamId,
          teamAName: pair[0].teamName,
          teamBName: pair[1].teamName,
          scheduledAt: scheduled,
          groundName: groundName,
          status: 'scheduled',
        ));
        fixtureNum++;
        scheduled = scheduled.add(const Duration(hours: 4));
      }
    } else {
      // Non-power of two: Top `byesCount` teams get BYE to round 2.
      // Remaining `2 * (count - p/2)` teams play in round 1 (qualifiers).
      final numMatchesInRound1 = count - (p ~/ 2);
      final playInTeams = sorted.sublist(byesCount);

      for (int i = 0; i < numMatchesInRound1; i++) {
        final teamA = playInTeams[i];
        final teamB = playInTeams[playInTeams.length - 1 - i];

        fixtures.add(TournamentFixture(
          id: 'fix_qualifier_$fixtureNum',
          tournamentId: tournamentId,
          round: 1,
          stage: 'qualifier',
          teamAId: teamA.teamId,
          teamBId: teamB.teamId,
          teamAName: teamA.teamName,
          teamBName: teamB.teamName,
          scheduledAt: scheduled,
          groundName: groundName,
          status: 'scheduled',
        ));
        fixtureNum++;
        scheduled = scheduled.add(const Duration(hours: 4));
      }
    }

    return fixtures;
  }

  /// Generates next knockout stage (e.g. Semi-Finals, Final) from cross-group standings
  /// or previous round winners.
  static List<TournamentFixture> generateNextKnockoutStage({
    required String tournamentId,
    required String nextStage, // 'semi' | 'final' | 'third_place' | 'quarter'
    required List<({String teamId, String teamName})> qualifiedTeams,
    DateTime? scheduledAt,
    String groundName = 'Tournament Ground',
    bool isCrossGroup = false,
  }) {
    final fixtures = <TournamentFixture>[];
    if (qualifiedTeams.length < 2) return [];

    var matchTime = scheduledAt ?? DateTime.now().add(const Duration(days: 2));
    int fixId = 1;

    if (isCrossGroup && qualifiedTeams.length == 4) {
      // Cross-group pairing: A1 vs B2, B1 vs A2
      // Expecting order: [A1, A2, B1, B2]
      final a1 = qualifiedTeams[0];
      final a2 = qualifiedTeams[1];
      final b1 = qualifiedTeams[2];
      final b2 = qualifiedTeams[3];

      fixtures.add(TournamentFixture(
        id: 'fix_${nextStage}_1',
        tournamentId: tournamentId,
        round: 2,
        stage: nextStage,
        teamAId: a1.teamId,
        teamBId: b2.teamId,
        teamAName: a1.teamName,
        teamBName: b2.teamName,
        scheduledAt: matchTime,
        groundName: groundName,
        status: 'scheduled',
      ));

      fixtures.add(TournamentFixture(
        id: 'fix_${nextStage}_2',
        tournamentId: tournamentId,
        round: 2,
        stage: nextStage,
        teamAId: b1.teamId,
        teamBId: a2.teamId,
        teamAName: b1.teamName,
        teamBName: a2.teamName,
        scheduledAt: matchTime.add(const Duration(hours: 4)),
        groundName: groundName,
        status: 'scheduled',
      ));
    } else {
      // Sequential pairing: 0 vs 1, 2 vs 3
      for (int i = 0; i < qualifiedTeams.length; i += 2) {
        if (i + 1 < qualifiedTeams.length) {
          final tA = qualifiedTeams[i];
          final tB = qualifiedTeams[i + 1];
          fixtures.add(TournamentFixture(
            id: 'fix_${nextStage}_$fixId',
            tournamentId: tournamentId,
            round: 3,
            stage: nextStage,
            teamAId: tA.teamId,
            teamBId: tB.teamId,
            teamAName: tA.teamName,
            teamBName: tB.teamName,
            scheduledAt: matchTime,
            groundName: groundName,
            status: 'scheduled',
          ));
          fixId++;
          matchTime = matchTime.add(const Duration(hours: 4));
        }
      }
    }

    return fixtures;
  }

  static int nextPowerOfTwo(int n) {
    int p = 1;
    while (p < n) {
      p <<= 1;
    }
    return p;
  }

  static String _stageForPowerOfTwo(int p) {
    if (p <= 2) return 'final';
    if (p <= 4) return 'semi';
    if (p <= 8) return 'quarter';
    return 'round_of_$p';
  }

  static List<List<TournamentTeam>> _standardBracketPairs(List<TournamentTeam> teams) {
    final int n = teams.length;
    final pairs = <List<TournamentTeam>>[];
    if (n == 2) {
      pairs.add([teams[0], teams[1]]);
    } else if (n == 4) {
      pairs.add([teams[0], teams[3]]); // 1 vs 4
      pairs.add([teams[1], teams[2]]); // 2 vs 3
    } else if (n == 8) {
      pairs.add([teams[0], teams[7]]); // 1 vs 8
      pairs.add([teams[3], teams[4]]); // 4 vs 5
      pairs.add([teams[1], teams[6]]); // 2 vs 7
      pairs.add([teams[2], teams[5]]); // 3 vs 6
    } else {
      for (int i = 0; i < n ~/ 2; i++) {
        pairs.add([teams[i], teams[n - 1 - i]]);
      }
    }
    return pairs;
  }
}

