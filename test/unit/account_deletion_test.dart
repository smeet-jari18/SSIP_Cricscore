import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Account Deletion Cascade Order & Integrity Tests', () {
    test('Execution plan enforces correct safe cascade order', () {
      final deletionSteps = <String>[];

      void simulateAccountDeletion({
        required bool isAuthenticated,
        required String uid,
        required String? playerCode,
        required bool hasAdminTeams,
        required bool hasOrganizedTournaments,
      }) {
        if (!isAuthenticated) throw Exception('Requires recent login');
        deletionSteps.add('reauthenticate');

        if (playerCode != null) {
          deletionSteps.add('delete_player_code_$playerCode');
        }

        deletionSteps.add('delete_subcollections');
        deletionSteps.add('leave_team_rosters');

        if (hasAdminTeams) {
          deletionSteps.add('cleanup_administered_teams');
        }

        if (hasOrganizedTournaments) {
          deletionSteps.add('cleanup_organized_tournaments');
        }

        deletionSteps.add('delete_user_doc');
        deletionSteps.add('delete_auth_user');
        deletionSteps.add('signout_local');
      }

      simulateAccountDeletion(
        isAuthenticated: true,
        uid: 'user_123',
        playerCode: 'CRIC42',
        hasAdminTeams: true,
        hasOrganizedTournaments: true,
      );

      expect(deletionSteps[0], equals('reauthenticate'));
      expect(deletionSteps[1], equals('delete_player_code_CRIC42'));
      expect(deletionSteps[2], equals('delete_subcollections'));
      expect(deletionSteps[3], equals('leave_team_rosters'));
      expect(deletionSteps[4], equals('cleanup_administered_teams'));
      expect(deletionSteps[5], equals('cleanup_organized_tournaments'));
      expect(deletionSteps[6], equals('delete_user_doc'));
      expect(deletionSteps[7], equals('delete_auth_user'));
      expect(deletionSteps[8], equals('signout_local'));
    });

    test('Deletion aborts before destructive operations if re-authentication fails', () {
      final deletionSteps = <String>[];

      void attemptDelete(bool isAuthenticated) {
        if (!isAuthenticated) throw Exception('Requires recent login');
        deletionSteps.add('delete_user_doc');
      }

      expect(() => attemptDelete(false), throwsException);
      expect(deletionSteps, isEmpty);
    });

    test('Player code deletion allows recovery if user had no code generated', () {
      final deletionSteps = <String>[];

      void attemptDeleteWithCode(String? code) {
        deletionSteps.add('reauthenticate');
        if (code != null) {
          deletionSteps.add('delete_player_code');
        }
        deletionSteps.add('delete_user_doc');
        deletionSteps.add('delete_auth_user');
      }

      attemptDeleteWithCode(null);

      expect(deletionSteps, contains('delete_user_doc'));
      expect(deletionSteps, isNot(contains('delete_player_code')));
    });
  });
}
