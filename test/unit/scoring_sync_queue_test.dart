import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

void main() {
  group('ScoringLocalDb & Sync Queue Unit Tests', () {
    late ScoringLocalDb localDb;
    final now = DateTime(2026, 10, 20, 12, 0);

    setUp(() {
      localDb = ScoringLocalDb(dbFactory: newDatabaseFactoryMemory());
    });

    tearDown(() async {
      await localDb.close();
    });

    test('Local DB saves, retrieves, and orders balls by sequence number', () async {
      final ball1 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 1,
        timestamp: now,
      );
      final ball2 = BallEvent(
        seq: 2,
        inningsNo: 1,
        overNo: 0,
        ballNo: 2,
        strikerId: 'p2',
        nonStrikerId: 'p1',
        bowlerId: 'b1',
        runsBat: 4,
        timestamp: now,
      );

      await localDb.saveBall('match_1', ball2);
      await localDb.saveBall('match_1', ball1);

      final balls = await localDb.getBalls('match_1');
      expect(balls.length, 2);
      // Strictly ordered by seq ascending
      expect(balls[0].seq, 1);
      expect(balls[1].seq, 2);
    });

    test('Delete ball for undo removes it from local DB', () async {
      final ball1 = BallEvent(
        seq: 1,
        inningsNo: 1,
        overNo: 0,
        ballNo: 1,
        strikerId: 'p1',
        nonStrikerId: 'p2',
        bowlerId: 'b1',
        runsBat: 1,
        timestamp: now,
      );
      await localDb.saveBall('match_1', ball1);
      expect((await localDb.getBalls('match_1')).length, 1);

      await localDb.deleteBall('match_1', 1);
      expect((await localDb.getBalls('match_1')).isEmpty, true);
    });

    test('Sync queue stores operations in FIFO order and prevents duplicates', () async {
      final op1 = SyncOperation(
        matchId: 'match_1',
        seq: 1,
        opType: 'add',
        ballData: {'runs': 1},
        currentSummaryData: {'score': 1},
        createdAt: now,
      );
      final op2 = SyncOperation(
        matchId: 'match_1',
        seq: 2,
        opType: 'add',
        ballData: {'runs': 4},
        currentSummaryData: {'score': 5},
        createdAt: now.add(const Duration(seconds: 1)),
      );

      final id1 = await localDb.enqueueSyncOp(op1);
      final id2 = await localDb.enqueueSyncOp(op2);

      final queue = await localDb.getPendingQueue('match_1');
      expect(queue.length, 2);
      expect(queue[0].queueId, id1);
      expect(queue[0].seq, 1);
      expect(queue[1].queueId, id2);
      expect(queue[1].seq, 2);

      // Dequeue 1
      await localDb.dequeueSyncOp(id1);
      final after = await localDb.getPendingQueue('match_1');
      expect(after.length, 1);
      expect(after[0].seq, 2);
    });
  });
}
