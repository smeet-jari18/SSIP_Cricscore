import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/widgets/match_card.dart';
import 'package:cricscore_flutter/features/scoring/presentation/leaderboards_screen.dart';

class MatchesScreen extends ConsumerStatefulWidget {
  const MatchesScreen({super.key});

  @override
  ConsumerState<MatchesScreen> createState() => _MatchesScreenState();
}

class _MatchesScreenState extends ConsumerState<MatchesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveAsync = ref.watch(liveMatchesProvider);
    final upcomingAsync = ref.watch(upcomingMatchesProvider);
    final completedAsync = ref.watch(completedMatchesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matches'),
        actions: [
          IconButton(
            icon: const Icon(Icons.emoji_events_outlined),
            tooltip: 'Tournaments',
            onPressed: () => context.push('/tournaments'),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Create Match',
            onPressed: () => context.push('/create'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Live'),
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
            Tab(text: 'Leaderboards'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _MatchList(
            matchesAsync: liveAsync,
            emptyTitle: 'No Live Matches',
            emptySubtitle: 'There are no ongoing cricket matches right now.',
            emptyActionText: 'Start a Match',
            onAction: () => context.push('/create'),
          ),
          _MatchList(
            matchesAsync: upcomingAsync,
            emptyTitle: 'No Upcoming Matches',
            emptySubtitle: 'Schedule your next weekend or tournament game.',
            emptyActionText: 'Schedule Match',
            onAction: () => context.push('/create'),
          ),
          _MatchList(
            matchesAsync: completedAsync,
            emptyTitle: 'No Completed Matches',
            emptySubtitle: 'Completed games and match scorecards will appear here.',
            emptyActionText: 'Start New Match',
            onAction: () => context.push('/create'),
          ),
          const LeaderboardsScreen(embedded: true),
        ],
      ),
    );
  }
}

class _MatchList extends ConsumerWidget {
  final AsyncValue<List<CricketMatch>> matchesAsync;
  final String emptyTitle;
  final String emptySubtitle;
  final String emptyActionText;
  final VoidCallback onAction;

  const _MatchList({
    required this.matchesAsync,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.emptyActionText,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUser = ref.watch(authStateProvider).value;

    return matchesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: AppColors.destructive),
              const SizedBox(height: 12),
              const Text('Failed to load matches', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(e.toString(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
      data: (matches) {
        if (matches.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    child: Icon(
                      Icons.sports_cricket_outlined,
                      size: 48,
                      color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    emptyTitle,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    emptySubtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: onAction,
                    icon: const Icon(Icons.add),
                    label: Text(emptyActionText),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: matches.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final match = matches[index];
            return MatchCard(
              match: match,
              onTap: () {
                if (match.isLive) {
                  if (currentUser != null && match.scorerUid == currentUser.uid) {
                    context.push('/matches/${match.id}/score');
                  } else {
                    context.push('/matches/${match.id}/viewer');
                  }
                } else {
                  context.push('/matches/${match.id}/hub');
                }
              },
            );
          },
        );
      },
    );
  }
}
