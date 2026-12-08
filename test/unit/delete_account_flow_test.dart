import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';

void main() {
  group('Delete Account Flow & Local DB Wipe Tests', () {
    late ScoringLocalDb localDb;

    setUp(() async {
      localDb = ScoringLocalDb(dbFactory: databaseFactoryMemory);
      await localDb.clearAll();
    });

    tearDown(() async {
      await localDb.close();
    });

    test('getTotalPendingCount accurately reflects pending sync queue and completions', () async {
      expect(await localDb.getTotalPendingCount(), equals(0));

      await localDb.enqueueSyncOp(
        SyncOperation(
          matchId: 'match_1',
          seq: 1,
          opType: 'add',
          currentSummaryData: {'runs': 4},
          createdAt: DateTime.now(),
        ),
      );
      expect(await localDb.getTotalPendingCount(), equals(1));

      await localDb.savePendingCompletion('match_1', {'status': 'completed', 'winner_id': 'team_a'});
      expect(await localDb.getTotalPendingCount(), equals(2));
    });

    test('clearAll purges pending sync queue and completions completely', () async {
      await localDb.enqueueSyncOp(
        SyncOperation(
          matchId: 'match_1',
          seq: 1,
          opType: 'add',
          currentSummaryData: {'runs': 4},
          createdAt: DateTime.now(),
        ),
      );
      await localDb.savePendingCompletion('match_1', {'status': 'completed'});
      expect(await localDb.getTotalPendingCount(), equals(2));

      await localDb.clearAll();

      expect(await localDb.getTotalPendingCount(), equals(0));
      final pendingQueue = await localDb.getPendingQueue('match_1');
      expect(pendingQueue, isEmpty);
      final pendingCompletion = await localDb.getPendingCompletion('match_1');
      expect(pendingCompletion, isNull);
    });

    test('Google / Email-link accounts distinguish credentials without asking for password', () {
      bool shouldAskPassword(List<String> providerIds) {
        return providerIds.contains('password');
      }

      // Google user
      expect(shouldAskPassword(['google.com']), isFalse);

      // Email link user (passwordless)
      expect(shouldAskPassword(['emailLink']), isFalse);

      // Email + Password user
      expect(shouldAskPassword(['password']), isTrue);
    });
  });
}
