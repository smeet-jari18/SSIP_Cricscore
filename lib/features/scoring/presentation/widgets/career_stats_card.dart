import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/data/career_stats_service.dart';

class CareerStatsCard extends StatelessWidget {
  final AsyncValue<CareerStats> statsAsync;
  final VoidCallback onRetry;
  final String title;

  const CareerStatsCard({
    super.key,
    required this.statsAsync,
    required this.onRetry,
    this.title = 'Career Statistics',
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
                    const Icon(Icons.leaderboard_outlined,
                        size: 20, color: AppColors.lightPrimary),
                    const SizedBox(width: 8),
                    Text(
                      title,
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
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            statsAsync.when(
              loading: () => _buildSkeleton(isDark),
              error: (err, _) => _buildErrorState(isDark),
              data: (stats) {
                if (!stats.hasPlayed) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'No match stats recorded yet.',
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
                return _buildStatsGrid(context, stats, isDark);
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
            _skeletonBox(isDark),
            const SizedBox(width: 12),
            _skeletonBox(isDark),
            const SizedBox(width: 12),
            _skeletonBox(isDark),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _skeletonBox(isDark),
            const SizedBox(width: 12),
            _skeletonBox(isDark),
            const SizedBox(width: 12),
            _skeletonBox(isDark),
          ],
        ),
      ],
    );
  }

  Widget _skeletonBox(bool isDark) {
    return Expanded(
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Widget _buildErrorState(bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            _statItem('Matches', '—', isDark),
            _statItem('Innings', '—', isDark),
            _statItem('Runs', '—', isDark),
            _statItem('Highest', '—', isDark),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _statItem('Average', '—', isDark),
            _statItem('SR', '—', isDark),
            _statItem('50s / 100s', '—', isDark),
            _statItem('Wickets', '—', isDark),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _statItem('Best Bowl', '—', isDark),
            _statItem('Economy', '—', isDark),
            _statItem('Catches', '—', isDark),
            _statItem('Dismissals', '—', isDark),
          ],
        ),
      ],
    );
  }

  Widget _buildStatsGrid(
      BuildContext context, CareerStats stats, bool isDark) {
    final highestStr = stats.highestScore > 0
        ? '${stats.highestScore}${stats.highestScoreNotOut ? '*' : ''}'
        : '-';

    return Column(
      children: [
        // Batting Row 1
        Row(
          children: [
            _statItem('Matches', stats.matches.toString(), isDark),
            _statItem('Innings', stats.innings.toString(), isDark),
            _statItem('Runs', stats.runs.toString(), isDark),
            _statItem('Highest', highestStr, isDark),
          ],
        ),
        const Divider(height: 20),
        // Batting Row 2
        Row(
          children: [
            _statItem('Average', stats.innings > 0 ? stats.average.toStringAsFixed(1) : '-', isDark),
            _statItem('SR', stats.balls > 0 ? stats.strikeRate.toStringAsFixed(1) : '-', isDark),
            _statItem('50s / 100s', '${stats.fifties} / ${stats.hundreds}', isDark),
            _statItem('4s / 6s', '${stats.fours} / ${stats.sixes}', isDark),
          ],
        ),
        const Divider(height: 20),
        // Bowling & Fielding Row
        Row(
          children: [
            _statItem('Wickets', stats.wickets.toString(), isDark),
            _statItem('Best Bowl', stats.bestBowling, isDark),
            _statItem('Economy', stats.oversBalls > 0 ? stats.economy.toStringAsFixed(2) : '-', isDark),
            _statItem('Catches', stats.catches.toString(), isDark),
          ],
        ),
      ],
    );
  }

  Widget _statItem(String label, String value, bool isDark) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? AppColors.darkMutedForeground
                  : AppColors.lightMutedForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
