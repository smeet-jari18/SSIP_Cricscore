import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/teams/data/team_stats_service.dart';

class TeamStatsCard extends StatelessWidget {
  final AsyncValue<TeamStats> statsAsync;
  final VoidCallback onRetry;

  const TeamStatsCard({
    super.key,
    required this.statsAsync,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.analytics_outlined,
                        size: 20, color: AppColors.lightPrimary),
                    const SizedBox(width: 8),
                    Text(
                      'Team Performance & Records',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ],
                ),
                if (statsAsync.hasError)
                  TextButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 14),
                    label: const Text('Retry', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            statsAsync.when(
              loading: () => _buildSkeleton(isDark),
              error: (err, _) => _buildErrorState(isDark),
              data: (stats) {
                if (!stats.hasPlayed) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No completed matches for this team yet.',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  );
                }
                return _buildContent(stats, isDark);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeleton(bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            _skeleton(isDark),
            const SizedBox(width: 8),
            _skeleton(isDark),
            const SizedBox(width: 8),
            _skeleton(isDark),
            const SizedBox(width: 8),
            _skeleton(isDark),
          ],
        ),
      ],
    );
  }

  Widget _skeleton(bool isDark) {
    return Expanded(
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  Widget _buildErrorState(bool isDark) {
    return Row(
      children: [
        _stat('Matches', '—', isDark),
        _stat('Wins', '—', isDark),
        _stat('Losses', '—', isDark),
        _stat('Win %', '—', isDark),
      ],
    );
  }

  Widget _buildContent(TeamStats stats, bool isDark) {
    return Column(
      children: [
        // Match record row
        Row(
          children: [
            _stat('Matches', stats.matches.toString(), isDark),
            _stat('Wins', stats.wins.toString(), isDark),
            _stat('Losses', stats.losses.toString(), isDark),
            _stat('Ties', stats.ties.toString(), isDark),
            _stat('Win %', '${stats.winPercentage}%', isDark),
          ],
        ),
        const Divider(height: 20),
        // High / Low score row
        Row(
          children: [
            _stat('Highest Total', stats.highestTotal > 0 ? stats.highestTotal.toString() : '-', isDark),
            _stat('Lowest Total', stats.lowestTotal > 0 ? stats.lowestTotal.toString() : '-', isDark),
          ],
        ),
        const Divider(height: 20),
        // Top performers row
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top Run Scorer',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkMutedForeground
                          : AppColors.lightMutedForeground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stats.topRunScorerName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    stats.topRunScorerRuns > 0 ? '${stats.topRunScorerRuns} runs' : '-',
                    style: const TextStyle(fontSize: 12, color: AppColors.lightPrimary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Top Wicket Taker',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? AppColors.darkMutedForeground
                          : AppColors.lightMutedForeground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    stats.topWicketTakerName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    stats.topWicketTakerWickets > 0 ? '${stats.topWicketTakerWickets} wkts' : '-',
                    style: const TextStyle(fontSize: 12, color: AppColors.lightPrimary, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stat(String label, String value, bool isDark) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? AppColors.darkMutedForeground
                  : AppColors.lightMutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
