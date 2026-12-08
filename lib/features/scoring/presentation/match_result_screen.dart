import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';
import 'package:cricscore_flutter/features/scoring/models/match_result.dart';
import 'package:cricscore_flutter/features/scoring/presentation/match_scorecard_screen.dart';
import 'package:cricscore_flutter/features/scoring/presentation/scoring_controller.dart';

class MatchResultScreen extends ConsumerStatefulWidget {
  final String matchId;

  const MatchResultScreen({
    super.key,
    required this.matchId,
  });

  @override
  ConsumerState<MatchResultScreen> createState() => _MatchResultScreenState();
}

class _MatchResultScreenState extends ConsumerState<MatchResultScreen> {
  String? _selectedPotmPlayerId;
  String? _selectedPotmReason;
  bool _isSavingPotm = false;
  bool _didBackfill = false;

  void _checkAndBackfill(CricketMatch match, ScoringState? foldedState) {
    if (_didBackfill || !match.isCompleted) return;
    final rawSummary = match.matchResult?.summaryText ?? match.result;
    if (MatchResultCalculator.isGenericSummary(rawSummary)) {
      _didBackfill = true;
      final rebuilt = _buildFallbackResult(match, foldedState);
      FirebaseFirestore.instance.collection('matches').doc(match.id).update({
        'result': rebuilt.toMap(),
      }).catchError((_) {});
    }
  }

  MatchResult _buildFallbackResult(CricketMatch match, ScoringState? foldedState) {
    final squadCount = match.squads?.teamA.length ?? 11;
    final battingFirstId = match.battingFirstTeamId ?? match.teamAId;
    final inn1Runs = foldedState?.firstInningsRecord?.totalRuns ??
        (match.innings1Summary?.score ??
            (foldedState?.target != null ? foldedState!.target! - 1 : 0));
    final inn1Wickets = foldedState?.firstInningsRecord?.wickets ??
        (match.innings1Summary?.wickets ?? 0);
    final inn1Overs = foldedState?.firstInningsRecord?.oversDisplay ??
        (match.innings1Summary?.overs ?? 0.0);
    final inn1Balls = foldedState?.firstInningsRecord?.legalBallsBowled ?? 0;

    final inn2Runs = (foldedState?.inningsNo == 2)
        ? foldedState!.totalRuns
        : (match.currentSummary?.score ?? 0);
    final inn2Wickets = (foldedState?.inningsNo == 2)
        ? foldedState!.wickets
        : (match.currentSummary?.wickets ?? 0);
    final inn2Overs = (foldedState?.inningsNo == 2)
        ? foldedState!.oversDisplay
        : (match.currentSummary?.overs ?? 0.0);
    final inn2Balls = (foldedState?.inningsNo == 2)
        ? foldedState!.legalBallsBowled
        : 0;

    return MatchResultCalculator.computeResult(
      teamAId: match.teamAId,
      teamAName: match.teamAName,
      teamBId: match.teamBId,
      teamBName: match.teamBName,
      battingFirstTeamId: battingFirstId,
      innings1Runs: inn1Runs,
      innings1Wickets: inn1Wickets,
      innings1Overs: inn1Overs,
      innings1LegalBalls: inn1Balls,
      innings2Runs: inn2Runs,
      innings2Wickets: inn2Wickets,
      innings2Overs: inn2Overs,
      innings2LegalBalls: inn2Balls,
      maxOvers: match.overs,
      playersInXI: squadCount,
      playerOfTheMatch: match.matchResult?.playerOfTheMatch,
      playerOfTheMatchReason: match.matchResult?.playerOfTheMatchReason,
    );
  }

  String _resolveResultSummary(CricketMatch match, ScoringState? foldedState) {
    if (match.matchResult != null && !MatchResultCalculator.isGenericSummary(match.matchResult!.summaryText)) {
      return match.matchResult!.summaryText;
    }
    if (match.result != null && !MatchResultCalculator.isGenericSummary(match.result)) {
      return match.result!;
    }
    if (foldedState?.matchResult != null && !MatchResultCalculator.isGenericSummary(foldedState!.matchResult)) {
      return foldedState.matchResult!;
    }
    final rebuilt = _buildFallbackResult(match, foldedState);
    return rebuilt.summaryText;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final matchAsync = ref.watch(matchProvider(widget.matchId));
    final ballsAsync = ref.watch(matchBallsStreamProvider(widget.matchId));
    final currentUser = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Result'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/matches');
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share Result',
            onPressed: () {
              final match = matchAsync.value;
              if (match != null) {
                _shareResult(match);
              }
            },
          ),
        ],
      ),
      body: matchAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: AppColors.destructive),
                const SizedBox(height: 12),
                Text('Error: $err', textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.refresh(matchProvider(widget.matchId)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (match) {
          final teamAPlayersAsync = ref.watch(teamPlayersProvider(match.teamAId));
          final teamBPlayersAsync = ref.watch(teamPlayersProvider(match.teamBId));

          final Map<String, String> playerNames = {};
          if (match.players != null) {
            for (final entry in match.players!.entries) {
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

          return ballsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _buildResultContent(
              context,
              match: match,
              balls: const [],
              playerNames: playerNames,
              currentUserUid: currentUser?.uid,
              isDark: isDark,
            ),
            data: (balls) => _buildResultContent(
              context,
              match: match,
              balls: balls,
              playerNames: playerNames,
              currentUserUid: currentUser?.uid,
              isDark: isDark,
            ),
          );
        },
      ),
    );
  }

  Widget _buildResultContent(
    BuildContext context, {
    required CricketMatch match,
    required List<BallEvent> balls,
    required Map<String, String> playerNames,
    required String? currentUserUid,
    required bool isDark,
  }) {
    final isScorer = currentUserUid != null &&
        (match.scorerUid == currentUserUid || match.ownerUid == currentUserUid);

    // Fold engine state if balls available
    final battingFirstId = match.battingFirstTeamId ?? match.teamAId;
    final bowlingFirstId =
        battingFirstId == match.teamAId ? match.teamBId : match.teamAId;

    final squadACount = match.squads?.teamA.length ?? 11;
    final maxWickets = (squadACount > 1 ? squadACount : 11) - 1;

    final battingFirstName = battingFirstId == match.teamAId ? match.teamAName : match.teamBName;
    final bowlingFirstName = bowlingFirstId == match.teamAId ? match.teamAName : match.teamBName;

    final baseInitial = ScoringEngine.createInitialState(
      matchId: match.id,
      inningsNo: 1,
      battingTeamId: battingFirstId,
      bowlingTeamId: bowlingFirstId,
      battingTeamName: battingFirstName,
      bowlingTeamName: bowlingFirstName,
      strikerId: (match.squads?.teamA.isNotEmpty ?? false)
          ? match.squads!.teamA[0]
          : 'batter_1',
      nonStrikerId: (match.squads?.teamA.length ?? 0) > 1
          ? match.squads!.teamA[1]
          : 'batter_2',
      bowlerId: (match.squads?.teamB.isNotEmpty ?? false)
          ? match.squads!.teamB[0]
          : 'bowler_1',
      maxOvers: match.overs,
      maxWickets: maxWickets,
    );

    final foldedState = balls.isNotEmpty
        ? ScoringEngine.fold(initialState: baseInitial, balls: balls)
        : null;

    // Collect all batting and bowling stats across both innings
    final Map<String, BatterStats> allBatting = {};
    final Map<String, BowlerStats> allBowling = {};

    if (foldedState != null) {
      if (foldedState.firstInningsRecord != null) {
        allBatting.addAll(foldedState.firstInningsRecord!.battingStats);
        allBowling.addAll(foldedState.firstInningsRecord!.bowlingStats);
      }
      allBatting.addAll(foldedState.battingStats);
      allBowling.addAll(foldedState.bowlingStats);
    }

    // Top performers calculation
    final teamABatters = <BatterStats>[];
    final teamABowlers = <BowlerStats>[];
    final teamBBatters = <BatterStats>[];
    final teamBBowlers = <BowlerStats>[];

    final isTeamABattingFirst = battingFirstId == match.teamAId;

    if (foldedState != null) {
      final inn1Batting = foldedState.firstInningsRecord?.battingStats ??
          (foldedState.inningsNo == 1 ? foldedState.battingStats : const <String, BatterStats>{});
      final inn1Bowling = foldedState.firstInningsRecord?.bowlingStats ??
          (foldedState.inningsNo == 1 ? foldedState.bowlingStats : const <String, BowlerStats>{});
      final inn2Batting = foldedState.inningsNo == 2
          ? foldedState.battingStats
          : const <String, BatterStats>{};
      final inn2Bowling = foldedState.inningsNo == 2
          ? foldedState.bowlingStats
          : const <String, BowlerStats>{};

      if (isTeamABattingFirst) {
        teamABatters.addAll(inn1Batting.values);
        teamBBowlers.addAll(inn1Bowling.values);
        teamBBatters.addAll(inn2Batting.values);
        teamABowlers.addAll(inn2Bowling.values);
      } else {
        teamBBatters.addAll(inn1Batting.values);
        teamABowlers.addAll(inn1Bowling.values);
        teamABatters.addAll(inn2Batting.values);
        teamBBowlers.addAll(inn2Bowling.values);
      }
    }

    teamABatters.sort((a, b) {
      final r = b.runs.compareTo(a.runs);
      if (r != 0) return r;
      return b.strikeRate.compareTo(a.strikeRate);
    });

    teamBBatters.sort((a, b) {
      final r = b.runs.compareTo(a.runs);
      if (r != 0) return r;
      return b.strikeRate.compareTo(a.strikeRate);
    });

    teamABowlers.sort((a, b) {
      final w = b.wickets.compareTo(a.wickets);
      if (w != 0) return w;
      return a.runsConceded.compareTo(b.runsConceded);
    });

    teamBBowlers.sort((a, b) {
      final w = b.wickets.compareTo(a.wickets);
      if (w != 0) return w;
      return a.runsConceded.compareTo(b.runsConceded);
    });

    final topBatterA = teamABatters.isNotEmpty ? teamABatters.first : null;
    final topBowlerA = teamABowlers.isNotEmpty ? teamABowlers.first : null;
    final topBatterB = teamBBatters.isNotEmpty ? teamBBatters.first : null;
    final topBowlerB = teamBBowlers.isNotEmpty ? teamBBowlers.first : null;

    // Player of the match suggestions
    final playerPoints = MatchResultCalculator.calculatePlayerPoints(
      allBattingStats: allBatting,
      allBowlingStats: allBowling,
      playerNames: playerNames,
    );

    final suggestedPotm = playerPoints.isNotEmpty ? playerPoints.first : null;
    final storedPotm = match.matchResult?.playerOfTheMatch;
    final storedPotmReason = match.matchResult?.playerOfTheMatchReason;

    final currentPotmName = _selectedPotmPlayerId != null
        ? match.resolvePlayerName(_selectedPotmPlayerId, fallbackRosterNames: playerNames)
        : (storedPotm ?? suggestedPotm?.playerName ?? 'Not selected');

    final currentPotmReason = _selectedPotmReason ??
        storedPotmReason ??
        suggestedPotm?.pointsBreakdown ??
        '';

    _checkAndBackfill(match, foldedState);
    final resultSummary = _resolveResultSummary(match, foldedState);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Trophy Winner Banner
          _buildWinnerBanner(context, resultSummary, match, isDark),
          const SizedBox(height: 16),

          // 2. Both Team Scores Card
          _buildScoresCard(context, match, foldedState, isDark),
          const SizedBox(height: 20),

          // 3. Top Performers Section
          _buildTopPerformersSection(
            context,
            match: match,
            topBatterA: topBatterA,
            topBowlerA: topBowlerA,
            topBatterB: topBatterB,
            topBowlerB: topBowlerB,
            playerNames: playerNames,
            isDark: isDark,
          ),
          const SizedBox(height: 20),

          // 4. Player of the Match Card
          _buildPotmCard(
            context,
            potmName: currentPotmName,
            potmReason: currentPotmReason,
            isScorer: isScorer,
            playerPoints: playerPoints,
            onSelectPotm: (playerId, reason) {
              setState(() {
                _selectedPotmPlayerId = playerId;
                _selectedPotmReason = reason;
              });
            },
            onConfirmPotm: () => _confirmPotm(match, currentPotmName, currentPotmReason),
            isDark: isDark,
          ),
          const SizedBox(height: 24),

          // 5. Action Buttons
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => context.push('/matches/${match.id}/scorecard'),
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('View Full Scorecard', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => _shareResult(match),
            icon: const Icon(Icons.share),
            label: const Text('Share Result', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 10),

          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/matches');
              }
            },
            icon: const Icon(Icons.sports_cricket),
            label: const Text('Back to Matches'),
          ),

          // Scorer Reopen / Undo Option
          if (isScorer) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: AppColors.destructive,
                padding: const EdgeInsets.symmetric(vertical: 10),
              ),
              onPressed: () => _showReopenConfirmDialog(context, match),
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('Undo Last Ball & Reopen Match'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWinnerBanner(
    BuildContext context,
    String resultText,
    CricketMatch match,
    bool isDark,
  ) {
    final isTie = match.matchResult?.type == 'tie';
    final isNoResult = match.matchResult?.type == 'no_result';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        gradient: isDark ? AppGradients.pitchDark : AppGradients.hero,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isNoResult
                  ? Icons.info_outline
                  : (isTie ? Icons.handshake_outlined : Icons.emoji_events),
              size: 42,
              color: isNoResult ? Colors.white : AppColors.warning,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            resultText,
            textAlign: TextAlign.center,
            softWrap: true,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  '${match.matchType} · ${match.overs} Overs · ${match.groundName.isNotEmpty ? match.groundName : 'Local Ground'}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildScoresCard(
    BuildContext context,
    CricketMatch match,
    ScoringState? state,
    bool isDark,
  ) {
    final teamAScore = match.matchResult?.teamAScore.isNotEmpty == true
        ? match.matchResult!.teamAScore
        : _computeTeamScore(match, state, match.teamAId);

    final teamBScore = match.matchResult?.teamBScore.isNotEmpty == true
        ? match.matchResult!.teamBScore
        : _computeTeamScore(match, state, match.teamBId);

    final winnerId = match.matchResult?.winnerTeamId;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          _buildScoreRow(
            name: match.teamAName,
            score: teamAScore,
            isWinner: winnerId == match.teamAId,
            isDark: isDark,
          ),
          const Divider(height: 20),
          _buildScoreRow(
            name: match.teamBName,
            score: teamBScore,
            isWinner: winnerId == match.teamBId,
            isDark: isDark,
          ),
          if (match.toss != null) ...[
            const SizedBox(height: 10),
            Text(
              '${match.toss!.winnerId == match.teamAId ? match.teamAName : match.teamBName} chose to ${match.toss!.electedTo} first',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildScoreRow({
    required String name,
    required String score,
    required bool isWinner,
    required bool isDark,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              if (isWinner) ...[
                const Icon(Icons.emoji_events, size: 16, color: AppColors.warning),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: isWinner ? FontWeight.bold : FontWeight.w600,
                    color: isWinner
                        ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                        : null,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            score.isNotEmpty ? score : '—',
            style: TextStyle(
              fontSize: 16,
              fontWeight: isWinner ? FontWeight.bold : FontWeight.w600,
            ),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  String _computeTeamScore(CricketMatch match, ScoringState? state, String teamId) {
    if (state == null) {
      if (match.currentSummary != null && match.battingFirstTeamId == teamId) {
        return '${match.currentSummary!.score}/${match.currentSummary!.wickets} (${match.currentSummary!.overs} ov)';
      }
      return '';
    }

    final isBattingFirst = (match.battingFirstTeamId ?? match.teamAId) == teamId;
    if (isBattingFirst) {
      final inn1 = state.firstInningsRecord;
      if (inn1 != null) {
        return '${inn1.totalRuns}/${inn1.wickets} (${inn1.oversDisplay} ov)';
      } else if (state.inningsNo == 1) {
        return '${state.totalRuns}/${state.wickets} (${state.oversDisplay} ov)';
      }
    } else {
      if (state.inningsNo == 2) {
        return '${state.totalRuns}/${state.wickets} (${state.oversDisplay} ov)';
      }
    }
    return '';
  }

  Widget _buildTopPerformersSection(
    BuildContext context, {
    required CricketMatch match,
    required BatterStats? topBatterA,
    required BowlerStats? topBowlerA,
    required BatterStats? topBatterB,
    required BowlerStats? topBowlerB,
    required Map<String, String> playerNames,
    required bool isDark,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Top Performers',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _buildTeamPerformersCard(
          teamName: match.teamAName,
          topBatter: topBatterA,
          topBowler: topBowlerA,
          playerNames: playerNames,
          isDark: isDark,
        ),
        const SizedBox(height: 12),
        _buildTeamPerformersCard(
          teamName: match.teamBName,
          topBatter: topBatterB,
          topBowler: topBowlerB,
          playerNames: playerNames,
          isDark: isDark,
        ),
      ],
    );
  }

  Widget _buildTeamPerformersCard({
    required String teamName,
    required BatterStats? topBatter,
    required BowlerStats? topBowler,
    required Map<String, String> playerNames,
    required bool isDark,
  }) {
    final rawBatter = topBatter != null ? playerNames[topBatter.playerId] : null;
    final batterName = (rawBatter != null && rawBatter.trim().isNotEmpty && !rawBatter.startsWith('guest_'))
        ? rawBatter.trim()
        : (topBatter != null ? 'Player' : 'None');
    final batterStat = topBatter != null
        ? '${topBatter.runs} (${topBatter.balls}b, ${topBatter.fours}x4, ${topBatter.sixes}x6)'
        : '—';

    final rawBowler = topBowler != null ? playerNames[topBowler.playerId] : null;
    final bowlerName = (rawBowler != null && rawBowler.trim().isNotEmpty && !rawBowler.startsWith('guest_'))
        ? rawBowler.trim()
        : (topBowler != null ? 'Player' : 'None');
    final bowlerStat = topBowler != null
        ? '${topBowler.wickets}/${topBowler.runsConceded} (${topBowler.oversDisplay} ov)'
        : '—';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            teamName,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Text('🏏 ', style: TextStyle(fontSize: 14)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            batterName,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            batterStat,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? AppColors.darkMutedForeground
                                  : AppColors.lightMutedForeground,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    const Text('🎯 ', style: TextStyle(fontSize: 14)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bowlerName,
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            bowlerStat,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark
                                  ? AppColors.darkMutedForeground
                                  : AppColors.lightMutedForeground,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPotmCard(
    BuildContext context, {
    required String potmName,
    required String potmReason,
    required bool isScorer,
    required List<PlayerMatchPoints> playerPoints,
    required void Function(String playerId, String reason) onSelectPotm,
    required VoidCallback onConfirmPotm,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.star, size: 18, color: AppColors.warning),
                  SizedBox(width: 6),
                  Text(
                    'Player of the Match',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
              if (isScorer && playerPoints.isNotEmpty)
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () => _openPotmPicker(context, playerPoints, onSelectPotm, isDark),
                  child: const Text('Change', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            potmName,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
          if (potmReason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              potmReason,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
              ),
            ),
          ],
          if (isScorer && _selectedPotmPlayerId != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
                onPressed: _isSavingPotm ? null : onConfirmPotm,
                icon: _isSavingPotm
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.check, size: 16),
                label: const Text('Confirm Player of the Match', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _openPotmPicker(
    BuildContext context,
    List<PlayerMatchPoints> playerPoints,
    void Function(String playerId, String reason) onSelect,
    bool isDark,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(16),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Player of the Match',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              'Fantasy Points: 1 pt per run, 1 pt per 4, 2 pts per 6, 20 pts per wicket, 10 pts per maiden.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const Divider(height: 20),
            Expanded(
              child: ListView.separated(
                itemCount: playerPoints.length,
                separatorBuilder: (_, index) => const Divider(height: 1),
                itemBuilder: (_, index) {
                  final p = playerPoints[index];
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      radius: 14,
                      backgroundColor: index == 0 ? AppColors.warning : Colors.grey.shade300,
                      child: Text(
                        '#${index + 1}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: index == 0 ? Colors.black : Colors.black87,
                        ),
                      ),
                    ),
                    title: Text(p.playerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(p.pointsBreakdown, style: const TextStyle(fontSize: 11)),
                    trailing: Text(
                      '${p.totalPoints} pts',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.lightPrimary),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onSelect(p.playerId, '${p.pointsBreakdown} (${p.totalPoints} pts)');
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmPotm(
    CricketMatch match,
    String potmName,
    String potmReason,
  ) async {
    setState(() => _isSavingPotm = true);
    try {
      final matchRef = FirebaseFirestore.instance.collection('matches').doc(match.id);
      await matchRef.update({
        'result.player_of_the_match': potmName,
        'result.player_of_the_match_reason': potmReason,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Player of the match updated successfully!')),
        );
        setState(() {
          _selectedPotmPlayerId = null;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update POTM: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingPotm = false);
    }
  }

  void _shareResult(CricketMatch match) {
    final result = _resolveResultSummary(match, null);
    final potm = match.matchResult?.playerOfTheMatch;

    final shareText = '''
🏏 CricScore Match Result

${match.teamAName} vs ${match.teamBName}
🏆 Result: $result
${match.matchResult?.teamAScore.isNotEmpty == true ? '${match.teamAName}: ${match.matchResult!.teamAScore}\n' : ''}${match.matchResult?.teamBScore.isNotEmpty == true ? '${match.teamBName}: ${match.matchResult!.teamBScore}\n' : ''}${potm != null ? '⭐ Player of the Match: $potm\n' : ''}
Venue: ${match.groundName.isNotEmpty ? match.groundName : 'Local Ground'}
Date: ${match.scheduledAt.day}/${match.scheduledAt.month}/${match.scheduledAt.year}

Scored live with CricScore 🏏
''';

    Share.share(shareText.trim());
  }

  void _showReopenConfirmDialog(BuildContext context, CricketMatch match) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Reopen Match?'),
        content: const Text(
          'This will undo the final ball, set the match status back to live, and clear the saved match result. Are you sure you want to reopen scoring?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.destructive),
            onPressed: () async {
              Navigator.pop(dialogCtx);
              await ref.read(scoringControllerProvider(match.id).notifier).undo();
              if (context.mounted) {
                context.pushReplacement('/matches/${match.id}/score');
              }
            },
            child: const Text('Reopen & Score'),
          ),
        ],
      ),
    );
  }
}
