import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/core/utils/firestore_debug_wrapper.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';

enum SyncStatusType {
  synced,
  pending,
  syncing,
  offline,
  failed,
  conflict,
}

class SyncStateInfo {
  final SyncStatusType status;
  final int pendingCount;
  final DateTime? lastSyncTime;
  final String? lastError;
  final bool isPermissionDenied;
  final int? conflictSeq;

  const SyncStateInfo({
    required this.status,
    this.pendingCount = 0,
    this.lastSyncTime,
    this.lastError,
    this.isPermissionDenied = false,
    this.conflictSeq,
  });

  bool get isSynced => status == SyncStatusType.synced;
  bool get isPending => status == SyncStatusType.pending;
  bool get isSyncing => status == SyncStatusType.syncing;
  bool get isOffline => status == SyncStatusType.offline;
  bool get isFailed => status == SyncStatusType.failed;
  bool get hasConflict => status == SyncStatusType.conflict;
}

/// Hardened sync queue ensuring atomic 400-op batching, summary ordering,
/// conflict detection, exponential backoff, and idempotent sequence keys.
class ScoringSyncQueue {
  final FirebaseFirestore? _firestore;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  final ScoringLocalDb _localDb;
  bool _isProcessing = false;
  int _retryCount = 0;
  Timer? _retryTimer;
  final _random = Random();

  final _stateController = StreamController<SyncStateInfo>.broadcast();
  SyncStateInfo _currentState = const SyncStateInfo(status: SyncStatusType.synced);

  ScoringSyncQueue({
    FirebaseFirestore? firestore,
    required ScoringLocalDb localDb,
  })  : _firestore = firestore,
        _localDb = localDb;

  Stream<SyncStateInfo> get stateStream => _stateController.stream;
  SyncStateInfo get currentState => _currentState;

  void _updateState(SyncStateInfo newState) {
    _currentState = newState;
    _stateController.add(newState);
  }

  /// Triggers immediate sync attempt (e.g. manual tap or reconnect)
  Future<void> syncNow(String matchId) async {
    _retryTimer?.cancel();
    _retryCount = 0;
    await processQueue(matchId);
  }

  /// Process any pending operations for the given match.
  Future<void> processQueue(String matchId) async {
    if (_isProcessing) return;
    _isProcessing = true;

    try {
      final pendingOps = await _localDb.getPendingQueue(matchId);
      final pendingCompletion = await _localDb.getPendingCompletion(matchId);

      if (pendingOps.isEmpty && pendingCompletion == null) {
        _updateState(SyncStateInfo(
          status: SyncStatusType.synced,
          pendingCount: 0,
          lastSyncTime: DateTime.now(),
        ));
        _retryCount = 0;
        _isProcessing = false;
        return;
      }

      final totalPending = pendingOps.length + (pendingCompletion != null ? 1 : 0);
      _updateState(SyncStateInfo(
        status: SyncStatusType.syncing,
        pendingCount: totalPending,
        lastSyncTime: _currentState.lastSyncTime,
      ));

      // 1. Conflict detection on the first pending op before bulk batching
      if (pendingOps.isNotEmpty && pendingOps.first.opType == 'add') {
        final firstOp = pendingOps.first;
        try {
          final serverDoc = await firestore
              .collection('matches')
              .doc(matchId)
              .collection('balls')
              .doc('${firstOp.seq}')
              .get();

          if (serverDoc.exists) {
            final serverData = serverDoc.data() ?? {};
            final localData = firstOp.ballData ?? {};
            // If server ball seq matches but payload differs (two devices scoring)
            final bool isDifferent = serverData['ball_no'] != localData['ball_no'] ||
                serverData['bowler_id'] != localData['bowler_id'] ||
                serverData['striker_id'] != localData['striker_id'] ||
                serverData['runs_bat'] != localData['runs_bat'];

            if (isDifferent) {
              _updateState(SyncStateInfo(
                status: SyncStatusType.conflict,
                pendingCount: totalPending,
                lastError: 'Conflict: Another device wrote to this match (seq ${firstOp.seq}).',
                conflictSeq: firstOp.seq,
              ));
              _isProcessing = false;
              return;
            }
          }
        } catch (e) {
          if (_isPermissionDeniedError(e)) {
            _updateState(SyncStateInfo(
              status: SyncStatusType.failed,
              pendingCount: totalPending,
              lastError: 'Permission denied: scoring restricted to official scorer.',
              isPermissionDenied: true,
            ));
            _isProcessing = false;
            return;
          }
          // Offline reading check -> proceed to write batch which queues locally via SDK
        }
      }

      // 2. Batch operations in chunks of at most 400 (Firestore limit is 500)
      const int maxBatchSize = 400;
      final int totalChunks = (pendingOps.length / maxBatchSize).ceil();

      for (int chunkIndex = 0; chunkIndex < totalChunks; chunkIndex++) {
        final start = chunkIndex * maxBatchSize;
        final end = (start + maxBatchSize < pendingOps.length)
            ? start + maxBatchSize
            : pendingOps.length;
        final chunk = pendingOps.sublist(start, end);
        final bool isLastChunk = chunkIndex == totalChunks - 1;

        final batch = firestore.batch();
        final matchDocRef = firestore.collection('matches').doc(matchId);

        for (final op in chunk) {
          final ballDocRef = matchDocRef.collection('balls').doc('${op.seq}');

          if (op.opType == 'add' && op.ballData != null) {
            batch.set(ballDocRef, op.ballData!);
          } else if (op.opType == 'undo') {
            batch.delete(ballDocRef);
          }
        }

        // Rule: update current_summary in the LAST batch of each push so viewers
        // never see a summary ahead of the balls.
        if (isLastChunk && chunk.isNotEmpty) {
          final lastOp = chunk.last;
          final Map<String, dynamic> updateData = {
            'current_summary': lastOp.currentSummaryData,
          };
          if (lastOp.currentSummaryData.containsKey('status')) {
            updateData['status'] = lastOp.currentSummaryData['status'];
          }
          if (lastOp.currentSummaryData.containsKey('result')) {
            updateData['result'] = lastOp.currentSummaryData['result'];
          }
          if (lastOp.currentSummaryData['clear_result'] == true) {
            updateData['result'] = FieldValue.delete();
          }
          if (lastOp.currentSummaryData.containsKey('current_innings')) {
            updateData['current_innings'] = lastOp.currentSummaryData['current_innings'];
          }
          batch.update(matchDocRef, updateData);
        }

        // Commit batch using debug wrapper
        await guardFirestore(
          operation: 'sync_queue_chunk_$chunkIndex',
          path: 'matches/$matchId/balls',
          payload: {'chunk_size': chunk.length},
          call: () => batch.commit(),
        );

        // Dequeue from local store upon success
        for (final op in chunk) {
          if (op.queueId != null) {
            await _localDb.dequeueSyncOp(op.queueId!);
          }
        }
      }

      // 3. Process pending completion if all balls are acknowledged
      final remainingBalls = await _localDb.getPendingCount(matchId);
      if (remainingBalls == 0 && pendingCompletion != null) {
        final compBatch = firestore.batch();
        final matchDocRef = firestore.collection('matches').doc(matchId);

        compBatch.update(matchDocRef, {
          'status': 'completed',
          'result': pendingCompletion['result'],
          'completed_at': FieldValue.serverTimestamp(),
        });

        // Write player stats
        final playerStatsMap = pendingCompletion['player_stats'] as Map<String, dynamic>? ?? {};
        for (final entry in playerStatsMap.entries) {
          final pDoc = matchDocRef.collection('player_stats').doc(entry.key);
          compBatch.set(pDoc, Map<String, dynamic>.from(entry.value as Map));
        }

        // Update tournament fixture if linked
        if (pendingCompletion['tournament_id'] != null &&
            pendingCompletion['fixture_id'] != null &&
            pendingCompletion['fixture_result_summary'] != null) {
          final fixDoc = firestore
              .collection('tournaments')
              .doc(pendingCompletion['tournament_id'].toString())
              .collection('fixtures')
              .doc(pendingCompletion['fixture_id'].toString());
          compBatch.update(fixDoc, {
            'status': 'completed',
            'result_summary': pendingCompletion['fixture_result_summary'],
          });
        }

        await compBatch.commit();
        await _localDb.clearPendingCompletion(matchId);
      }

      // Success!
      final remainingTotal = await _localDb.getPendingCount(matchId);
      _updateState(SyncStateInfo(
        status: remainingTotal == 0 ? SyncStatusType.synced : SyncStatusType.pending,
        pendingCount: remainingTotal,
        lastSyncTime: DateTime.now(),
      ));
      _retryCount = 0;
    } catch (e) {
      if (_isPermissionDeniedError(e)) {
        // Stop retrying on permission-denied; show clear error with Retry button
        _updateState(SyncStateInfo(
          status: SyncStatusType.failed,
          pendingCount: await _localDb.getPendingCount(matchId),
          lastError: 'Permission denied: scorer credentials invalid or scorer changed.',
          isPermissionDenied: true,
        ));
      } else {
        // Network or server failure: schedule exponential backoff retry (2s, 4s, 8s ... max 60s) with jitter
        _retryCount++;
        final backoffBase = min(60, pow(2, min(_retryCount, 6)).toInt());
        final jitter = _random.nextInt(3);
        final delaySeconds = min(60, backoffBase + jitter);

        _updateState(SyncStateInfo(
          status: SyncStatusType.pending,
          pendingCount: await _localDb.getPendingCount(matchId),
          lastError: 'Offline or network error ($e). Retrying in ${delaySeconds}s.',
        ));

        _retryTimer?.cancel();
        _retryTimer = Timer(Duration(seconds: delaySeconds), () {
          processQueue(matchId);
        });
      }
    } finally {
      _isProcessing = false;
    }
  }

  bool _isPermissionDeniedError(dynamic e) {
    final str = e.toString().toLowerCase();
    return str.contains('permission-denied') ||
        str.contains('permission_denied') ||
        str.contains('missing or insufficient permissions');
  }

  void dispose() {
    _retryTimer?.cancel();
    _stateController.close();
  }
}
