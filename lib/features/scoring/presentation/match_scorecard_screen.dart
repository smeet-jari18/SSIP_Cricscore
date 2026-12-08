import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/scoring/engine/match_result_calculator.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/ball_pill.dart';

final matchBallsStreamProvider =
    StreamProvider.family<List<BallEvent>, String>((ref, matchId) {
  return FirebaseFirestore.instance
      .collection('matches')
      .doc(matchId)
      .collection('balls')
      .orderBy('seq')
      .snapshots()
      .map((snap) => snap.docs.map((d) => BallEvent.fromMap(d.data())).toList());
});

class MatchScorecardScreen extends ConsumerStatefulWidget {
  final String matchId;

  const MatchScorecardScreen({
    super.key,
    required this.matchId,
  });

  @override
  ConsumerState<MatchScorecardScreen> createState() =>
      _MatchScorecardScreenState();
}

class _MatchScorecardScreenState extends ConsumerState<MatchScorecardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matchAsync = ref.watch(matchProvider(widget.matchId));
    final ballsAsync = ref.watch(matchBallsStreamProvider(widget.matchId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Match Scorecard'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Scorecard'),
            Tab(text: 'Ball by Ball'),
          ],
        ),
      ),
      body: matchAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading match: $e')),
        data: (match) {
          final currentUser = ref.watch(authStateProvider).value;
          ref.read(matchRepositoryProvider).ensureMatchMetadata(match, currentUser?.uid);

          final teamAPlayersAsync = ref.watch(teamPlayersProvider(match.teamAId));
          final teamBPlayersAsync = ref.watch(teamPlayersProvider(match.teamBId));

          final Map<String, String> playerNames = {};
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
          if (match.players != null) {
            for (final entry in match.players!.entries) {
              final n = entry.value['name']?.toString();
              if (n != null && n.trim().isNotEmpty) {
                playerNames[entry.key] = n.trim();
              }
            }
          }

          return ballsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error loading balls: $e')),
            data: (balls) {
              return TabBarView(
                controller: _tabController,
                children: [
                  _ScorecardTab(
                    match: match,
                    balls: balls,
                    playerNames: playerNames,
                  ),
                  _CommentaryTab(
                    match: match,
                    balls: balls,
                    playerNames: playerNames,
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ScorecardTab extends StatefulWidget {
  final CricketMatch match;
  final List<BallEvent> balls;
  final Map<String, String> playerNames;

  const _ScorecardTab({
    required this.match,
    required this.balls,
    required this.playerNames,
  });

  @override
  State<_ScorecardTab> createState() => _ScorecardTabState();
}

class _ScorecardTabState extends State<_ScorecardTab> {
  int _selectedInnings = 1;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final squadACount = widget.match.squads?.teamA.length ?? 11;
    final maxWickets = (squadACount > 1 ? squadACount : 11) - 1;

    final battingFirstId = widget.match.battingFirstTeamId ?? widget.match.teamAId;
    final bowlingFirstId = battingFirstId == widget.match.teamAId ? widget.match.teamBId : widget.match.teamAId;

    final battingFirstName = battingFirstId == widget.match.teamAId ? widget.match.teamAName : widget.match.teamBName;
    final bowlingFirstName = bowlingFirstId == widget.match.teamAId ? widget.match.teamAName : widget.match.teamBName;

    final baseInitial = ScoringEngine.createInitialState(
      matchId: widget.match.id,
      inningsNo: 1,
      battingTeamId: battingFirstId,
      bowlingTeamId: bowlingFirstId,
      battingTeamName: battingFirstName,
      bowlingTeamName: bowlingFirstName,
      strikerId: (widget.match.squads?.teamA.isNotEmpty ?? false) ? widget.match.squads!.teamA[0] : 'batter_1',
      nonStrikerId: (widget.match.squads?.teamA.length ?? 0) > 1 ? widget.match.squads!.teamA[1] : 'batter_2',
      bowlerId: (widget.match.squads?.teamB.isNotEmpty ?? false) ? widget.match.squads!.teamB[0] : 'bowler_1',
      maxOvers: widget.match.overs,
      maxWickets: maxWickets,
    );

    final foldedState = ScoringEngine.fold(
      initialState: baseInitial,
      balls: widget.balls,
    );

    final hasSecondInnings = foldedState.inningsNo == 2 || foldedState.firstInningsRecord != null;
    final activeInningsNo = hasSecondInnings ? _selectedInnings : 1;

    final innings1Record = foldedState.firstInningsRecord;
    final isViewingInnings1 = activeInningsNo == 1;

    final currentBattingTeamId = isViewingInnings1
        ? (innings1Record?.battingTeamId ?? foldedState.battingTeamId)
        : foldedState.battingTeamId;

    final battingTeamName = currentBattingTeamId == widget.match.teamAId
        ? widget.match.teamAName
        : widget.match.teamBName;

    final score = isViewingInnings1
        ? (innings1Record?.totalRuns ?? foldedState.totalRuns)
        : foldedState.totalRuns;

    final wickets = isViewingInnings1
        ? (innings1Record?.wickets ?? foldedState.wickets)
        : foldedState.wickets;

    final overs = isViewingInnings1
        ? (innings1Record?.oversDisplay ?? foldedState.oversDisplay)
        : foldedState.oversDisplay;

    final runRate = isViewingInnings1
        ? (innings1Record?.currentRunRate ?? foldedState.currentRunRate)
        : foldedState.currentRunRate;

    final battingStats = isViewingInnings1
        ? (innings1Record?.battingStats ?? foldedState.battingStats)
        : foldedState.battingStats;

    final bowlingStats = isViewingInnings1
        ? (innings1Record?.bowlingStats ?? foldedState.bowlingStats)
        : foldedState.bowlingStats;

    final fallOfWickets = isViewingInnings1
        ? (innings1Record?.fallOfWickets ?? foldedState.fallOfWickets)
        : foldedState.fallOfWickets;

    final extras = isViewingInnings1
        ? (innings1Record?.extras ?? foldedState.extras)
        : foldedState.extras;

    final displayResult = (widget.match.result != null && !MatchResultCalculator.isGenericSummary(widget.match.result))
        ? widget.match.result!
        : (foldedState.matchResult ?? widget.match.result);

    final battingTeamId = isViewingInnings1
        ? (widget.match.battingFirstTeamId ?? widget.match.teamAId)
        : (widget.match.battingFirstTeamId == widget.match.teamAId
            ? widget.match.teamBId
            : widget.match.teamAId);
    final activeSquadIds = battingTeamId == widget.match.teamAId
        ? (widget.match.squads?.teamA ?? const <String>[])
        : (widget.match.squads?.teamB ?? const <String>[]);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dedicated Result Banner at the top of the scorecard
          if (displayResult != null && displayResult.trim().isNotEmpty) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1B2E1E) : const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isDark ? const Color(0xFF2E7D32) : const Color(0xFFA5D6A7),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events, color: Color(0xFFF59E0B), size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      displayResult,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: isDark ? Colors.white : const Color(0xFF1B5E20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // If both innings exist, show selector segment
          if (hasSecondInnings) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedInnings = 1),
                      borderRadius: const BorderRadius.horizontal(left: Radius.circular(12)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedInnings == 1
                              ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                              : Colors.transparent,
                          borderRadius: const BorderRadius.horizontal(left: Radius.circular(11)),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '1st Innings (${innings1Record?.totalRuns ?? foldedState.totalRuns}/${innings1Record?.wickets ?? foldedState.wickets})',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _selectedInnings == 1 ? Colors.white : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _selectedInnings = 2),
                      borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _selectedInnings == 2
                              ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                              : Colors.transparent,
                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(11)),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '2nd Innings (${foldedState.totalRuns}/${foldedState.wickets})',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: _selectedInnings == 2 ? Colors.white : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Header summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: isDark ? AppGradients.pitchDark : AppGradients.hero,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$battingTeamName — Innings $activeInningsNo',
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  '$score/$wickets ($overs / ${widget.match.overs} ov)',
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  'CRR: ${runRate.toStringAsFixed(2)}${foldedState.target != null ? ' · Target: ${foldedState.target}' : ''}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Batting Table
          const Text(
            'Batting',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildBattingCard(battingStats, extras, isDark, activeSquadIds),
          const SizedBox(height: 20),

          // Bowling Table
          const Text(
            'Bowling',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildBowlingCard(bowlingStats, isDark),
          const SizedBox(height: 20),

          // Fall of Wickets
          const Text(
            'Fall of Wickets',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          _buildFallOfWicketsCard(fallOfWickets, isDark),
        ],
      ),
    );
  }

  Widget _buildBattingCard(
    Map<String, BatterStats> battingStats,
    ExtrasSummary extras,
    bool isDark,
    List<String> squadPlayerIds,
  ) {
    if (battingStats.isEmpty && squadPlayerIds.isEmpty) {
      return const Text('No batting entries yet.');
    }

    // A batter batted if they faced balls, got out, or have an out/retired status (e.g. retired hurt)
    final battedList = battingStats.values
        .where((b) => b.balls > 0 || b.isOut || (b.howOut != null && b.howOut!.isNotEmpty))
        .toList();

    final battedIds = battedList.map((b) => b.playerId).toSet();

    // Determine who did not bat from active squad + any 0(0) not-out entries in battingStats
    final didNotBatNames = <String>[];
    for (final id in squadPlayerIds) {
      if (!battedIds.contains(id)) {
        didNotBatNames.add(
          widget.match.resolvePlayerName(id, fallbackRosterNames: widget.playerNames),
        );
      }
    }
    for (final b in battingStats.values) {
      if (!battedIds.contains(b.playerId) && !squadPlayerIds.contains(b.playerId)) {
        didNotBatNames.add(
          widget.match.resolvePlayerName(b.playerId, fallbackRosterNames: widget.playerNames),
        );
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Expanded(flex: 3, child: Text('Batter', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                _colHead('R'),
                _colHead('B'),
                _colHead('4s'),
                _colHead('6s'),
                _colHead('SR'),
              ],
            ),
          ),
          const Divider(height: 1),
          if (battedList.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Center(
                child: Text('Innings yet to begin', style: TextStyle(color: Colors.grey)),
              ),
            )
          else
            ...battedList.map((b) {
              final name = widget.match.resolvePlayerName(b.playerId, fallbackRosterNames: widget.playerNames);
              final String? dismissalStatus;
              if (b.howOut != null && b.howOut!.isNotEmpty) {
                dismissalStatus = b.howOut!;
              } else if (!b.isOut) {
                dismissalStatus = 'not out';
              } else {
                dismissalStatus = null;
              }

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          if (dismissalStatus != null)
                            Text(
                              dismissalStatus,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                        ],
                      ),
                    ),
                    _colVal('${b.runs}', isBold: true),
                    _colVal('${b.balls}'),
                    _colVal('${b.fours}'),
                    _colVal('${b.sixes}'),
                    _colVal(b.strikeRate.toStringAsFixed(1)),
                  ],
                ),
              );
            }),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Extras', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${extras.total} (wd ${extras.wides}, nb ${extras.noBalls}, b ${extras.byes}, lb ${extras.legByes})',
                    textAlign: TextAlign.end,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
          if (didNotBatNames.isNotEmpty) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Did not bat: ',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  Expanded(
                    child: Text(
                      didNotBatNames.join(', '),
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBowlingCard(Map<String, BowlerStats> bowlingStats, bool isDark) {
    if (bowlingStats.isEmpty) {
      return const Text('No bowling figures yet.');
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                const Expanded(flex: 3, child: Text('Bowler', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                _colHead('O'),
                _colHead('M'),
                _colHead('R'),
                _colHead('W'),
                _colHead('Econ'),
              ],
            ),
          ),
          const Divider(height: 1),
          ...bowlingStats.values.map((b) {
            final name = widget.match.resolvePlayerName(b.playerId, fallbackRosterNames: widget.playerNames);
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  _colVal('${b.oversDisplay}'),
                  _colVal('${b.maidens}'),
                  _colVal('${b.runsConceded}'),
                  _colVal('${b.wickets}', isBold: true),
                  _colVal(b.economy.toStringAsFixed(1)),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFallOfWicketsCard(List<FallOfWicket> fallOfWickets, bool isDark) {
    if (fallOfWickets.isEmpty) {
      return const Text('No wickets fallen yet.');
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: fallOfWickets.map((f) {
          final pName = widget.match.resolvePlayerName(f.playerOutId, fallbackRosterNames: widget.playerNames);
          return Text(
            '${f.score}/${f.wicketNumber} ($pName, ${f.overs} ov)',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          );
        }).toList(),
      ),
    );
  }

  Widget _colHead(String title) {
    return SizedBox(
      width: 36,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
    );
  }

  Widget _colVal(String val, {bool isBold = false}) {
    return SizedBox(
      width: 36,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          val,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _CommentaryTab extends StatefulWidget {
  final CricketMatch match;
  final List<BallEvent> balls;
  final Map<String, String> playerNames;

  const _CommentaryTab({
    required this.match,
    required this.balls,
    required this.playerNames,
  });

  @override
  State<_CommentaryTab> createState() => _CommentaryTabState();
}

class _CommentaryTabState extends State<_CommentaryTab> {
  int _visibleLimit = 20;

  @override
  Widget build(BuildContext context) {
    final deliveries = widget.balls.where((b) => b.eventType == 'ball').toList();
    if (deliveries.isEmpty) {
      return const Center(child: Text('No balls recorded yet.'));
    }

    // Show reverse-chronological order (newest ball first)
    final reversedBalls = deliveries.reversed.toList();
    final displayedBalls = reversedBalls.take(_visibleLimit).toList();
    final hasMore = reversedBalls.length > _visibleLimit;

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: displayedBalls.length + (hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 16),
      itemBuilder: (context, index) {
        if (index == displayedBalls.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(() {
                    _visibleLimit += 20;
                  });
                },
                icon: const Icon(Icons.arrow_downward, size: 16),
                label: Text('Load earlier balls (${reversedBalls.length - _visibleLimit} remaining)'),
              ),
            ),
          );
        }

        final b = displayedBalls[index];
        final striker = widget.match.resolvePlayerName(b.strikerId, fallbackRosterNames: widget.playerNames);
        final bowler = widget.match.resolvePlayerName(b.bowlerId, fallbackRosterNames: widget.playerNames);

        String description = '$bowler to $striker, ';
        if (b.isWicket) {
          description += 'OUT! ${b.wicket?.type.name.toUpperCase()}';
        } else if (b.extraType == ExtraType.wide) {
          description += 'WIDE (${b.extraRuns} run${b.extraRuns > 1 ? 's' : ''})';
        } else if (b.extraType == ExtraType.noBall) {
          description += 'NO BALL (+${b.runsBat} off bat)';
        } else if (b.runsBat == 4) {
          description += 'FOUR runs to the fence!';
        } else if (b.runsBat == 6) {
          description += 'SIX runs over the boundary!';
        } else if (b.runsBat == 0) {
          description += 'no run.';
        } else {
          description += '${b.runsBat} run${b.runsBat > 1 ? 's' : ''}.';
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BallPill(ball: b),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Inn ${b.inningsNo} · Over ${b.overNo}.${b.ballNo}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 13),
                  ),
                  if (b.commentary != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        '“${b.commentary}”',
                        style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 12, color: Colors.grey),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
