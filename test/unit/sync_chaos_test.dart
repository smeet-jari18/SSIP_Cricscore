import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

void main() {
  group('Sync Chaos Tests — 30% Random Failure Simulation', () {
    late ScoringLocalDb localDb;

    setUp(() {
      localDb = ScoringLocalDb(dbFactory: newDatabaseFactoryMemory());
    });

    tearDown(() async {
      await localDb.close();
    });

    test('Scripted chaos test: 30% random write failures while scoring 5 overs produces exact final server state', () async {
      const matchId = 'chaos_match_001';
      final now = DateTime(2026, 11, 10, 15, 0);
      final random = Random(42); // fixed seed for determinism

      final Map<int, Map<String, dynamic>> serverBalls = {};
      final List<int> failedBatches = [];
      final List<int> successfulBatches = [];

      // 1. Generate 5 overs (30 balls)
      for (int i = 1; i <= 30; i++) {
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
          runsBat: (i * 2) % 6,
          timestamp: now.add(Duration(seconds: i * 20)),
        );

        await localDb.saveBall(matchId, ball);
        await localDb.enqueueSyncOp(SyncOperation(
          matchId: matchId,
          seq: i,
          opType: 'add',
          ballData: ball.toMap(),
          currentSummaryData: {'score': i * 3, 'overs': '$over.$ballInOver'},
          createdAt: now.add(Duration(seconds: i * 20)),
        ));
      }

      expect(await localDb.getPendingCount(matchId), 30);

      // 2. Process queue with 30% simulated write failure rate
      int attempts = 0;
      while (await localDb.getPendingCount(matchId) > 0 && attempts < 100) {
        attempts++;
        final pending = await localDb.getPendingQueue(matchId);
        if (pending.isEmpty) break;

        // Take chunk of up to 10
        final chunk = pending.take(10).toList();

        // 30% chance of failure (random < 0.3)
        final bool shouldFail = random.nextDouble() < 0.30;

        if (shouldFail) {
          failedBatches.add(attempts);
          // In failure, operations are NOT dequeued; queue persists untouched
          continue;
        }

        // Success: write idempotent docs to server
        for (final op in chunk) {
          serverBalls[op.seq] = op.ballData!;
          await localDb.dequeueSyncOp(op.queueId!);
        }
        successfulBatches.add(attempts);
      }

      // Assertions
      expect(failedBatches.isNotEmpty, true, reason: 'Chaos must experience simulated network failures');
      expect(successfulBatches.isNotEmpty, true, reason: 'Sync must eventually succeed');
      expect(await localDb.getPendingCount(matchId), 0, reason: 'All balls must eventually be acknowledged');

      // 3. Final server state must equal local state
      final localBalls = await localDb.getBalls(matchId);
      expect(localBalls.length, 30);
      expect(serverBalls.length, 30);

      for (int seq = 1; seq <= 30; seq++) {
        expect(serverBalls.containsKey(seq), true);
        final localB = localBalls.firstWhere((b) => b.seq == seq);
        final serverB = serverBalls[seq]!;
        expect(serverB['seq'], localB.seq);
        expect(serverB['runs_bat'], localB.runsBat);
        expect(serverB['striker_id'], localB.strikerId);
        expect(serverB['bowler_id'], localB.bowlerId);
      }
    });
  });
}

