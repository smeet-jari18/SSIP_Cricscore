import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/scoring/data/career_stats_service.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/career_stats_card.dart';

class PlayerProfileScreen extends ConsumerStatefulWidget {
  final String playerId;
  const PlayerProfileScreen({super.key, required this.playerId});

  @override
  ConsumerState<PlayerProfileScreen> createState() =>
      _PlayerProfileScreenState();
}

class _PlayerProfileScreenState extends ConsumerState<PlayerProfileScreen> {
  final List<Map<String, dynamic>> _matches = [];
  bool _loadingHistory = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  DocumentSnapshot? _lastDoc;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loadingHistory = true;
    });

    try {
      final service = ref.read(careerStatsServiceProvider);
      final history = await service.fetchPlayerMatchHistory(
        playerId: widget.playerId,
        uid: widget.playerId, // handles either uid or playerId
        limit: 10,
      );

      if (mounted) {
        setState(() {
          _matches.clear();
          _matches.addAll(history);
          _loadingHistory = false;
          _hasMore = history.length == 10;
          if (history.isNotEmpty) {
            _lastDoc = history.last['_doc'] as DocumentSnapshot?;
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loadingHistory = false;
        });
      }
    }
  }

  Future<void> _loadMoreHistory() async {
    if (_loadingMore || !_hasMore || _lastDoc == null) return;
    setState(() => _loadingMore = true);

    try {
      final service = ref.read(careerStatsServiceProvider);
      final more = await service.fetchPlayerMatchHistory(
        playerId: widget.playerId,
        uid: widget.playerId,
        limit: 10,
        startAfter: _lastDoc,
      );

      if (mounted) {
        setState(() {
          _matches.addAll(more);
          _loadingMore = false;
          _hasMore = more.length == 10;
          if (more.isNotEmpty) {
            _lastDoc = more.last['_doc'] as DocumentSnapshot?;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final statsAsync = ref.watch(playerCareerStatsProvider(widget.playerId));

    return FutureBuilder<Map<String, dynamic>?>(
      future: _loadPlayer(ref, widget.playerId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final player = snapshot.data ?? {};
        final name = player['name'] as String? ?? 'Player';
        final role = player['role'] as String? ?? 'All-rounder';
        final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // Hero header
              SliverToBoxAdapter(
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    MediaQuery.of(context).padding.top + 8,
                    16,
                    20,
                  ),
                  decoration: BoxDecoration(
                    gradient: isDark
                        ? AppGradients.pitchDark
                        : AppGradients.hero,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back,
                              color: Colors.white, size: 20),
                        ),
                        onPressed: () => context.pop(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 26,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    role,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Career Stats Card
              SliverToBoxAdapter(
                child: CareerStatsCard(
                  statsAsync: statsAsync,
                  onRetry: () =>
                      ref.invalidate(playerCareerStatsProvider(widget.playerId)),
                ),
              ),

              // Match History Section Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.history,
                              size: 18, color: AppColors.lightPrimary),
                          const SizedBox(width: 8),
                          Text(
                            'Match History',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ],
                      ),
                      if (_matches.isNotEmpty)
                        Text(
                          '${_matches.length} matches',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.darkMutedForeground
                                : AppColors.lightMutedForeground,
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // Match History List or Empty / Loading state
              if (_loadingHistory)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_matches.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No matches played yet.',
                        style: TextStyle(
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = _matches[index];
                      return _buildMatchHistoryItem(context, item, isDark);
                    },
                    childCount: _matches.length,
                  ),
                ),

              // Pagination Load More Button
              if (_hasMore && !_loadingHistory)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: OutlinedButton(
                      onPressed: _loadingMore ? null : _loadMoreHistory,
                      child: _loadingMore
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Load More Matches'),
                    ),
                  ),
                ),

              const SliverToBoxAdapter(
                child: SizedBox(height: 32),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMatchHistoryItem(
      BuildContext context, Map<String, dynamic> item, bool isDark) {
    final dateStr = item['match_date'] != null
        ? DateTime.tryParse(item['match_date'].toString())
        : null;
    final formattedDate =
        dateStr != null ? DateFormat('dd MMM yyyy').format(dateStr) : 'Match';
    final result = item['result'] as String? ?? 'tied';

    final Color resultColor = result == 'won'
        ? AppColors.success
        : result == 'lost'
            ? AppColors.destructive
            : AppColors.warning;

    // Batting summary
    final inningsBatted = (item['innings_batted'] as num?)?.toInt() ?? 0;
    final runs = (item['runs'] as num?)?.toInt() ?? 0;
    final balls = (item['balls'] as num?)?.toInt() ?? 0;
    final fours = (item['fours'] as num?)?.toInt() ?? 0;
    final sixes = (item['sixes'] as num?)?.toInt() ?? 0;
    final notOut = item['not_out'] as bool? ?? false;
    final battingLine = inningsBatted > 0
        ? '$runs${notOut ? '*' : ''} ($balls) • ${fours}x4, ${sixes}x6'
        : 'DNB';

    // Bowling summary
    final bMap = item['bowling'] as Map<String, dynamic>?;
    final oversBalls = (bMap?['overs_balls'] as num?)?.toInt() ?? 0;
    final wickets = (bMap?['wickets'] as num?)?.toInt() ?? 0;
    final runsConceded = (bMap?['runs_conceded'] as num?)?.toInt() ?? 0;
    final completedOvers = oversBalls ~/ 6;
    final remBalls = oversBalls % 6;
    final oversStr = '$completedOvers.$remBalls ov';
    final bowlingLine = oversBalls > 0
        ? '$wickets/$runsConceded ($oversStr)'
        : 'DNBowl';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedDate,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.darkMutedForeground
                        : AppColors.lightMutedForeground,
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: resultColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    result.toUpperCase(),
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: resultColor,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Batting',
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        battingLine,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Bowling',
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        bowlingLine,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<Map<String, dynamic>?> _loadPlayer(
      WidgetRef ref, String id) async {
    final authRepo = ref.read(authRepositoryProvider);
    final profile = await authRepo.fetchUserProfile(id);
    if (profile != null) {
      return {
        'name': profile.name,
        'role': profile.role,
        'avatarUrl': profile.avatarUrl,
      };
    }
    return {'name': 'Player', 'role': 'All-rounder'};
  }
}
