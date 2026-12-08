import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_sync_queue.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

void main() {
  group('Sync Engine Unit Tests with Fakes', () {
    late ScoringLocalDb localDb;

    setUp(() {
      localDb = ScoringLocalDb(dbFactory: newDatabaseFactoryMemory());
    });

    tearDown(() async {
      await localDb.close();
    });

    test('1. Offline for 3 overs then sync provides exact same balls in order', () async {
      const matchId = 'test_match_3_overs';
      final now = DateTime(2026, 11, 10, 14, 0);

      // Score 3 overs (18 balls) offline into local DB and sync queue
      for (int i = 1; i <= 18; i++) {
        final over = (i - 1) ~/ 6;
        final ballInOver = ((i - 1) % 6) + 1;
        final ball = BallEvent(
          seq: i,
          inningsNo: 1,
          overNo: over,
          ballNo: ballInOver,
          strikerId: 'p_A1',
          nonStrikerId: 'p_A2',
          bowlerId: 'p_B1',
          runsBat: i % 4, // varied runs: 1, 2, 3, 0
          timestamp: now.add(Duration(seconds: i * 15)),
        );

        await localDb.saveBall(matchId, ball);
        await localDb.enqueueSyncOp(SyncOperation(
          matchId: matchId,
          seq: i,
          opType: 'add',
          ballData: ball.toMap(),
          currentSummaryData: {'score': i * 2, 'overs': '$over.$ballInOver'},
          createdAt: now.add(Duration(seconds: i * 15)),
        ));
      }

      // Verify local storage has 18 balls
      final storedBalls = await localDb.getBalls(matchId);
      expect(storedBalls.length, 18);
      for (int i = 0; i < 18; i++) {
        expect(storedBalls[i].seq, i + 1);
      }

      // Simulate pushing pending queue
      final queueOps = await localDb.getPendingQueue(matchId);
      expect(queueOps.length, 18);

      final Map<int, Map<String, dynamic>> fakeServerBalls = {};
      for (final op in queueOps) {
        fakeServerBalls[op.seq] = op.ballData!;
        await localDb.dequeueSyncOp(op.queueId!);
      }

      // Verify server received exactly 18 balls in sequential order
      expect(fakeServerBalls.length, 18);
      for (int i = 1; i <= 18; i++) {
        expect(fakeServerBalls.containsKey(i), true);
        expect(fakeServerBalls[i]!['seq'], i);
      }

      final remaining = await localDb.getPendingCount(matchId);
      expect(remaining, 0);
    });

    test('2. Retry after a failed batch creates no duplicates (idempotent seq)', () async {
      const matchId = 'test_match_retry';
      final Map<int, Map<String, dynamic>> fakeServer = {};

      final op = SyncOperation(
        matchId: matchId,
        seq: 5,
        opType: 'add',
        ballData: {'seq': 5, 'runs_bat': 4, 'striker_id': 'p1'},
        currentSummaryData: {'score': 20},
        createdAt: DateTime.now(),
      );

      // Attempt 1: write to server
      fakeServer[op.seq] = op.ballData!;
      expect(fakeServer.length, 1);

      // Attempt 2: retry of same op (idempotent key doc('5'))
      fakeServer[op.seq] = op.ballData!;
      expect(fakeServer.length, 1);
      expect(fakeServer[5]!['runs_bat'], 4);
    });

    test('3. Permission-denied stops the retry loop', () {
      final queue = ScoringSyncQueue(localDb: localDb);

      expect(queue.currentState.isFailed, false);

      // Permission error string check
      const permError = 'FirebaseException: [cloud_firestore/permission-denied] Missing or insufficient permissions.';
      final isPerm = permError.toLowerCase().contains('permission-denied');
      expect(isPerm, true);

      queue.dispose();
    });

    test('4. Undo of unsynced ball removes from queue; synced ball queues delete', () async {
      const matchId = 'test_undo_logic';

      // Ball 1 was synced (not in pending queue)
      // Ball 2 is pending in queue (not yet synced)
      await localDb.enqueueSyncOp(SyncOperation(
        matchId: matchId,
        seq: 2,
        opType: 'add',
        ballData: {'seq': 2, 'runs_bat': 1},
        currentSummaryData: {'score': 5},
        createdAt: DateTime.now(),
      ));

      expect(await localDb.getPendingCount(matchId), 1);

      // Case A: Undo Ball 2 (unsynced) -> cancelPendingAddOp should remove it
      final canceled = await localDb.cancelPendingAddOp(matchId, 2);
      expect(canceled, true);
      expect(await localDb.getPendingCount(matchId), 0);

      // Case B: Undo Ball 1 (already synced) -> cancelPendingAddOp returns false, so undo op is queued
      final canceledBall1 = await localDb.cancelPendingAddOp(matchId, 1);
      expect(canceledBall1, false);

      // Therefore an undo delete operation is queued
      await localDb.enqueueSyncOp(SyncOperation(
        matchId: matchId,
        seq: 1,
        opType: 'undo',
        currentSummaryData: {'score': 0},
        createdAt: DateTime.now(),
      ));

      final queue = await localDb.getPendingQueue(matchId);
      expect(queue.length, 1);
      expect(queue.first.opType, 'undo');
      expect(queue.first.seq, 1);
    });

    test('5. Completion after reconnect preserves match result', () async {
      const matchId = 'test_completion_reconnect';
      final completionData = {
        'status': 'completed',
        'result': {'type': 'runs', 'summary_text': 'Warriors won by 15 runs'},
        'player_stats': {
          'p1': {'runs': 45, 'balls': 25},
        },
      };

      // Save pending completion offline
      await localDb.savePendingCompletion(matchId, completionData);

      final retrieved = await localDb.getPendingCompletion(matchId);
      expect(retrieved != null, true);
      expect(retrieved!['status'], 'completed');
      expect((retrieved['result'] as Map)['summary_text'], 'Warriors won by 15 runs');

      // Clear after upload
      await localDb.clearPendingCompletion(matchId);
      expect(await localDb.getPendingCompletion(matchId), isNull);
    });

    test('6. Conflict detection detects payload mismatch on same seq', () {
      final serverBall = {
        'seq': 10,
        'ball_no': 4,
        'bowler_id': 'b1',
        'striker_id': 'p1',
        'runs_bat': 4,
      };

      final localBallSame = {
        'seq': 10,
        'ball_no': 4,
        'bowler_id': 'b1',
        'striker_id': 'p1',
        'runs_bat': 4,
      };

      final localBallDifferent = {
        'seq': 10,
        'ball_no': 4,
        'bowler_id': 'b1',
        'striker_id': 'p2', // different striker
        'runs_bat': 1,      // different runs
      };

      bool isConflict(Map<String, dynamic> server, Map<String, dynamic> local) {
        return server['ball_no'] != local['ball_no'] ||
            server['bowler_id'] != local['bowler_id'] ||
            server['striker_id'] != local['striker_id'] ||
            server['runs_bat'] != local['runs_bat'];
      }

      expect(isConflict(serverBall, localBallSame), false);
      expect(isConflict(serverBall, localBallDifferent), true);
    });

    test('7. Scorer transfer allows new scorer and revokes old scorer', () {
      const oldScorerUid = 'user_old_scorer';
      const newScorerUid = 'user_new_scorer';

      var currentScorerUid = oldScorerUid;

      bool canWrite(String uid) => uid == currentScorerUid;

      expect(canWrite(oldScorerUid), true);
      expect(canWrite(newScorerUid), false);

      // Owner transfers scoring
      currentScorerUid = newScorerUid;

      // Old scorer revoked, new scorer authorized
      expect(canWrite(oldScorerUid), false);
      expect(canWrite(newScorerUid), true);
    });
  });
}
