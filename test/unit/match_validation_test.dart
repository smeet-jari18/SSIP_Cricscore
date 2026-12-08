import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/matches/domain/match_validator.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';

void main() {
  group('MatchValidator Tests', () {
    group('validateOvers', () {
      test('rejects overs <= 0', () {
        expect(MatchValidator.validateOvers(0), equals('Overs must be greater than 0'));
        expect(MatchValidator.validateOvers(-5), equals('Overs must be greater than 0'));
      });

      test('accepts overs > 0', () {
        expect(MatchValidator.validateOvers(1), isNull);
        expect(MatchValidator.validateOvers(20), isNull);
        expect(MatchValidator.validateOvers(50), isNull);
      });
    });

    group('validateTeams', () {
      test('rejects empty team IDs', () {
        expect(
          MatchValidator.validateTeams(teamAId: '', teamBId: 'team_2'),
          equals('Please select both Team A and Team B'),
        );
        expect(
          MatchValidator.validateTeams(teamAId: 'team_1', teamBId: ''),
          equals('Please select both Team A and Team B'),
        );
        expect(
          MatchValidator.validateTeams(teamAId: '', teamBId: ''),
          equals('Please select both Team A and Team B'),
        );
      });

      test('rejects same team A and team B', () {
        expect(
          MatchValidator.validateTeams(teamAId: 'team_alpha', teamBId: 'team_alpha'),
          equals('Team A and Team B cannot be the same team'),
        );
      });

      test('accepts distinct team A and team B', () {
        expect(
          MatchValidator.validateTeams(teamAId: 'team_alpha', teamBId: 'team_beta'),
          isNull,
        );
      });
    });

    group('validateSquadPlayers', () {
      test('rejects fewer than minPlayers (default 2)', () {
        expect(
          MatchValidator.validateSquadPlayers([]),
          equals('Please select at least 2 players'),
        );
        expect(
          MatchValidator.validateSquadPlayers(['player_1']),
          equals('Please select at least 2 players'),
        );
      });

      test('accepts 2 or more players within limit', () {
        expect(
          MatchValidator.validateSquadPlayers(['p1', 'p2']),
          isNull,
        );
        expect(
          MatchValidator.validateSquadPlayers(
            List.generate(11, (i) => 'player_$i'),
          ),
          isNull,
        );
      });

      test('rejects more than maxPlayers (default 11)', () {
        expect(
          MatchValidator.validateSquadPlayers(
            List.generate(12, (i) => 'player_$i'),
          ),
          equals('Squad cannot exceed 11 players'),
        );
      });
    });

    group('validateGround', () {
      test('rejects empty ground name', () {
        expect(MatchValidator.validateGround(''), equals('Please enter a ground or venue name'));
        expect(MatchValidator.validateGround('   '), equals('Please enter a ground or venue name'));
      });

      test('accepts valid ground name', () {
        expect(MatchValidator.validateGround('Wankhede Stadium'), isNull);
      });
    });

    group('validateQuickTeam', () {
      test('rejects empty team name', () {
        expect(
          MatchValidator.validateQuickTeam(name: '', playerNames: ['P1', 'P2']),
          equals('Please enter a team name'),
        );
        expect(
          MatchValidator.validateQuickTeam(name: '   ', playerNames: ['P1', 'P2']),
          equals('Please enter a team name'),
        );
      });

      test('rejects fewer than 2 players', () {
        expect(
          MatchValidator.validateQuickTeam(name: 'Strikers', playerNames: []),
          equals('Please add at least 2 players'),
        );
        expect(
          MatchValidator.validateQuickTeam(name: 'Strikers', playerNames: ['Rohit']),
          equals('Please add at least 2 players'),
        );
      });

      test('rejects blank player entries that leave fewer than 2 valid players', () {
        expect(
          MatchValidator.validateQuickTeam(name: 'Strikers', playerNames: ['Rohit', '   ']),
          equals('Please add at least 2 players'),
        );
      });

      test('accepts valid team name and between 2 and 15 players', () {
        expect(
          MatchValidator.validateQuickTeam(name: 'Strikers', playerNames: ['Rohit', 'Virat']),
          isNull,
        );
        expect(
          MatchValidator.validateQuickTeam(
            name: 'Strikers',
            playerNames: List.generate(15, (i) => 'Player ${i + 1}'),
          ),
          isNull,
        );
      });

      test('rejects more than 15 players', () {
        expect(
          MatchValidator.validateQuickTeam(
            name: 'Strikers',
            playerNames: List.generate(16, (i) => 'Player ${i + 1}'),
          ),
          equals('Squad cannot exceed 15 players'),
        );
      });
    });
  });

  group('MatchSetupState Toss Logic', () {
    test('computes batting and bowling teams correctly when winner bats', () {
      final state = MatchSetupState(
        scheduledAt: DateTime.now(),
        teamAId: 'team_a',
        teamBId: 'team_b',
        tossWinnerTeamId: 'team_a',
        tossChoice: 'bat',
      );

      expect(state.battingFirstTeamId, equals('team_a'));
      expect(state.bowlingFirstTeamId, equals('team_b'));
    });

    test('computes batting and bowling teams correctly when winner bowls', () {
      final state = MatchSetupState(
        scheduledAt: DateTime.now(),
        teamAId: 'team_a',
        teamBId: 'team_b',
        tossWinnerTeamId: 'team_a',
        tossChoice: 'bowl',
      );

      expect(state.battingFirstTeamId, equals('team_b'));
      expect(state.bowlingFirstTeamId, equals('team_a'));
    });
  });
}
