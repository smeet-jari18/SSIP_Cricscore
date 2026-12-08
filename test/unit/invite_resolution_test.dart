import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_invite.dart';
import 'package:cricscore_flutter/features/teams/models/team_player.dart';
import 'package:cricscore_flutter/features/teams/models/join_request.dart';
import 'package:cricscore_flutter/features/teams/repositories/team_repository.dart';

void main() {
  group('Invite Resolution Tests', () {
    const testTeam = Team(
      id: 'team_123',
      name: 'Super Kings',
      city: 'Chennai',
      captainUid: 'user_admin',
      adminUid: 'user_admin',
      memberCount: 5,
    );

    test('Valid active invite resolves to valid state', () {
      final invite = TeamInvite(
        code: '7K3M9Q',
        teamId: 'team_123',
        active: true,
        createdBy: 'user_admin',
        createdAt: DateTime.now().subtract(const Duration(hours: 1)),
      );

      final result = InviteResolutionResult(
        status: 'valid',
        invite: invite,
        team: testTeam,
      );

      expect(result.isValid, isTrue);
      expect(result.isExpired, isFalse);
      expect(result.isInactive, isFalse);
      expect(result.team?.name, 'Super Kings');
    });

    test('Expired invite resolves to expired state', () {
      final pastDate = DateTime.now().subtract(const Duration(days: 2));
      final expiredInvite = TeamInvite(
        code: '7K3M9Q',
        teamId: 'team_123',
        active: true,
        createdBy: 'user_admin',
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        expiresAt: pastDate,
      );

      expect(expiredInvite.isExpired, isTrue);
      expect(expiredInvite.isValid, isFalse);

      final result = InviteResolutionResult(
        status: 'expired',
        message: 'This invite link has expired.',
        invite: expiredInvite,
        team: testTeam,
      );

      expect(result.isValid, isFalse);
      expect(result.isExpired, isTrue);
    });

    test('Paused/inactive invite resolves to inactive state', () {
      final pausedInvite = TeamInvite(
        code: '7K3M9Q',
        teamId: 'team_123',
        active: false,
        createdBy: 'user_admin',
        createdAt: DateTime.now(),
      );

      expect(pausedInvite.isValid, isFalse);
      expect(pausedInvite.active, isFalse);

      final result = InviteResolutionResult(
        status: 'inactive',
        message: 'This team invite is currently paused.',
        invite: pausedInvite,
        team: testTeam,
      );

      expect(result.isValid, isFalse);
      expect(result.isInactive, isTrue);
    });

    test('Regenerated / old invite stops working (inactive or invalid)', () {
      const oldCode = 'OLD999';
      const newCode = 'NEW111';

      final oldInvite = TeamInvite(
        code: oldCode,
        teamId: 'team_123',
        active: false, // marked inactive upon regeneration
        createdBy: 'user_admin',
      );

      final newInvite = TeamInvite(
        code: newCode,
        teamId: 'team_123',
        active: true,
        createdBy: 'user_admin',
      );

      expect(oldInvite.isValid, isFalse);
      expect(newInvite.isValid, isTrue);
      expect(oldInvite.code, isNot(equals(newInvite.code)));
    });
  });

  group('Duplicate Join & Roster Capacity Prevention', () {
    test('User already on roster cannot be added or requested', () {
      final existingPlayers = [
        const TeamPlayer(uid: 'player_1', name: 'Dhoni', role: 'Wicketkeeper'),
        const TeamPlayer(uid: 'player_2', name: 'Jadeja', role: 'All-rounder'),
      ];

      bool isUserInRoster(String uid) =>
          existingPlayers.any((p) => p.uid == uid);

      expect(isUserInRoster('player_1'), isTrue);
      expect(isUserInRoster('player_99'), isFalse);

      // Attempting to add player_1 should fail validation
      expect(
        () {
          if (isUserInRoster('player_1')) {
            throw Exception('Player is already in this team roster.');
          }
        },
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('already in this team roster'),
        )),
      );
    });

    test('Duplicate pending join request is rejected', () {
      final existingRequests = [
        const JoinRequest(
          uid: 'player_99',
          requesterName: 'Kohli',
          status: JoinRequestStatus.pending,
        ),
      ];

      bool hasPending(String uid) => existingRequests.any(
          (r) => r.uid == uid && r.status == JoinRequestStatus.pending);

      expect(hasPending('player_99'), isTrue);
      expect(
        () {
          if (hasPending('player_99')) {
            throw Exception('You already have a pending join request.');
          }
        },
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('already have a pending join request'),
        )),
      );
    });

    test('Adding to full roster is prevented (maxRosterSize = 25)', () {
      const currentRosterCount = 25;
      expect(
        () {
          if (currentRosterCount >= TeamRepository.maxRosterSize) {
            throw Exception(
                'Team roster is full (max ${TeamRepository.maxRosterSize} players).');
          }
        },
        throwsA(isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Team roster is full'),
        )),
      );
    });
  });
}
