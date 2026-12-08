import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_player.dart';
import 'package:cricscore_flutter/features/teams/models/join_request.dart';

void main() {
  group('Team model', () {
    test('toFirestore produces correct map', () {
      final team = Team(
        id: 'team1',
        name: 'Royal Strikers',
        city: 'Mumbai',
        captainUid: 'user1',
        adminUid: 'user1',
        memberCount: 3,
        createdAt: DateTime(2026, 1, 1),
      );

      final map = team.toFirestore();
      expect(map['name'], 'Royal Strikers');
      expect(map['city'], 'Mumbai');
      expect(map['captain_uid'], 'user1');
      expect(map['admin_uid'], 'user1');
      expect(map['member_count'], 3);
    });

    test('isAdmin returns true for admin_uid', () {
      final team = Team(
        id: 'team1',
        name: 'Test',
        city: 'Test',
        captainUid: 'captain1',
        adminUid: 'admin1',
        memberCount: 1,
      );

      expect(team.isAdmin('admin1'), isTrue);
      expect(team.isAdmin('captain1'), isTrue);
      expect(team.isAdmin('random_user'), isFalse);
    });

    test('copyWith preserves unchanged fields', () {
      final team = Team(
        id: 'team1',
        name: 'Original',
        city: 'Delhi',
        captainUid: 'c1',
        adminUid: 'a1',
        memberCount: 5,
      );

      final updated = team.copyWith(name: 'Updated');
      expect(updated.name, 'Updated');
      expect(updated.city, 'Delhi');
      expect(updated.id, 'team1');
      expect(updated.memberCount, 5);
    });
  });

  group('TeamPlayer model', () {
    test('toFirestore produces correct map', () {
      final player = TeamPlayer(
        uid: 'player1',
        name: 'Virat',
        role: 'Batter',
        joinedAt: DateTime(2026, 6, 15),
      );

      final map = player.toFirestore();
      expect(map['name'], 'Virat');
      expect(map['role'], 'Batter');
    });
  });

  group('JoinRequest model', () {
    test('toFirestore produces correct map', () {
      final request = JoinRequest(
        uid: 'user2',
        requesterName: 'Rohit',
        message: 'I want to join',
        status: JoinRequestStatus.pending,
      );

      final map = request.toFirestore();
      expect(map['requester_name'], 'Rohit');
      expect(map['message'], 'I want to join');
      expect(map['status'], 'pending');
      expect(map['user_id'], 'user2');
    });

    test('parseStatus handles all values', () {
      expect(
        JoinRequest(
          uid: 'u1',
          requesterName: 'Test',
          status: JoinRequestStatus.accepted,
        ).status,
        JoinRequestStatus.accepted,
      );

      expect(
        JoinRequest(
          uid: 'u1',
          requesterName: 'Test',
          status: JoinRequestStatus.rejected,
        ).status,
        JoinRequestStatus.rejected,
      );

      expect(
        JoinRequest(
          uid: 'u1',
          requesterName: 'Test',
        ).status,
        JoinRequestStatus.pending,
      );
    });
  });
}
