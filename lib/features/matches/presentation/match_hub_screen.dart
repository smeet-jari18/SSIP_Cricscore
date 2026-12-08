import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';

class MatchHubScreen extends ConsumerWidget {
  final String matchId;

  const MatchHubScreen({
    super.key,
    required this.matchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matchAsync = ref.watch(matchProvider(matchId));
    final currentUser = ref.watch(authStateProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Match Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Share match link copied!')),
              );
            },
          ),
        ],
      ),
      body: matchAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading match: $e')),
        data: (match) {
          final isScorer = currentUser != null && currentUser.uid == match.scorerUid;
          final isOwner = currentUser != null && currentUser.uid == match.ownerUid;
          final summary = match.currentSummary;
          final scoreText = summary != null ? '${summary.score}/${summary.wickets}' : '0/0';
          final oversText = summary != null ? '(${summary.overs} ov)' : '(0.0 ov)';

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Match Banner
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: isDark ? AppGradients.pitchDark : AppGradients.hero,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _StatusBadge(status: match.status),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    '${match.matchType} · ${match.overs} Ov · ${match.ballType}',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    textAlign: TextAlign.end,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Teams and Scores
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        match.teamAName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        match.battingFirstTeamId == match.teamAId ? '$scoreText $oversText' : '',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8),
                                  child: Text(
                                    'VS',
                                    style: TextStyle(
                                      color: Colors.white54,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        match.teamBName,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.end,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        match.battingFirstTeamId == match.teamBId ? '$scoreText $oversText' : '',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        textAlign: TextAlign.end,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (match.isCompleted && match.result != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.emoji_events, size: 16, color: AppColors.warning),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          match.result!,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                          textAlign: TextAlign.center,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (match.toss != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  '${match.toss!.winnerId == match.teamAId ? match.teamAName : match.teamBName} chose to ${match.toss!.electedTo} first · ${match.groundName}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Match Info Card
                      Container(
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
                            _InfoRow(
                              icon: Icons.location_on_outlined,
                              label: 'Venue',
                              value: match.groundName,
                            ),
                            const Divider(height: 20),
                            _InfoRow(
                              icon: Icons.calendar_today_outlined,
                              label: 'Date',
                              value: '${match.scheduledAt.day}/${match.scheduledAt.month}/${match.scheduledAt.year}',
                            ),
                            const Divider(height: 20),
                            _InfoRow(
                              icon: Icons.edit_note,
                              label: 'Official Scorer',
                              value: isScorer ? 'You (Scorer)' : 'Match Scorer',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Squads Accordion / Display
                      const Text(
                        'Match Squads',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),

                      _SquadCard(
                        teamName: match.teamAName,
                        teamId: match.teamAId,
                        squadIds: match.squads?.teamA ?? [],
                        isDark: isDark,
                      ),
                      const SizedBox(height: 12),

                      _SquadCard(
                        teamName: match.teamBName,
                        teamId: match.teamBId,
                        squadIds: match.squads?.teamB ?? [],
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Action Bar
              SafeArea(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    border: Border(
                      top: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => context.push('/matches/$matchId/scorecard'),
                          icon: const Icon(Icons.table_chart_outlined),
                          label: const Text('Scorecard'),
                        ),
                      ),
                      if (match.isCompleted) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => context.push('/matches/$matchId/result'),
                            icon: const Icon(Icons.emoji_events),
                            label: const Text('Match Result'),
                          ),
                        ),
                      ] else if (isScorer || isOwner) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => context.push('/matches/$matchId/score'),
                            icon: const Icon(Icons.sports_cricket),
                            label: Text(
                              match.status == 'live' ? 'Resume Scoring' : 'Start Scoring',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg = Colors.grey;
    if (status == 'live') bg = AppColors.destructive;
    if (status == 'scheduled') bg = AppColors.info;
    if (status == 'completed') bg = AppColors.success;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        status.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontSize: 13)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _SquadCard extends ConsumerWidget {
  final String teamName;
  final String teamId;
  final List<String> squadIds;
  final bool isDark;

  const _SquadCard({
    required this.teamName,
    required this.teamId,
    required this.squadIds,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playersAsync = ref.watch(teamPlayersProvider(teamId));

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                teamName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(
                '${squadIds.length} players',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          playersAsync.when(
            loading: () => const SizedBox(height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            error: (e, st) => const SizedBox.shrink(),
            data: (allPlayers) {
              final squad = allPlayers.where((p) => squadIds.contains(p.uid)).toList();
              if (squad.isEmpty) {
                return Text(
                  'Squad not announced yet',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                  ),
                );
              }
              return Wrap(
                spacing: 8,
                runSpacing: 6,
                children: squad.map((p) {
                  return Chip(
                    label: Text(p.name, style: const TextStyle(fontSize: 12)),
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
