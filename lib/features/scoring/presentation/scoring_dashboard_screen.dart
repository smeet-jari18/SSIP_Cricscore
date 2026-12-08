import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/presentation/scoring_controller.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/ball_pill.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/scoring_keypad.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/extras_picker_sheet.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/wicket_sheet.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/new_bowler_sheet.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/innings_break_dialog.dart';
import 'package:cricscore_flutter/core/services/device_service.dart';
import 'package:cricscore_flutter/features/matches/presentation/live_viewer_screen.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/sync_status_indicator.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/scorer_warning_banner.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/change_scorer_dialog.dart';

class ScoringDashboardScreen extends ConsumerWidget {
  final String matchId;

  const ScoringDashboardScreen({
    super.key,
    required this.matchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchAsync = ref.watch(matchProvider(matchId));
    final currentUser = ref.watch(authStateProvider).value;

    return matchAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error loading match: $e'),
          ),
        ),
      ),
      data: (match) {
        if (match.isCompleted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              context.pushReplacement('/matches/${match.id}/result');
            }
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Scorer authorization check: non-scorers land on Live Viewer
        final isScorer = currentUser != null && currentUser.uid == match.scorerUid;
        if (!isScorer) {
          return LiveViewerScreen(matchId: match.id);
        }

        return _ScoringScaffold(match: match);
      },
    );
  }
}

class _ScoringScaffold extends ConsumerStatefulWidget {
  final CricketMatch match;

  const _ScoringScaffold({required this.match});

  @override
  ConsumerState<_ScoringScaffold> createState() => _ScoringScaffoldState();
}

class _ScoringScaffoldState extends ConsumerState<_ScoringScaffold> {
  bool _showingModal = false;
  bool _showingRevokedDialog = false;

  @override
  void initState() {
    super.initState();
    ref.read(deviceServiceProvider).setKeepScreenOn(true);
  }

  @override
  void dispose() {
    ref.read(deviceServiceProvider).setKeepScreenOn(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scoringAsync = ref.watch(scoringControllerProvider(widget.match.id));
    final currentUser = ref.watch(authStateProvider).value;
    final teamAPlayersAsync = ref.watch(teamPlayersProvider(widget.match.teamAId));
    final teamBPlayersAsync = ref.watch(teamPlayersProvider(widget.match.teamBId));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Detect if scoring rights were transferred away
    if (currentUser != null && widget.match.scorerUid != currentUser.uid && !_showingRevokedDialog) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_showingRevokedDialog) {
          _showScorerRevokedDialog(context);
        }
      });
    }

    // Build lookup map for player names
    final Map<String, String> playerNames = {};
    if (widget.match.players != null) {
      for (final entry in widget.match.players!.entries) {
        final n = entry.value['name']?.toString();
        if (n != null && n.trim().isNotEmpty) {
          playerNames[entry.key] = n.trim();
        }
      }
    }
    teamAPlayersAsync.whenData((players) {
      for (final p in players) {
        playerNames[p.uid] = p.name;
      }
    });
    teamBPlayersAsync.whenData((players) {
      for (final p in players) {
        playerNames[p.uid] = p.name;
      }
    });

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _showLeaveConfirmDialog(context);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Live Scoring'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => _showLeaveConfirmDialog(context),
          ),
          actions: [
            SyncStatusIndicator(matchId: widget.match.id),
            if (currentUser != null && currentUser.uid == widget.match.ownerUid)
              IconButton(
                icon: const Icon(Icons.swap_horiz),
                tooltip: 'Change Scorer',
                onPressed: () => ChangeScorerDialog.show(context, widget.match, currentUser.uid),
              ),
            IconButton(
              icon: const Icon(Icons.table_chart_outlined),
              tooltip: 'Scorecard',
              onPressed: () => context.push('/matches/${widget.match.id}/scorecard'),
            ),
            IconButton(
              icon: const Icon(Icons.hub_outlined),
              tooltip: 'Match Hub',
              onPressed: () => context.push('/matches/${widget.match.id}/hub'),
            ),
          ],
        ),
        body: scoringAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(child: Text('Error loading state: $err')),
          data: (state) {
            // Check triggers for required sheets
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _checkTriggers(context, state, playerNames);
            });

            final battingTeamName = state.battingTeamId == widget.match.teamAId
                ? widget.match.teamAName
                : widget.match.teamBName;

            final strikerStats = state.battingStats[state.strikerId] ?? const BatterStats(playerId: '');
            final nonStrikerStats = state.battingStats[state.nonStrikerId] ?? const BatterStats(playerId: '');
            final bowlerStats = state.bowlingStats[state.bowlerId] ?? const BowlerStats(playerId: '');

            return Column(
              children: [
                ScorerWarningBanner(matchId: widget.match.id),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header match summary
                        _buildHeaderCard(context, state, battingTeamName, isDark),

                        // Free Hit Banner
                        if (state.isFreeHit)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.warning),
                            ),
                            child: const Row(
                              children: [
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor: AppColors.warning,
                                  child: Text('FH', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.black)),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'FREE HIT — only run out is possible',
                                    softWrap: true,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.warning),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // Batsmen and Bowler Strips
                        _buildPlayersStrip(context, state, strikerStats, nonStrikerStats, bowlerStats, playerNames, isDark),

                        // This Over Ball Pills
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'This Over (${state.currentOverBalls.length} balls)',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                                ),
                              ),
                              Text(
                                'Extras: ${state.extras.total} (wd ${state.extras.wides}, nb ${state.extras.noBalls}, b ${state.extras.byes}, lb ${state.extras.legByes})',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: isDark ? AppColors.darkCard : AppColors.lightCard,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                            ),
                          ),
                          child: state.currentOverBalls.isEmpty
                              ? const Text(
                                  'New over starting. Bowl first delivery.',
                                  style: TextStyle(fontSize: 13, fontStyle: FontStyle.italic),
                                )
                              : Wrap(
                                  spacing: 4,
                                  runSpacing: 6,
                                  children: state.currentOverBalls.map((b) => BallPill(ball: b)).toList(),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Keypad
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    border: Border(
                      top: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: ScoringKeypad(
                      isFreeHit: state.isFreeHit,
                      isEnabled: state.phase != MatchPhase.completed && !widget.match.isCompleted,
                      onRunsPressed: (runs) => _handleNormalRuns(runs),
                      onWidePressed: () => _openExtras(ExtraType.wide),
                      onNoBallPressed: () => _openExtras(ExtraType.noBall),
                      onByePressed: () => _openExtras(ExtraType.bye),
                      onLegByePressed: () => _openExtras(ExtraType.legBye),
                      onWicketPressed: () => _openWicketSheet(state, playerNames),
                      onUndoPressed: () => _handleUndo(state),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCard(BuildContext context, ScoringState state, String battingTeamName, bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isDark ? AppGradients.pitchDark : AppGradients.hero,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Innings ${state.inningsNo} · ${widget.match.matchType}',
                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.destructive,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            battingTeamName,
            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${state.totalRuns}',
                style: const TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.bold),
              ),
              Text(
                '/${state.wickets}',
                style: const TextStyle(color: Colors.white70, fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 12),
              Text(
                '(${state.oversDisplay} / ${state.maxOvers} ov)',
                style: const TextStyle(color: Colors.white70, fontSize: 15, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                'CRR: ${state.currentRunRate.toStringAsFixed(2)}',
                style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              if (state.target != null)
                Text(
                  'Need ${state.runsNeeded} from ${state.ballsRemaining} b · RRR: ${state.requiredRunRate?.toStringAsFixed(2) ?? '-'}',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlayersStrip(
    BuildContext context,
    ScoringState state,
    BatterStats striker,
    BatterStats nonStriker,
    BowlerStats bowler,
    Map<String, String> playerNames,
    bool isDark,
  ) {
    final strikerName = widget.match.resolvePlayerName(state.strikerId, fallbackRosterNames: playerNames);
    final nonStrikerName = widget.match.resolvePlayerName(state.nonStrikerId, fallbackRosterNames: playerNames);
    final bowlerName = widget.match.resolvePlayerName(state.bowlerId, fallbackRosterNames: playerNames);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          // Batters
          Row(
            children: [
              Expanded(
                child: _buildBatterCard(
                  name: strikerName,
                  runs: striker.runs,
                  balls: striker.balls,
                  fours: striker.fours,
                  sixes: striker.sixes,
                  strikeRate: striker.strikeRate,
                  isOnStrike: true,
                  isDark: isDark,
                ),
              ),
              Container(width: 1, height: 48, color: isDark ? AppColors.darkBorder : AppColors.lightBorder, margin: const EdgeInsets.symmetric(horizontal: 10)),
              Expanded(
                child: _buildBatterCard(
                  name: nonStrikerName,
                  runs: nonStriker.runs,
                  balls: nonStriker.balls,
                  fours: nonStriker.fours,
                  sixes: nonStriker.sixes,
                  strikeRate: nonStriker.strikeRate,
                  isOnStrike: false,
                  isDark: isDark,
                ),
              ),
            ],
          ),
          const Divider(height: 18),

          // Active Bowler
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(Icons.sports_baseball_outlined, size: 18, color: AppColors.lightPrimary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bowlerName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${bowler.oversDisplay}-${bowler.maidens}-${bowler.runsConceded}-${bowler.wickets} (Econ ${bowler.economy.toStringAsFixed(1)})',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBatterCard({
    required String name,
    required int runs,
    required int balls,
    required int fours,
    required int sixes,
    required double strikeRate,
    required bool isOnStrike,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (isOnStrike)
              const Padding(
                padding: EdgeInsets.only(right: 4),
                child: Text('🏏', style: TextStyle(fontSize: 12)),
              ),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontWeight: isOnStrike ? FontWeight.bold : FontWeight.w600,
                  fontSize: 14,
                  color: isOnStrike ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary) : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$runs ($balls) · 4s:$fours 6s:$sixes · SR ${strikeRate.toStringAsFixed(1)}',
          style: TextStyle(
            fontSize: 11,
            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
          ),
        ),
      ],
    );
  }

  void _handleNormalRuns(int runs) {
    ref.read(scoringControllerProvider(widget.match.id).notifier).recordBall(runsBat: runs);
  }

  void _openExtras(ExtraType type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => ExtrasPickerSheet(
        extraType: type,
        onSelected: ({required runsBat, required extraType, required extraRuns}) {
          ref.read(scoringControllerProvider(widget.match.id).notifier).recordBall(
                runsBat: runsBat,
                extraType: extraType,
                extraRuns: extraRuns,
              );
        },
      ),
    );
  }

  void _openWicketSheet(ScoringState state, Map<String, String> playerNames) {
    final battingSquad = state.battingTeamId == widget.match.teamAId
        ? (widget.match.squads?.teamA ?? [])
        : (widget.match.squads?.teamB ?? []);
    final fieldingSquad = state.bowlingTeamId == widget.match.teamAId
        ? (widget.match.squads?.teamA ?? [])
        : (widget.match.squads?.teamB ?? []);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => WicketSheet(
        strikerId: state.strikerId,
        nonStrikerId: state.nonStrikerId,
        battingSquad: battingSquad,
        fieldingSquad: fieldingSquad,
        playerNames: playerNames,
        isFreeHit: state.isFreeHit,
        onWicketConfirmed: ({required wicket, required newBatterId}) {
          ref.read(scoringControllerProvider(widget.match.id).notifier).recordBall(
                runsBat: wicket.runOutCompletedRuns,
                wicket: wicket,
              );
          if (newBatterId != null) {
            ref.read(scoringControllerProvider(widget.match.id).notifier).setNewBatter(newBatterId);
          }
        },
      ),
    );
  }

  void _handleUndo(ScoringState state) {
    if (state.phase == MatchPhase.completed || widget.match.isCompleted) {
      showDialog(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Reopen match?'),
          content: const Text(
            'Undoing the last ball will reopen the match, set the status back to live, and clear the saved match result. Are you sure you want to proceed?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
              onPressed: () {
                Navigator.pop(dialogCtx);
                ref.read(scoringControllerProvider(widget.match.id).notifier).undo();
              },
              child: const Text('Reopen & Undo'),
            ),
          ],
        ),
      );
      return;
    }
    ref.read(scoringControllerProvider(widget.match.id).notifier).undo();
  }

  void _checkTriggers(BuildContext context, ScoringState state, Map<String, String> playerNames) {
    if (_showingModal) return;

    if (state.phase == MatchPhase.completed) {
      _showingModal = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.pushReplacement('/matches/${widget.match.id}/result');
        }
      });
      return;
    } else if (state.phase == MatchPhase.inningsBreak) {
      _showingModal = true;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => InningsBreakDialog(
          state: state,
          teamAName: widget.match.teamAName,
          teamBName: widget.match.teamBName,
          teamASquad: widget.match.squads?.teamA ?? [],
          teamBSquad: widget.match.squads?.teamB ?? [],
          playerNames: playerNames,
          onStartSecondInnings: ({required strikerId, required nonStrikerId, required bowlerId}) {
            ref.read(scoringControllerProvider(widget.match.id).notifier).startSecondInnings(
                  strikerId: strikerId,
                  nonStrikerId: nonStrikerId,
                  bowlerId: bowlerId,
                );
          },
        ),
      ).then((_) => _showingModal = false);
    } else if (state.needsNewBowler) {
      final fieldingSquad = state.bowlingTeamId == widget.match.teamAId
          ? (widget.match.squads?.teamA ?? [])
          : (widget.match.squads?.teamB ?? []);

      _showingModal = true;
      showModalBottomSheet(
        context: context,
        isDismissible: false,
        enableDrag: false,
        builder: (_) => NewBowlerSheet(
          previousBowlerId: state.previousBowlerId,
          fieldingSquad: fieldingSquad,
          playerNames: playerNames,
          onBowlerSelected: (bowlerId) {
            ref.read(scoringControllerProvider(widget.match.id).notifier).setNewBowler(bowlerId);
          },
        ),
      ).then((_) => _showingModal = false);
    }
  }

  void _showLeaveConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Leave scoring?'),
        content: const Text(
          'The match stays live and you can resume anytime from the Match Hub.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Stay'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              context.pushReplacement('/matches/${widget.match.id}/hub');
            },
            child: const Text('Leave'),
          ),
        ],
      ),
    );
  }

  void _showScorerRevokedDialog(BuildContext context) {
    _showingRevokedDialog = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber, color: AppColors.destructive),
              SizedBox(width: 8),
              Text('Scoring Transferred'),
            ],
          ),
          content: const Text(
            'You are no longer the scorer for this match. The owner has transferred scoring to another team member.\n\nYou can push any remaining pending balls before moving to the Live Viewer.',
          ),
          actions: [
            TextButton(
              onPressed: () async {
                final queue = ref.read(scoringSyncQueueProvider);
                await queue.syncNow(widget.match.id);
                if (dialogCtx.mounted) {
                  Navigator.pop(dialogCtx);
                  context.pushReplacement('/matches/${widget.match.id}/viewer');
                }
              },
              child: const Text('Push Unsynced Balls'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogCtx);
                context.pushReplacement('/matches/${widget.match.id}/viewer');
              },
              child: const Text('Go to Live Viewer'),
            ),
          ],
        ),
      ),
    );
  }
}
