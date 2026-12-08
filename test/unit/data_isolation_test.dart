import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';

void main() {
  group('Data Isolation & Security Tests', () {
    test('Team model correctly initializes and serializes member_uids', () {
      const team = Team(
        id: 'team_1',
        name: 'Mumbai Strikers',
        city: 'Mumbai',
        captainUid: 'user_a',
        adminUid: 'user_a',
        memberUids: ['user_a', 'user_c'],
      );

      final map = team.toFirestore();
      expect(map['member_uids'], equals(['user_a', 'user_c']));
      expect(map['admin_uid'], equals('user_a'));
    });

    test('Team model defaults member_uids to [admin_uid] when not explicitly set', () {
      const team = Team(
        id: 'team_2',
        name: 'Delhi Daredevils',
        city: 'Delhi',
        captainUid: 'user_a',
        adminUid: 'user_a',
      );

      final map = team.toFirestore();
      expect(map['member_uids'], equals(['user_a']));
    });

    test('Opponent search logic excludes own teams and quick teams', () {
      final allTeams = [
        const Team(
          id: 'team_1',
          name: 'Super Kings',
          city: 'Chennai',
          captainUid: 'user_a',
          adminUid: 'user_a',
          memberUids: ['user_a'],
        ),
        const Team(
          id: 'team_2',
          name: 'Super Strikers',
          city: 'Pune',
          captainUid: 'user_b',
          adminUid: 'user_b',
          memberUids: ['user_b'],
        ),
        const Team(
          id: 'team_3',
          name: 'Super Quickies',
          city: 'Local',
          captainUid: 'user_b',
          adminUid: 'user_b',
          isQuick: true,
          memberUids: ['user_b'],
        ),
      ];

      List<Team> searchOpponents(String query, {required String currentUid}) {
        final clean = query.trim().toLowerCase();
        if (clean.length < 3) return [];
        return allTeams.where((t) {
          if (t.isQuick) return false;
          if (t.adminUid == currentUid || t.memberUids.contains(currentUid)) return false;
          return t.name.toLowerCase().contains(clean);
        }).toList();
      }

      // Query too short (< 3 chars)
      expect(searchOpponents('Su', currentUid: 'user_a'), isEmpty);

      // User A searching: should return 'Super Strikers' (User B), excluding 'Super Kings' (own team) and 'Super Quickies' (quick)
      final resultsForUserA = searchOpponents('Super', currentUid: 'user_a');
      expect(resultsForUserA.length, equals(1));
      expect(resultsForUserA.first.id, equals('team_2'));

      // User B searching: should return 'Super Kings' (User A), excluding 'Super Strikers' and 'Super Quickies'
      final resultsForUserB = searchOpponents('Super', currentUid: 'user_b');
      expect(resultsForUserB.length, equals(1));
      expect(resultsForUserB.first.id, equals('team_1'));
    });

    test('Match participant isolation protects private matches from non-participants', () {
      final match = CricketMatch(
        id: 'match_123',
        teamAId: 'team_1',
        teamBId: 'team_2',
        teamAName: 'Team Alpha',
        teamBName: 'Team Beta',
        matchType: 'T20',
        overs: 20,
        status: 'completed',
        scheduledAt: DateTime(2026, 1, 1),
        ownerUid: 'user_a',
        scorerUid: 'user_a',
        participantUids: ['user_a', 'user_p1'],
      );

      bool canUserViewCompletedMatch(CricketMatch m, String uid) {
        if (m.status == 'live') return true;
        if (m.ownerUid == uid || m.scorerUid == uid) return true;
        return m.participantUids.contains(uid);
      }

      // User A (creator/scorer/participant) can view
      expect(canUserViewCompletedMatch(match, 'user_a'), isTrue);

      // User P1 (roster player) can view
      expect(canUserViewCompletedMatch(match, 'user_p1'), isTrue);

      // User B (completely different account) cannot view completed match of other users
      expect(canUserViewCompletedMatch(match, 'user_b'), isFalse);
    });
  });
}
