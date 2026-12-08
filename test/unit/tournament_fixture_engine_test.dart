import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_fixture_engine.dart';

void main() {
  group('Tournament Fixture Engine Unit Tests', () {
    const tournamentId = 'test_tourn_fixtures';

    // Helper to verify circle method constraints
    void verifyRoundRobinConstraints({
      required List<String> teamIds,
      required List<TournamentFixture> fixtures,
      required bool doubleRoundRobin,
    }) {
      final int n = teamIds.length;
      final int expectedSingleMatches = (n * (n - 1)) ~/ 2;
      final int expectedTotalMatches = doubleRoundRobin ? expectedSingleMatches * 2 : expectedSingleMatches;

      expect(
        fixtures.length,
        expectedTotalMatches,
        reason: 'Total match count must equal n*(n-1)/2 (or doubled)',
      );

      // Check 1: In any given round, no team plays more than once
      final Map<int, List<TournamentFixture>> byRound = {};
      for (final f in fixtures) {
        byRound.putIfAbsent(f.round, () => []).add(f);
      }

      for (final entry in byRound.entries) {
        final roundNum = entry.key;
        final roundMatches = entry.value;
        final Set<String> teamsInRound = {};

        for (final m in roundMatches) {
          expect(
            teamsInRound.contains(m.teamAId),
            false,
            reason: 'Team ${m.teamAId} plays twice in round $roundNum',
          );
          expect(
            teamsInRound.contains(m.teamBId),
            false,
            reason: 'Team ${m.teamBId} plays twice in round $roundNum',
          );
          teamsInRound.add(m.teamAId);
          teamsInRound.add(m.teamBId);
        }
      }

      // Check 2: Every pair of teams meets exactly 1 time (or 2 for double)
      final Map<String, int> pairMeetings = {};
      for (final f in fixtures) {
        final sortedPair = [f.teamAId, f.teamBId]..sort();
        final key = '${sortedPair[0]}_${sortedPair[1]}';
        pairMeetings[key] = (pairMeetings[key] ?? 0) + 1;
      }

      final int expectedMeetingsPerPair = doubleRoundRobin ? 2 : 1;
      for (int i = 0; i < teamIds.length; i++) {
        for (int j = i + 1; j < teamIds.length; j++) {
          final key = '${teamIds[i]}_${teamIds[j]}';
          expect(
            pairMeetings[key],
            expectedMeetingsPerPair,
            reason: 'Pair $key should meet exactly $expectedMeetingsPerPair time(s)',
          );
        }
      }
    }

    test('1. Round Robin for 4 teams (even count, single & double)', () {
      final teams = ['T1', 'T2', 'T3', 'T4'];
      final names = {for (var t in teams) t: 'Team $t'};

      // Single Round Robin
      final single = TournamentFixtureEngine.generateRoundRobin(
        tournamentId: tournamentId,
        teamIds: teams,
        teamNames: names,
        doubleRoundRobin: false,
      );
      verifyRoundRobinConstraints(teamIds: teams, fixtures: single, doubleRoundRobin: false);
      expect(single.length, 6); // 4 * 3 / 2 = 6

      // Double Round Robin
      final doubleLeg = TournamentFixtureEngine.generateRoundRobin(
        tournamentId: tournamentId,
        teamIds: teams,
        teamNames: names,
        doubleRoundRobin: true,
      );
      verifyRoundRobinConstraints(teamIds: teams, fixtures: doubleLeg, doubleRoundRobin: true);
      expect(doubleLeg.length, 12);
    });

    test('2. Round Robin for 3 teams (odd count with Bye)', () {
      final teams = ['T1', 'T2', 'T3'];
      final names = {for (var t in teams) t: 'Team $t'};

      final fixtures = TournamentFixtureEngine.generateRoundRobin(
        tournamentId: tournamentId,
        teamIds: teams,
        teamNames: names,
        doubleRoundRobin: false,
      );

      // 3 teams -> 3 matches total (each team plays 2 matches, gets 1 bye)
      expect(fixtures.length, 3);
      verifyRoundRobinConstraints(teamIds: teams, fixtures: fixtures, doubleRoundRobin: false);
    });

    test('3. Round Robin for 5, 6, and 8 teams', () {
      for (final count in [5, 6, 8]) {
        final teams = List.generate(count, (i) => 'T${i + 1}');
        final names = {for (var t in teams) t: 'Team $t'};

        final fixtures = TournamentFixtureEngine.generateRoundRobin(
          tournamentId: tournamentId,
          teamIds: teams,
          teamNames: names,
          doubleRoundRobin: false,
        );
        verifyRoundRobinConstraints(teamIds: teams, fixtures: fixtures, doubleRoundRobin: false);
      }
    });

    test('4. Group Stage distribution and fixtures (Snake seeding)', () {
      final teams = [
        TournamentTeam(teamId: 'T1', teamName: 'Team 1', seed: 1, registeredBy: 'u', createdAt: DateTime(2026, 1, 1)),
        TournamentTeam(teamId: 'T2', teamName: 'Team 2', seed: 2, registeredBy: 'u', createdAt: DateTime(2026, 1, 1)),
        TournamentTeam(teamId: 'T3', teamName: 'Team 3', seed: 3, registeredBy: 'u', createdAt: DateTime(2026, 1, 1)),
        TournamentTeam(teamId: 'T4', teamName: 'Team 4', seed: 4, registeredBy: 'u', createdAt: DateTime(2026, 1, 1)),
        TournamentTeam(teamId: 'T5', teamName: 'Team 5', seed: 5, registeredBy: 'u', createdAt: DateTime(2026, 1, 1)),
        TournamentTeam(teamId: 'T6', teamName: 'Team 6', seed: 6, registeredBy: 'u', createdAt: DateTime(2026, 1, 1)),
      ];

      final groups = TournamentFixtureEngine.distributeGroups(teams: teams, groupsCount: 2);
      expect(groups.keys.toList(), ['A', 'B']);
      // Snake draft: A gets 1, 4, 5; B gets 2, 3, 6
      expect(groups['A']!.map((t) => t.teamId).toList(), ['T1', 'T4', 'T5']);
      expect(groups['B']!.map((t) => t.teamId).toList(), ['T2', 'T3', 'T6']);

      final fixtures = TournamentFixtureEngine.generateGroupStage(
        tournamentId: tournamentId,
        groups: groups,
        doubleRoundRobin: false,
      );

      // Group A (3 teams = 3 matches), Group B (3 teams = 3 matches) -> Total 6 fixtures
      expect(fixtures.length, 6);
      expect(fixtures.where((f) => f.group == 'A').length, 3);
      expect(fixtures.where((f) => f.group == 'B').length, 3);
    });

    test('5. Knockout Bracket for power of two (4 and 8 teams)', () {
      final teams4 = List.generate(
        4,
        (i) => TournamentTeam(teamId: 'T${i + 1}', teamName: 'Team ${i + 1}', seed: i + 1, registeredBy: 'u', createdAt: DateTime.now()),
      );

      final fixtures4 = TournamentFixtureEngine.generateKnockoutBracket(
        tournamentId: tournamentId,
        seededTeams: teams4,
      );

      // 4 teams -> Semi-finals round 1 with 2 matches
      expect(fixtures4.length, 2);
      expect(fixtures4[0].stage, 'semi');
      expect(fixtures4[0].teamAId, 'T1');
      expect(fixtures4[0].teamBId, 'T4'); // 1 vs 4
      expect(fixtures4[1].teamAId, 'T2');
      expect(fixtures4[1].teamBId, 'T3'); // 2 vs 3
    });

    test('6. Knockout Bracket with Byes for non-power of two (5 teams)', () {
      final teams5 = List.generate(
        5,
        (i) => TournamentTeam(teamId: 'T${i + 1}', teamName: 'Team ${i + 1}', seed: i + 1, registeredBy: 'u', createdAt: DateTime.now()),
      );

      final fixtures5 = TournamentFixtureEngine.generateKnockoutBracket(
        tournamentId: tournamentId,
        seededTeams: teams5,
      );

      // 5 teams -> next power of 2 is 8. Byes = 8 - 5 = 3 (Seeds 1, 2, 3 get byes).
      // Remaining 2 teams (Seeds 4 and 5) play in qualifier match
      expect(fixtures5.length, 1);
      expect(fixtures5[0].stage, 'qualifier');
      expect(fixtures5[0].teamAId, 'T4');
      expect(fixtures5[0].teamBId, 'T5');
    });

    test('7. Cross-Group Next Stage progression (A1 vs B2, B1 vs A2)', () {
      final qualified = [
        (teamId: 'A1', teamName: 'Group A 1st'),
        (teamId: 'A2', teamName: 'Group A 2nd'),
        (teamId: 'B1', teamName: 'Group B 1st'),
        (teamId: 'B2', teamName: 'Group B 2nd'),
      ];

      final semiFixtures = TournamentFixtureEngine.generateNextKnockoutStage(
        tournamentId: tournamentId,
        nextStage: 'semi',
        qualifiedTeams: qualified,
        isCrossGroup: true,
      );

      expect(semiFixtures.length, 2);
      // Semi 1: A1 vs B2
      expect(semiFixtures[0].teamAId, 'A1');
      expect(semiFixtures[0].teamBId, 'B2');
      // Semi 2: B1 vs A2
      expect(semiFixtures[1].teamAId, 'B1');
      expect(semiFixtures[1].teamBId, 'A2');
    });
  });
}
