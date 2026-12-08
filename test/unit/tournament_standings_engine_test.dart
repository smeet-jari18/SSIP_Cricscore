import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_standings_engine.dart';

void main() {
  group('Tournament Standings & NRR Engine Unit Tests', () {
    const pointsConfig = TournamentPointsConfig(win: 2, tie: 1, noResult: 1, loss: 0);
    const int maxOvers = 20; // 120 balls

    final teamA = TournamentTeam(teamId: 'team_A', teamName: 'Alpha Titans', registeredBy: 'u', createdAt: DateTime.now());
    final teamB = TournamentTeam(teamId: 'team_B', teamName: 'Beta Warriors', registeredBy: 'u', createdAt: DateTime.now());
    final teamC = TournamentTeam(teamId: 'team_C', teamName: 'Gamma Royals', registeredBy: 'u', createdAt: DateTime.now());

    test('1. Exact NRR Calculation with hand-calculated example table & All-Out edge case', () {
      // Match 1: Team A (160/4 in 20.0 ov) vs Team B (140/7 in 20.0 ov)
      // Team A won by 20 runs
      final match1 = TournamentFixture(
        id: 'fix_1',
        tournamentId: 'tourn_1',
        round: 1,
        teamAId: 'team_A',
        teamBId: 'team_B',
        teamAName: 'Alpha Titans',
        teamBName: 'Beta Warriors',
        scheduledAt: DateTime(2026, 11, 10, 10, 0),
        status: 'completed',
        resultSummary: const TournamentFixtureResultSummary(
          winnerTeamId: 'team_A',
          marginText: 'Alpha Titans won by 20 runs',
          teamARuns: 160,
          teamABalls: 120, // 20.0 ov
          teamAAllOut: false,
          teamBRuns: 140,
          teamBBalls: 120, // 20.0 ov
          teamBAllOut: false,
        ),
      );

      // Match 2: Team B (120 all out in 14.2 ov = 86 balls) vs Team C (121/2 in 10.0 ov = 60 balls)
      // Team C won by 8 wickets.
      // Crucial rule: Team B all out -> full 120 balls charged to Team B faced & Team C bowled!
      // Team C chased in 60 balls -> actual 60 balls charged to Team C faced & Team B bowled!
      final match2 = TournamentFixture(
        id: 'fix_2',
        tournamentId: 'tourn_1',
        round: 1,
        teamAId: 'team_B',
        teamBId: 'team_C',
        teamAName: 'Beta Warriors',
        teamBName: 'Gamma Royals',
        scheduledAt: DateTime(2026, 11, 10, 14, 0),
        status: 'completed',
        resultSummary: const TournamentFixtureResultSummary(
          winnerTeamId: 'team_C',
          marginText: 'Gamma Royals won by 8 wickets',
          teamARuns: 120,
          teamABalls: 86, // 14.2 ov
          teamAAllOut: true, // ALL OUT!
          teamBRuns: 121,
          teamBBalls: 60, // 10.0 ov
          teamBAllOut: false,
        ),
      );

      final standings = TournamentStandingsEngine.computeStandings(
        teams: [teamA, teamB, teamC],
        fixtures: [match1, match2],
        pointsConfig: pointsConfig,
        maxOvers: maxOvers,
      );

      expect(standings.length, 3);

      // 1st: Team C (1 played, 1 won, 2 pts, NRR = (121/10.0) - (120/20.0) = 12.100 - 6.000 = +6.100)
      final rowC = standings.firstWhere((r) => r.teamId == 'team_C');
      expect(rowC.played, 1);
      expect(rowC.won, 1);
      expect(rowC.points, 2);
      expect(rowC.runsFor, 121);
      expect(rowC.oversForDecimal, 10.0);
      expect(rowC.runsAgainst, 120);
      expect(rowC.oversAgainstDecimal, 20.0);
      expect(rowC.nrr, 6.100);
      expect(rowC.nrrFormatted, '+6.100');
      expect(rowC.form, ['W']);

      // 2nd: Team A (1 played, 1 won, 2 pts, NRR = (160/20.0) - (140/20.0) = 8.000 - 7.000 = +1.000)
      final rowA = standings.firstWhere((r) => r.teamId == 'team_A');
      expect(rowA.played, 1);
      expect(rowA.won, 1);
      expect(rowA.points, 2);
      expect(rowA.runsFor, 160);
      expect(rowA.oversForDecimal, 20.0);
      expect(rowA.runsAgainst, 140);
      expect(rowA.oversAgainstDecimal, 20.0);
      expect(rowA.nrr, 1.000);
      expect(rowA.nrrFormatted, '+1.000');
      expect(rowA.form, ['W']);

      // 3rd: Team B (2 played, 0 won, 2 lost, 0 pts)
      // Runs For = 140 + 120 = 260
      // Overs For = 20.0 + 20.0 (all out) = 40.0 ov (240 balls) -> RR For = 260 / 40.0 = 6.500
      // Runs Against = 160 + 121 = 281
      // Overs Against = 20.0 + 10.0 (chase) = 30.0 ov (180 balls) -> RR Against = 281 / 30.0 = 9.3667
      // NRR = 6.500 - 9.3667 = -2.867
      final rowB = standings.firstWhere((r) => r.teamId == 'team_B');
      expect(rowB.played, 2);
      expect(rowB.won, 0);
      expect(rowB.lost, 2);
      expect(rowB.points, 0);
      expect(rowB.runsFor, 260);
      expect(rowB.ballsFaced, 240);
      expect(rowB.oversForDecimal, 40.0);
      expect(rowB.runsAgainst, 281);
      expect(rowB.ballsBowled, 180);
      expect(rowB.oversAgainstDecimal, 30.0);
      expect(rowB.nrr, -2.867);
      expect(rowB.nrrFormatted, '-2.867');
      expect(rowB.form, ['L', 'L']);

      // Verification of table rank order: 1st Team C, 2nd Team A, 3rd Team B
      expect(standings[0].teamId, 'team_C');
      expect(standings[1].teamId, 'team_A');
      expect(standings[2].teamId, 'team_B');
    });

    test('2. Walkover: Winner receives win points with ZERO NRR impact', () {
      final walkoverFix = TournamentFixture(
        id: 'fix_walkover',
        tournamentId: 'tourn_1',
        round: 2,
        teamAId: 'team_A',
        teamBId: 'team_B',
        teamAName: 'Alpha Titans',
        teamBName: 'Beta Warriors',
        scheduledAt: DateTime(2026, 11, 11, 10, 0),
        status: 'walkover',
        resultSummary: const TournamentFixtureResultSummary(
          winnerTeamId: 'team_A',
          marginText: 'Walkover awarded to Alpha Titans',
        ),
      );

      final standings = TournamentStandingsEngine.computeStandings(
        teams: [teamA, teamB],
        fixtures: [walkoverFix],
        pointsConfig: pointsConfig,
        maxOvers: maxOvers,
      );

      final rowA = standings.firstWhere((r) => r.teamId == 'team_A');
      final rowB = standings.firstWhere((r) => r.teamId == 'team_B');

      expect(rowA.points, 2);
      expect(rowA.won, 1);
      expect(rowA.runsFor, 0);
      expect(rowA.oversForDecimal, 0.0);
      expect(rowA.nrr, 0.0); // No NRR distortion!
      expect(rowA.form, ['W']);

      expect(rowB.points, 0);
      expect(rowB.lost, 1);
      expect(rowB.nrr, 0.0);
      expect(rowB.form, ['L']);
    });

    test('3. No Result: Both teams receive no_result points with ZERO NRR impact', () {
      final nrFix = TournamentFixture(
        id: 'fix_nr',
        tournamentId: 'tourn_1',
        round: 2,
        teamAId: 'team_A',
        teamBId: 'team_B',
        teamAName: 'Alpha Titans',
        teamBName: 'Beta Warriors',
        scheduledAt: DateTime(2026, 11, 11, 14, 0),
        status: 'no_result',
        noResultReason: 'Rain stopped play',
      );

      final standings = TournamentStandingsEngine.computeStandings(
        teams: [teamA, teamB],
        fixtures: [nrFix],
        pointsConfig: pointsConfig,
        maxOvers: maxOvers,
      );

      final rowA = standings.firstWhere((r) => r.teamId == 'team_A');
      final rowB = standings.firstWhere((r) => r.teamId == 'team_B');

      expect(rowA.points, 1);
      expect(rowA.noResult, 1);
      expect(rowA.nrr, 0.0);
      expect(rowA.form, ['N']);

      expect(rowB.points, 1);
      expect(rowB.noResult, 1);
      expect(rowB.nrr, 0.0);
      expect(rowB.form, ['N']);
    });

    test('4. Tied match: points divided, equal run rate impact', () {
      final tieFix = TournamentFixture(
        id: 'fix_tie',
        tournamentId: 'tourn_1',
        round: 1,
        teamAId: 'team_A',
        teamBId: 'team_B',
        teamAName: 'Alpha Titans',
        teamBName: 'Beta Warriors',
        scheduledAt: DateTime(2026, 11, 12, 10, 0),
        status: 'completed',
        resultSummary: const TournamentFixtureResultSummary(
          winnerTeamId: 'tie',
          marginText: 'Match tied',
          teamARuns: 150,
          teamABalls: 120,
          teamAAllOut: false,
          teamBRuns: 150,
          teamBBalls: 120,
          teamBAllOut: false,
        ),
      );

      final standings = TournamentStandingsEngine.computeStandings(
        teams: [teamA, teamB],
        fixtures: [tieFix],
        pointsConfig: pointsConfig,
        maxOvers: maxOvers,
      );

      final rowA = standings.firstWhere((r) => r.teamId == 'team_A');
      final rowB = standings.firstWhere((r) => r.teamId == 'team_B');

      expect(rowA.tied, 1);
      expect(rowA.points, 1);
      expect(rowA.nrr, 0.0);
      expect(rowA.form, ['T']);

      expect(rowB.tied, 1);
      expect(rowB.points, 1);
      expect(rowB.nrr, 0.0);
      expect(rowB.form, ['T']);
    });

    test('5. Head-to-Head tiebreaker ranks direct match winner higher when Pts, Wins, and NRR are identical', () {
      // Team A and Team B have equal points and equal NRR
      // Team A beat Team B in head to head!
      final match = TournamentFixture(
        id: 'fix_h2h',
        tournamentId: 'tourn_1',
        round: 1,
        teamAId: 'team_A',
        teamBId: 'team_B',
        teamAName: 'Alpha Titans',
        teamBName: 'Beta Warriors',
        scheduledAt: DateTime(2026, 11, 12, 14, 0),
        status: 'walkover', // Walkover preserves 0.0 NRR
        resultSummary: const TournamentFixtureResultSummary(
          winnerTeamId: 'team_B', // Team B won head-to-head
          marginText: 'Walkover',
        ),
      );

      final standings = TournamentStandingsEngine.computeStandings(
        teams: [teamA, teamB],
        fixtures: [match],
        pointsConfig: pointsConfig,
        maxOvers: maxOvers,
      );

      // Team B won -> 2 points, Team A -> 0 points
      expect(standings[0].teamId, 'team_B');
      expect(standings[1].teamId, 'team_A');
    });
  });
}

