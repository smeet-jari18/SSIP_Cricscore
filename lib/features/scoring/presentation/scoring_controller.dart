// ignore_for_file: use_null_aware_elements
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/utils/firestore_debug_wrapper.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/repositories/match_repository.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_local_db.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_sync_queue.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/engine/stats_calculator.dart';
import 'package:cricscore_flutter/features/scoring/models/match_result.dart';

final scoringLocalDbProvider = Provider<ScoringLocalDb>((ref) {
  final db = ScoringLocalDb();
  ref.onDispose(() => db.close());
  return db;
});

final scoringSyncQueueProvider = Provider<ScoringSyncQueue>((ref) {
  final localDb = ref.watch(scoringLocalDbProvider);
  final queue = ScoringSyncQueue(localDb: localDb);
  ref.onDispose(() => queue.dispose());
  return queue;
});

final syncStatusProvider =
    StreamProvider.family<SyncStateInfo, String>((ref, matchId) {
  final queue = ref.watch(scoringSyncQueueProvider);
  return queue.stateStream;
});

/// Non-autoDispose notifier to guarantee scoring state survives widget unmounts,
/// app backgrounding, and screen navigation.
final scoringControllerProvider = NotifierProvider.family<
    ScoringController, AsyncValue<ScoringState>, String>(
  (matchId) => ScoringController(matchId),
);

class ScoringController extends Notifier<AsyncValue<ScoringState>> {
  final String matchId;

  ScoringController(this.matchId);

  MatchRepository get _matchRepo => ref.read(matchRepositoryProvider);
  ScoringLocalDb get _localDb => ref.read(scoringLocalDbProvider);
  ScoringSyncQueue get _syncQueue => ref.read(scoringSyncQueueProvider);

  @override
  AsyncValue<ScoringState> build() {
    init();
    return const AsyncValue.loading();
  }

  Future<void> init() async {
    try {
      final match = await _matchRepo.getMatch(matchId);
      await loadAndResume(match);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  ScoringState _createBaseInitialState(CricketMatch match) {
    final squadACount = match.squads?.teamA.length ?? 11;
    final maxWickets = (squadACount > 1 ? squadACount : 11) - 1;

    final battingTeamId = match.battingFirstTeamId ?? match.teamAId;
    final bowlingTeamId = battingTeamId == match.teamAId ? match.teamBId : match.teamAId;

    final battingSquad = battingTeamId == match.teamAId ? match.squads?.teamA : match.squads?.teamB;
    final bowlingSquad = bowlingTeamId == match.teamAId ? match.squads?.teamA : match.squads?.teamB;

    final strikerId = (battingSquad != null && battingSquad.isNotEmpty) ? battingSquad[0] : 'batter_1';
    final nonStrikerId = (battingSquad != null && battingSquad.length > 1) ? battingSquad[1] : 'batter_2';
    final bowlerId = (bowlingSquad != null && bowlingSquad.isNotEmpty) ? bowlingSquad[0] : 'bowler_1';

    final battingTeamName = battingTeamId == match.teamAId ? match.teamAName : match.teamBName;
    final bowlingTeamName = bowlingTeamId == match.teamAId ? match.teamAName : match.teamBName;

    return ScoringEngine.createInitialState(
      matchId: match.id,
      inningsNo: 1,
      battingTeamId: battingTeamId,
      bowlingTeamId: bowlingTeamId,
      battingTeamName: battingTeamName,
      bowlingTeamName: bowlingTeamName,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
      maxOvers: match.overs,
      maxWickets: maxWickets,
    );
  }

  Future<void> loadAndResume(CricketMatch match) async {
    // 1. Read local balls
    final localBalls = await _localDb.getBalls(matchId);

    // 2. Try fetching remote balls to merge
    List<BallEvent> mergedBalls = List.from(localBalls);
    try {
      final remoteSnap = await FirebaseFirestore.instance
          .collection('matches')
          .doc(matchId)
          .collection('balls')
          .get();

      final remoteBalls = remoteSnap.docs
          .map((d) => BallEvent.fromMap(d.data()))
          .toList()
        ..sort((a, b) => a.seq.compareTo(b.seq));

      // Merge by seq
      final Map<int, BallEvent> ballMap = {};
      for (final b in localBalls) {
        ballMap[b.seq] = b;
      }
      for (final b in remoteBalls) {
        ballMap[b.seq] = b;
        await _localDb.saveBall(matchId, b); // keep local in sync
      }
      mergedBalls = ballMap.values.toList()
        ..sort((a, b) => a.seq.compareTo(b.seq));
    } catch (_) {
      // Offline fallback: keep local balls
    }

    // 3. Fold all events sequentially starting from initial base state of match
    final baseInitial = _createBaseInitialState(match);
    var restoredState = ScoringEngine.fold(
      initialState: baseInitial,
      balls: mergedBalls,
    );

    if (match.isCompleted) {
      final cleanResult = (match.result != null && !MatchResultCalculator.isGenericSummary(match.result))
          ? match.result
          : (restoredState.matchResult != null && !MatchResultCalculator.isGenericSummary(restoredState.matchResult)
              ? restoredState.matchResult
              : match.result);
      restoredState = restoredState.copyWith(
        phase: MatchPhase.completed,
        matchResult: cleanResult,
      );
    }

    state = AsyncValue.data(restoredState);

    // Trigger sync queue to push any pending balls
    unawaited(_syncQueue.processQueue(matchId));
  }

  Future<void> recordBall({
    required int runsBat,
    ExtraType extraType = ExtraType.none,
    int extraRuns = 0,
    WicketEvent? wicket,
    String? commentary,
  }) async {
    final currentState = state.value;
    if (currentState == null) return;

    final newSeq = currentState.allBalls.length + 1;
    final ball = BallEvent(
      seq: newSeq,
      inningsNo: currentState.inningsNo,
      overNo: currentState.completedOvers,
      ballNo: currentState.ballsInCurrentOver +
          (extraType != ExtraType.wide && extraType != ExtraType.noBall ? 1 : 0),
      strikerId: currentState.strikerId,
      nonStrikerId: currentState.nonStrikerId,
      bowlerId: currentState.bowlerId,
      runsBat: runsBat,
      extraType: extraType,
      extraRuns: extraRuns,
      wicket: wicket,
      isFreeHit: currentState.isFreeHit,
      commentary: commentary,
      timestamp: DateTime.now(),
      eventType: 'ball',
    );

    // 1. Memory update immediately
    final newState = ScoringEngine.apply(currentState, ball);
    state = AsyncValue.data(newState);

    // 2. Persist to local DB
    await _localDb.saveBall(matchId, ball);

    // 3. Enqueue to sync queue
    final summaryPayload = <String, dynamic>{
      'score': newState.totalRuns,
      'wickets': newState.wickets,
      'overs': newState.oversDisplay,
      'striker_id': newState.strikerId,
      'non_striker_id': newState.nonStrikerId,
      'bowler_id': newState.bowlerId,
    };

    if (newState.phase == MatchPhase.completed) {
      final match = await _matchRepo.getMatch(matchId);
      final result = MatchResultCalculator.computeResult(
        teamAId: match.teamAId,
        teamAName: match.teamAName,
        teamBId: match.teamBId,
        teamBName: match.teamBName,
        battingFirstTeamId: match.battingFirstTeamId ?? match.teamAId,
        innings1Runs: newState.firstInningsRecord?.totalRuns ??
            (match.innings1Summary?.score ??
                (newState.target != null ? newState.target! - 1 : 0)),
        innings1Wickets: newState.firstInningsRecord?.wickets ??
            (match.innings1Summary?.wickets ?? 0),
        innings1Overs: newState.firstInningsRecord?.oversDisplay ??
            (match.innings1Summary?.overs ?? 0.0),
        innings1LegalBalls: newState.firstInningsRecord?.legalBallsBowled ?? 0,
        innings2Runs: newState.totalRuns,
        innings2Wickets: newState.wickets,
        innings2Overs: newState.oversDisplay,
        innings2LegalBalls: newState.legalBallsBowled,
        maxOvers: match.overs,
        playersInXI: match.squads?.teamA.length ?? 11,
      );
      summaryPayload['status'] = 'completed';
      summaryPayload['result'] = result.toMap();
      state = AsyncValue.data(newState.copyWith(matchResult: result.summaryText));
    }

    final op = SyncOperation(
      matchId: matchId,
      seq: newSeq,
      opType: 'add',
      ballData: ball.toMap(),
      currentSummaryData: summaryPayload,
      createdAt: DateTime.now(),
    );
    await _localDb.enqueueSyncOp(op);

    // 4. Background sync
    unawaited(_syncQueue.processQueue(matchId));
  }

  Future<void> undo() async {
    final currentState = state.value;
    if (currentState == null || currentState.allBalls.isEmpty) return;

    final List<BallEvent> ballsToUndo = [];

    // Check if we are in innings 2
    if (currentState.inningsNo == 2) {
      final innings2Deliveries = currentState.allBalls
          .where((b) => b.inningsNo == 2 && b.eventType == 'ball')
          .toList();

      if (innings2Deliveries.length <= 1) {
        // Undoing first ball of innings 2: undo the ball AND the innings_start event
        // This goes back to the Innings Break screen, never into innings 1 balls.
        for (int i = currentState.allBalls.length - 1; i >= 0; i--) {
          final ev = currentState.allBalls[i];
          if (ev.inningsNo == 2) {
            ballsToUndo.add(ev);
          } else {
            break;
          }
        }
      } else {
        ballsToUndo.add(currentState.allBalls.last);
      }
    } else {
      ballsToUndo.add(currentState.allBalls.last);
    }

    final remainingBalls = currentState.allBalls.sublist(
      0,
      currentState.allBalls.length - ballsToUndo.length,
    );

    // Refold state from base initial state
    final match = await _matchRepo.getMatch(matchId);
    final baseInitial = _createBaseInitialState(match);

    final newState = ScoringEngine.fold(
      initialState: baseInitial,
      balls: remainingBalls,
    );
    state = AsyncValue.data(newState);

    final bool wasCompleted =
        currentState.phase == MatchPhase.completed || match.isCompleted;

    // Local DB removal and sync ops for each undone event
    for (final b in ballsToUndo) {
      await _localDb.deleteBall(matchId, b.seq);
      // Cancel pending unsynced add operation if not yet pushed to server
      final wasCanceled = await _localDb.cancelPendingAddOp(matchId, b.seq);
      if (!wasCanceled) {
        // Ball was already pushed to server, queue an undo delete operation
        final op = SyncOperation(
          matchId: matchId,
          seq: b.seq,
          opType: 'undo',
          currentSummaryData: {
            'score': newState.totalRuns,
            'wickets': newState.wickets,
            'overs': newState.oversDisplay,
            'striker_id': newState.strikerId,
            'non_striker_id': newState.nonStrikerId,
            'bowler_id': newState.bowlerId,
            if (wasCompleted) 'status': 'live',
            if (wasCompleted) 'clear_result': true,
            if (newState.inningsNo == 1 && currentState.inningsNo == 2)
              'current_innings': 1,
          },
          createdAt: DateTime.now(),
        );
        await _localDb.enqueueSyncOp(op);
      }
    }

    if (wasCompleted) {
      await guardFirestore(
        operation: 'undo_rollback_completed_status',
        path: 'matches/$matchId',
        call: () => FirebaseFirestore.instance
            .collection('matches')
            .doc(matchId)
            .update({
          'status': 'live',
          'result': FieldValue.delete(),
        }),
      );
    }

    // If transitioned back to innings 1, update Firestore match document
    if (newState.inningsNo == 1 && currentState.inningsNo == 2) {
      await guardFirestore(
        operation: 'undo_rollback_innings_status',
        path: 'matches/$matchId',
        call: () => FirebaseFirestore.instance
            .collection('matches')
            .doc(matchId)
            .update({
          'current_innings': 1,
          'status': 'live',
          'current_summary': {
            'score': newState.totalRuns,
            'wickets': newState.wickets,
            'overs': newState.oversDisplay,
            'striker_id': newState.strikerId,
            'non_striker_id': newState.nonStrikerId,
            'bowler_id': newState.bowlerId,
          },
        }),
      );
    }

    // Sync in background
    unawaited(_syncQueue.processQueue(matchId));
  }

  /// Explicitly completes match and persists result atomically in same batch
  Future<MatchResult> completeMatch({
    String? playerOfTheMatch,
    String? playerOfTheMatchReason,
  }) async {
    final currentState = state.value;
    final match = await _matchRepo.getMatch(matchId);
    if (currentState == null) {
      throw StateError('Cannot complete match: scoring state is null');
    }

    final int innings1Runs = currentState.firstInningsRecord?.totalRuns ??
        (match.innings1Summary?.score ??
            (currentState.target != null ? currentState.target! - 1 : 0));
    final int innings1Wickets = currentState.firstInningsRecord?.wickets ??
        (match.innings1Summary?.wickets ?? 0);
    final double innings1Overs = currentState.firstInningsRecord?.oversDisplay ??
        (match.innings1Summary?.overs ?? 0.0);
    final int innings1LegalBalls =
        currentState.firstInningsRecord?.legalBallsBowled ?? 0;

    final int innings2Runs =
        currentState.inningsNo == 2 ? currentState.totalRuns : 0;
    final int innings2Wickets =
        currentState.inningsNo == 2 ? currentState.wickets : 0;
    final double innings2Overs =
        currentState.inningsNo == 2 ? currentState.oversDisplay : 0.0;
    final int innings2LegalBalls =
        currentState.inningsNo == 2 ? currentState.legalBallsBowled : 0;

    final squadCount = match.squads?.teamA.length ?? 11;
    final result = MatchResultCalculator.computeResult(
      teamAId: match.teamAId,
      teamAName: match.teamAName,
      teamBId: match.teamBId,
      teamBName: match.teamBName,
      battingFirstTeamId: match.battingFirstTeamId ?? match.teamAId,
      innings1Runs: innings1Runs,
      innings1Wickets: innings1Wickets,
      innings1Overs: innings1Overs,
      innings1LegalBalls: innings1LegalBalls,
      innings2Runs: innings2Runs,
      innings2Wickets: innings2Wickets,
      innings2Overs: innings2Overs,
      innings2LegalBalls: innings2LegalBalls,
      maxOvers: match.overs,
      playersInXI: squadCount,
      playerOfTheMatch: playerOfTheMatch,
      playerOfTheMatchReason: playerOfTheMatchReason,
    );

    final batch = FirebaseFirestore.instance.batch();
    final matchRef =
        FirebaseFirestore.instance.collection('matches').doc(matchId);
    batch.update(matchRef, {
      'status': 'completed',
      'result': result.toMap(),
    });

    // Write player stats in the same batch
    final playerStatsMap = StatsCalculator.compute(
      match: match,
      allBalls: currentState.allBalls,
      result: result,
    );
    for (final entry in playerStatsMap.entries) {
      final statRef = matchRef.collection('player_stats').doc(entry.key);
      batch.set(statRef, entry.value.toMap());
    }

    final isTeamABatFirst =
        (match.battingFirstTeamId ?? match.teamAId) == match.teamAId;
    final int teamARuns = isTeamABatFirst ? innings1Runs : innings2Runs;
    final int teamABalls =
        isTeamABatFirst ? innings1LegalBalls : innings2LegalBalls;
    final bool teamAAllOut = isTeamABatFirst
        ? (innings1Wickets >= (squadCount - 1))
        : (innings2Wickets >= (squadCount - 1));

    final int teamBRuns = isTeamABatFirst ? innings2Runs : innings1Runs;
    final int teamBBalls =
        isTeamABatFirst ? innings2LegalBalls : innings1LegalBalls;
    final bool teamBAllOut = isTeamABatFirst
        ? (innings2Wickets >= (squadCount - 1))
        : (innings1Wickets >= (squadCount - 1));

    Map<String, dynamic>? fixtureSummary;
    if (match.tournamentId != null &&
        match.tournamentId!.isNotEmpty &&
        match.fixtureId != null &&
        match.fixtureId!.isNotEmpty) {
      fixtureSummary = {
        'winner_team_id': result.winnerTeamId,
        'margin': result.summaryText,
        'team_a_runs': teamARuns,
        'team_a_balls': teamABalls,
        'team_a_all_out': teamAAllOut,
        'team_b_runs': teamBRuns,
        'team_b_balls': teamBBalls,
        'team_b_all_out': teamBAllOut,
      };

      final fixtureRef = FirebaseFirestore.instance
          .collection('tournaments')
          .doc(match.tournamentId)
          .collection('fixtures')
          .doc(match.fixtureId);

      batch.update(fixtureRef, {
        'status': 'completed',
        'result_summary': fixtureSummary,
      });
    }

    try {
      await batch.commit();
      // Idempotently update career summary records for users with a uid
      unawaited(_updatePlayerStatsSummaries(playerStatsMap));
    } catch (_) {
      await _localDb.savePendingCompletion(matchId, {
        'result': result.toMap(),
        'player_stats': playerStatsMap.map((k, v) => MapEntry(k, v.toMap())),
        if (match.tournamentId case final tId?) 'tournament_id': tId,
        if (match.fixtureId case final fId?) 'fixture_id': fId,
        if (fixtureSummary case final fs?) 'fixture_result_summary': fs,
      });

      final op = SyncOperation(
        matchId: matchId,
        seq: currentState.allBalls.length + 1,
        opType: 'update',
        currentSummaryData: {
          'status': 'completed',
          'result': result.toMap(),
        },
        createdAt: DateTime.now(),
      );
      await _localDb.enqueueSyncOp(op);
      unawaited(_syncQueue.processQueue(matchId));
    }

    state = AsyncValue.data(
      currentState.copyWith(
        phase: MatchPhase.completed,
        matchResult: result.summaryText,
      ),
    );

    return result;
  }

  /// Ends match early as abandoned / no result with required reason
  Future<MatchResult> abandonMatch(String reason) async {
    final currentState = state.value;
    final match = await _matchRepo.getMatch(matchId);

    final result = MatchResultCalculator.computeResult(
      teamAId: match.teamAId,
      teamAName: match.teamAName,
      teamBId: match.teamBId,
      teamBName: match.teamBName,
      battingFirstTeamId: match.battingFirstTeamId ?? match.teamAId,
      innings1Runs: currentState?.firstInningsRecord?.totalRuns ?? 0,
      innings1Wickets: currentState?.firstInningsRecord?.wickets ?? 0,
      innings1Overs: currentState?.firstInningsRecord?.oversDisplay ?? 0.0,
      innings1LegalBalls:
          currentState?.firstInningsRecord?.legalBallsBowled ?? 0,
      innings2Runs:
          currentState?.inningsNo == 2 ? currentState!.totalRuns : 0,
      innings2Wickets:
          currentState?.inningsNo == 2 ? currentState!.wickets : 0,
      innings2Overs:
          currentState?.inningsNo == 2 ? currentState!.oversDisplay : 0.0,
      innings2LegalBalls:
          currentState?.inningsNo == 2 ? currentState!.legalBallsBowled : 0,
      maxOvers: match.overs,
      playersInXI: match.squads?.teamA.length ?? 11,
      isAbandoned: true,
      abandonReason: reason,
    );

    final batch = FirebaseFirestore.instance.batch();
    final matchRef =
        FirebaseFirestore.instance.collection('matches').doc(matchId);
    batch.update(matchRef, {
      'status': 'completed',
      'result': result.toMap(),
    });

    // Write player stats for abandoned match
    final playerStatsMap = StatsCalculator.compute(
      match: match,
      allBalls: currentState?.allBalls ?? [],
      result: result,
    );
    for (final entry in playerStatsMap.entries) {
      final statRef = matchRef.collection('player_stats').doc(entry.key);
      batch.set(statRef, entry.value.toMap());
    }

    try {
      await batch.commit();
      unawaited(_updatePlayerStatsSummaries(playerStatsMap));
    } catch (_) {
      final op = SyncOperation(
        matchId: matchId,
        seq: (currentState?.allBalls.length ?? 0) + 1,
        opType: 'update',
        currentSummaryData: {
          'status': 'completed',
          'result': result.toMap(),
        },
        createdAt: DateTime.now(),
      );
      await _localDb.enqueueSyncOp(op);
      unawaited(_syncQueue.processQueue(matchId));
    }

    if (currentState != null) {
      state = AsyncValue.data(
        currentState.copyWith(
          phase: MatchPhase.completed,
          matchResult: result.summaryText,
        ),
      );
    }

    return result;
  }

  /// Reopens match by undoing the last delivery and setting status back to live
  Future<void> reopenMatch() async {
    await undo();
  }

  void setNewBatter(String batterId) {
    final currentState = state.value;
    if (currentState == null) return;
    final newState = ScoringEngine.setNewBatter(currentState, batterId);
    state = AsyncValue.data(newState);
  }

  void setNewBowler(String bowlerId) {
    final currentState = state.value;
    if (currentState == null) return;
    final newState = ScoringEngine.setNewBowler(currentState, bowlerId);
    state = AsyncValue.data(newState);
  }

  Future<void> startSecondInnings({
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
  }) async {
    final currentState = state.value;
    if (currentState == null) return;

    final int endSeq = currentState.allBalls.length + 1;
    final String endReason = currentState.wickets >= currentState.maxWickets
        ? 'all_out'
        : 'overs';

    final endEvent = BallEvent(
      seq: endSeq,
      inningsNo: 1,
      overNo: currentState.completedOvers,
      ballNo: currentState.ballsInCurrentOver,
      strikerId: currentState.strikerId,
      nonStrikerId: currentState.nonStrikerId,
      bowlerId: currentState.bowlerId,
      eventType: 'innings_end',
      endReason: endReason,
      timestamp: DateTime.now(),
    );

    final int startSeq = endSeq + 1;
    final int target = currentState.totalRuns + 1;
    final String newBattingTeamId = currentState.bowlingTeamId;
    final String newBowlingTeamId = currentState.battingTeamId;

    final startEvent = BallEvent(
      seq: startSeq,
      inningsNo: 2,
      overNo: 0,
      ballNo: 0,
      strikerId: strikerId,
      nonStrikerId: nonStrikerId,
      bowlerId: bowlerId,
      eventType: 'innings_start',
      target: target,
      battingTeamId: newBattingTeamId,
      bowlingTeamId: newBowlingTeamId,
      timestamp: DateTime.now(),
    );

    // Apply events to state
    var updatedState = ScoringEngine.apply(currentState, endEvent);
    updatedState = ScoringEngine.apply(updatedState, startEvent);
    state = AsyncValue.data(updatedState);

    // Persist to local DB
    await _localDb.saveBall(matchId, endEvent);
    await _localDb.saveBall(matchId, startEvent);

    // Atomic batch write to Firestore (matches doc + both events)
    final batch = FirebaseFirestore.instance.batch();
    final matchRef = FirebaseFirestore.instance.collection('matches').doc(matchId);
    final endDocRef = matchRef.collection('balls').doc('$endSeq');
    final startDocRef = matchRef.collection('balls').doc('$startSeq');

    final summaryPayload = {
      'score': 0,
      'wickets': 0,
      'overs': 0.0,
      'striker_id': strikerId,
      'non_striker_id': nonStrikerId,
      'bowler_id': bowlerId,
    };

    final innings1Summary = {
      'score': currentState.totalRuns,
      'wickets': currentState.wickets,
      'overs': currentState.oversDisplay,
      'team_id': currentState.battingTeamId,
    };

    batch.set(endDocRef, endEvent.toMap());
    batch.set(startDocRef, startEvent.toMap());
    batch.update(matchRef, {
      'current_innings': 2,
      'target': target,
      'current_summary': summaryPayload,
      'innings1_summary': innings1Summary,
      'status': 'live',
    });

    try {
      await batch.commit();
    } catch (_) {
      // Offline fallback: enqueue ops
      final opEnd = SyncOperation(
        matchId: matchId,
        seq: endSeq,
        opType: 'add',
        ballData: endEvent.toMap(),
        currentSummaryData: summaryPayload,
        createdAt: DateTime.now(),
      );
      final opStart = SyncOperation(
        matchId: matchId,
        seq: startSeq,
        opType: 'add',
        ballData: startEvent.toMap(),
        currentSummaryData: summaryPayload,
        createdAt: DateTime.now(),
      );
      await _localDb.enqueueSyncOp(opEnd);
      await _localDb.enqueueSyncOp(opStart);
      unawaited(_syncQueue.processQueue(matchId));
    }
  }

  Future<void> _updatePlayerStatsSummaries(
    Map<String, PlayerMatchStats> playerStatsMap,
  ) async {
    final firestore = FirebaseFirestore.instance;
    for (final stat in playerStatsMap.values) {
      if (stat.uid == null || stat.uid!.isEmpty) continue;
      final uid = stat.uid!;
      final summaryRef =
          firestore.collection('players_stats_summary').doc(uid);

      try {
        await firestore.runTransaction((tx) async {
          final snap = await tx.get(summaryRef);
          final data = snap.data() ?? {};
          final processedMatches =
              (data['processed_match_ids'] as List<dynamic>?)
                      ?.map((e) => e.toString())
                      .toList() ??
                  <String>[];

          // Idempotent: skip if already processed for this match
          if (processedMatches.contains(matchId)) {
            return;
          }

          final currentHighest =
              (data['highest_score'] as num?)?.toInt() ?? 0;
          final newHighest =
              stat.runs > currentHighest ? stat.runs : currentHighest;

          final updatedData = {
            'uid': uid,
            'name': stat.playerName,
            'matches': FieldValue.increment(1),
            'innings': FieldValue.increment(stat.inningsBatted),
            'runs': FieldValue.increment(stat.runs),
            'balls': FieldValue.increment(stat.balls),
            'fours': FieldValue.increment(stat.fours),
            'sixes': FieldValue.increment(stat.sixes),
            'highest_score': newHighest,
            'fifties': FieldValue.increment(
                stat.runs >= 50 && stat.runs < 100 ? 1 : 0),
            'hundreds': FieldValue.increment(stat.runs >= 100 ? 1 : 0),
            'not_outs': FieldValue.increment(stat.notOut ? 1 : 0),
            'wickets': FieldValue.increment(stat.bowling.wickets),
            'overs_balls': FieldValue.increment(stat.bowling.oversBalls),
            'runs_conceded':
                FieldValue.increment(stat.bowling.runsConceded),
            'maidens': FieldValue.increment(stat.bowling.maidens),
            'catches': FieldValue.increment(stat.fielding.catches),
            'stumpings': FieldValue.increment(stat.fielding.stumpings),
            'run_outs': FieldValue.increment(stat.fielding.runOuts),
            'processed_match_ids': FieldValue.arrayUnion([matchId]),
            'updated_at': FieldValue.serverTimestamp(),
          };

          if (!snap.exists) {
            tx.set(summaryRef, updatedData);
          } else {
            tx.update(summaryRef, updatedData);
          }
        });
      } catch (e) {
        // Log transaction error (e.g. offline)
        // Can be rebuilt anytime from player_stats collection
      }
    }
  }
}
