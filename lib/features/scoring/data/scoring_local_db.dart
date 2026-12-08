import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

/// Representation of an operation queued for remote Firestore synchronization.
class SyncOperation {
  final int? queueId;
  final String matchId;
  final int seq;
  final String opType; // 'add' | 'undo'
  final Map<String, dynamic>? ballData;
  final Map<String, dynamic> currentSummaryData;
  final DateTime createdAt;

  const SyncOperation({
    this.queueId,
    required this.matchId,
    required this.seq,
    required this.opType,
    this.ballData,
    required this.currentSummaryData,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'match_id': matchId,
        'seq': seq,
        'op_type': opType,
        'ball_data': ballData,
        'current_summary_data': currentSummaryData,
        'created_at': createdAt.toIso8601String(),
      };

  factory SyncOperation.fromMap(int id, Map<String, dynamic> map) {
    return SyncOperation(
      queueId: id,
      matchId: map['match_id'] as String? ?? '',
      seq: (map['seq'] as num?)?.toInt() ?? 0,
      opType: map['op_type'] as String? ?? 'add',
      ballData: map['ball_data'] is Map ? Map<String, dynamic>.from(map['ball_data'] as Map) : null,
      currentSummaryData: map['current_summary_data'] is Map
          ? Map<String, dynamic>.from(map['current_summary_data'] as Map)
          : {},
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Sembast-backed local persistence layer for offline match balls and sync queue.
class ScoringLocalDb {
  final DatabaseFactory _dbFactory;
  Database? _db;

  ScoringLocalDb({DatabaseFactory? dbFactory})
      : _dbFactory = dbFactory ?? databaseFactoryIo;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDatabase();
    return _db!;
  }

  Future<Database> _initDatabase() async {
    String dbPath = 'cricscore_local.db';
    try {
      final dir = await getApplicationDocumentsDirectory();
      dbPath = '${dir.path}${Platform.pathSeparator}cricscore_local.db';
    } catch (_) {
      // In unit test or environment where path_provider is unavailable, fallback to relative path
      dbPath = 'cricscore_local_test.db';
    }
    return await _dbFactory.openDatabase(dbPath);
  }

  /// Store storeRef for balls of a specific match
  StoreRef<int, Map<String, dynamic>> _ballsStore(String matchId) =>
      intMapStoreFactory.store('balls_$matchId');

  /// Store storeRef for pending sync queue
  StoreRef<int, Map<String, dynamic>> get _syncStore =>
      intMapStoreFactory.store('sync_queue');

  /// Store storeRef for pending match completion payload
  StoreRef<String, Map<String, dynamic>> get _completionStore =>
      stringMapStoreFactory.store('pending_completion');

  /// Save or update a single ball event in local DB
  Future<void> saveBall(String matchId, BallEvent ball) async {
    final db = await database;
    final store = _ballsStore(matchId);
    await store.record(ball.seq).put(db, ball.toMap());
  }

  /// Delete a single ball by seq (for undo)
  Future<void> deleteBall(String matchId, int seq) async {
    final db = await database;
    final store = _ballsStore(matchId);
    await store.record(seq).delete(db);
  }

  /// Get all balls stored locally for a match, ordered ascending by sequence number
  Future<List<BallEvent>> getBalls(String matchId) async {
    final db = await database;
    final store = _ballsStore(matchId);
    final records = await store.find(
      db,
      finder: Finder(sortOrders: [SortOrder(Field.key, true)]),
    );
    return records.map((r) => BallEvent.fromMap(r.value)).toList();
  }

  /// Clear all balls for a match
  Future<void> clearMatch(String matchId) async {
    final db = await database;
    final store = _ballsStore(matchId);
    await store.delete(db);
  }

  /// Enqueue an operation to sync to Firestore
  Future<int> enqueueSyncOp(SyncOperation op) async {
    final db = await database;
    final key = await _syncStore.add(db, op.toMap());
    return key;
  }

  /// Peek all operations currently queued for a match
  Future<List<SyncOperation>> getPendingQueue(String matchId) async {
    final db = await database;
    final records = await _syncStore.find(
      db,
      finder: Finder(
        filter: Filter.equals('match_id', matchId),
        sortOrders: [SortOrder(Field.key, true)],
      ),
    );
    return records.map((r) => SyncOperation.fromMap(r.key, r.value)).toList();
  }

  /// Remove a successfully synced operation from the queue
  Future<void> dequeueSyncOp(int queueId) async {
    final db = await database;
    await _syncStore.record(queueId).delete(db);
  }

  /// Cancels an unsynced 'add' operation for [seq] if still pending in the queue.
  /// Returns true if a pending add operation was found and removed.
  Future<bool> cancelPendingAddOp(String matchId, int seq) async {
    final db = await database;
    final records = await _syncStore.find(
      db,
      finder: Finder(
        filter: Filter.and([
          Filter.equals('match_id', matchId),
          Filter.equals('seq', seq),
          Filter.equals('op_type', 'add'),
        ]),
      ),
    );
    if (records.isNotEmpty) {
      for (final r in records) {
        await _syncStore.record(r.key).delete(db);
      }
      return true;
    }
    return false;
  }

  /// Save pending match completion payload when offline
  Future<void> savePendingCompletion(String matchId, Map<String, dynamic> data) async {
    final db = await database;
    await _completionStore.record(matchId).put(db, data);
  }

  /// Get pending match completion payload
  Future<Map<String, dynamic>?> getPendingCompletion(String matchId) async {
    final db = await database;
    return await _completionStore.record(matchId).get(db);
  }

  /// Clear pending completion payload after successful upload
  Future<void> clearPendingCompletion(String matchId) async {
    final db = await database;
    await _completionStore.record(matchId).delete(db);
  }

  /// Count pending sync operations for a match
  Future<int> getPendingCount(String matchId) async {
    final db = await database;
    final count = await _syncStore.count(
      db,
      filter: Filter.equals('match_id', matchId),
    );
    return count;
  }

  /// Count total pending sync operations across all matches
  Future<int> getTotalPendingCount() async {
    try {
      final db = await database;
      final syncCount = await _syncStore.count(db);
      final compCount = await _completionStore.count(db);
      return syncCount + compCount;
    } catch (_) {
      return 0;
    }
  }

  /// Purge all local data from local database (used on account deletion / sign-out)
  Future<void> clearAll() async {
    try {
      final db = await database;
      await _syncStore.delete(db);
      await _completionStore.delete(db);
      await db.close();
      _db = null;
      String dbPath = 'cricscore_local.db';
      try {
        final dir = await getApplicationDocumentsDirectory();
        dbPath = '${dir.path}${Platform.pathSeparator}cricscore_local.db';
      } catch (_) {
        dbPath = 'cricscore_local_test.db';
      }
      await _dbFactory.deleteDatabase(dbPath);
    } catch (_) {}
  }

  /// Close local database connection
  Future<void> close() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
  }
}
