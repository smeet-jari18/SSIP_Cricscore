import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/data/leaderboard_service.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';

final leaderboardProvider = FutureProvider.autoDispose.family<
    List<LeaderboardEntry>,
    ({
      LeaderboardCategory category,
      LeaderboardTimeFilter timeFilter,
      String? teamId,
    })>((ref, arg) async {
  final service = ref.watch(leaderboardServiceProvider);
  return service.fetchLeaderboard(
    category: arg.category,
    timeFilter: arg.timeFilter,
    teamId: arg.teamId,
  );
});

class LeaderboardsScreen extends ConsumerStatefulWidget {
  final bool embedded;

  const LeaderboardsScreen({
    super.key,
    this.embedded = false,
  });

  @override
  ConsumerState<LeaderboardsScreen> createState() => _LeaderboardsScreenState();
}

class _LeaderboardsScreenState extends ConsumerState<LeaderboardsScreen> {
  LeaderboardCategory _selectedCategory = LeaderboardCategory.mostRuns;
  LeaderboardTimeFilter _selectedTimeFilter = LeaderboardTimeFilter.allTime;
  String? _selectedTeamId;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teamsAsync = ref.watch(allTeamsProvider);

    final leaderboardAsync = ref.watch(
      leaderboardProvider((
        category: _selectedCategory,
        timeFilter: _selectedTimeFilter,
        teamId: _selectedTeamId,
      )),
    );

    final content = Column(
      children: [
        _buildCategorySelector(isDark),
        _buildFilterBar(context, teamsAsync, isDark),
        _buildRecordTypeBanner(isDark),
        Expanded(
          child: leaderboardAsync.when(
            loading: () => _buildSkeletonList(isDark),
            error: (err, _) => _buildErrorState(isDark),
            data: (entries) {
              if (entries.isEmpty) {
                return _buildEmptyState(isDark);
              }
              return _buildLeaderboardList(entries, isDark);
            },
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboards'),
      ),
      body: content,
    );
  }

  Widget _buildCategorySelector(bool isDark) {
    final categories = [
      (LeaderboardCategory.mostRuns, 'Most Runs', Icons.sports_cricket),
      (LeaderboardCategory.mostWickets, 'Most Wickets', Icons.sports_baseball),
      (LeaderboardCategory.highestScore, 'Highest Score', Icons.stars),
      (LeaderboardCategory.bestStrikeRate, 'Best SR (Min 20)', Icons.speed),
      (LeaderboardCategory.bestEconomy, 'Best Econ (Min 2 Ov)', Icons.shield_outlined),
    ];

    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final item = categories[index];
          final isSelected = item.$1 == _selectedCategory;
          return ChoiceChip(
            showCheckmark: false,
            avatar: Icon(
              item.$3,
              size: 16,
              color: isSelected
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground),
            ),
            label: Text(item.$2),
            selected: isSelected,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected
                  ? (isDark ? Colors.black : Colors.white)
                  : (isDark ? AppColors.darkForeground : AppColors.lightForeground),
            ),
            selectedColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            backgroundColor: isDark ? AppColors.darkCard : AppColors.lightSecondary,
            onSelected: (selected) {
              if (selected) {
                setState(() => _selectedCategory = item.$1);
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildFilterBar(
    BuildContext context,
    AsyncValue<dynamic> teamsAsync,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          // Time filter dropdown
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<LeaderboardTimeFilter>(
                value: _selectedTimeFilter,
                isDense: true,
                dropdownColor: isDark ? AppColors.darkCard : AppColors.lightCard,
                icon: const Icon(Icons.arrow_drop_down, size: 20),
                items: const [
                  DropdownMenuItem(
                    value: LeaderboardTimeFilter.allTime,
                    child: Text('All Time', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: LeaderboardTimeFilter.thisMonth,
                    child: Text('This Month', style: TextStyle(fontSize: 12)),
                  ),
                  DropdownMenuItem(
                    value: LeaderboardTimeFilter.thisYear,
                    child: Text('This Year', style: TextStyle(fontSize: 12)),
                  ),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedTimeFilter = val);
                  }
                },
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Team filter
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: teamsAsync.when(
                  loading: () => const Text('Loading teams...', style: TextStyle(fontSize: 12)),
                  error: (_, _) => const Text('All Teams', style: TextStyle(fontSize: 12)),
                  data: (teams) {
                    final validTeamExists = teams.any((t) => t.id == _selectedTeamId);
                    final effectiveValue = validTeamExists ? _selectedTeamId : null;

                    return DropdownButton<String?>(
                      value: effectiveValue,
                      isDense: true,
                      isExpanded: true,
                      dropdownColor: isDark ? AppColors.darkCard : AppColors.lightCard,
                      icon: const Icon(Icons.arrow_drop_down, size: 20),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            'All Teams',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ...teams.map<DropdownMenuItem<String?>>((team) {
                          return DropdownMenuItem<String?>(
                            value: team.id,
                            child: Text(
                              team.name,
                              style: const TextStyle(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }),
                      ],
                      onChanged: (val) {
                        setState(() => _selectedTeamId = val);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordTypeBanner(bool isDark) {
    final isCareer = _selectedCategory == LeaderboardCategory.mostRuns ||
        _selectedCategory == LeaderboardCategory.mostWickets;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isCareer
            ? (isDark ? const Color(0xFF132A1C) : const Color(0xFFE8F5E9))
            : (isDark ? const Color(0xFF1E2638) : const Color(0xFFEFF6FF)),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isCareer
              ? (isDark ? AppColors.darkPrimary.withValues(alpha: 0.3) : AppColors.lightPrimary.withValues(alpha: 0.2))
              : (isDark ? AppColors.info.withValues(alpha: 0.3) : AppColors.info.withValues(alpha: 0.2)),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isCareer ? Icons.military_tech_outlined : Icons.flash_on_outlined,
            size: 16,
            color: isCareer
                ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                : AppColors.info,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isCareer
                  ? 'Showing Career Totals (${_selectedTimeFilter == LeaderboardTimeFilter.allTime ? 'All-Time Aggregates' : 'Filtered Period'})'
                  : 'Showing Single Match Records (${_selectedCategory == LeaderboardCategory.bestStrikeRate ? 'Min 20 balls faced' : _selectedCategory == LeaderboardCategory.bestEconomy ? 'Min 2 overs bowled' : 'Top innings'})',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isCareer
                    ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                    : AppColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaderboardList(List<LeaderboardEntry> entries, bool isDark) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(leaderboardProvider);
      },
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        itemCount: entries.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final entry = entries[index];
          return _buildEntryCard(context, entry, isDark);
        },
      ),
    );
  }

  Widget _buildEntryCard(BuildContext context, LeaderboardEntry entry, bool isDark) {
    Color? rankBadgeBg;
    Color? rankBadgeFg;

    if (entry.rank == 1) {
      rankBadgeBg = const Color(0xFFFFD700);
      rankBadgeFg = const Color(0xFF5B4500);
    } else if (entry.rank == 2) {
      rankBadgeBg = const Color(0xFFC0C0C0);
      rankBadgeFg = const Color(0xFF3C3C3C);
    } else if (entry.rank == 3) {
      rankBadgeBg = const Color(0xFFCD7F32);
      rankBadgeFg = Colors.white;
    } else {
      rankBadgeBg = isDark ? AppColors.darkSecondary : AppColors.lightSecondary;
      rankBadgeFg = isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground;
    }

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: entry.rank <= 3
              ? (rankBadgeBg.withValues(alpha: 0.5))
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // If valid player id or uid, navigate to player profile
          context.push('/players/${entry.playerId}');
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              // Rank badge
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: rankBadgeBg,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${entry.rank}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: rankBadgeFg,
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // Player details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.playerName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.subValue,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkMutedForeground
                            : AppColors.lightMutedForeground,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 12),

              // Main metric value
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  entry.mainValue,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.leaderboard_outlined,
              size: 48,
              color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
            ),
            const SizedBox(height: 12),
            Text(
              'No leaderboard entries found',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Complete matches with scoring to populate stats.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              '—',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Failed to load leaderboards. Composite index might be building.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => ref.invalidate(leaderboardProvider),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkeletonList(bool isDark) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: 8,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, _) {
        return Container(
          height: 60,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 12,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 80,
                      height: 10,
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 60,
                height: 24,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
