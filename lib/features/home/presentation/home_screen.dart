import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/theme/app_typography.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/widgets/match_card.dart';
import 'package:cricscore_flutter/features/matches/data/followed_matches_service.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _showNotificationCenter(BuildContext context, WidgetRef ref) {
    final notifications = ref.read(inAppNotificationsProvider);

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.notifications_active, color: AppColors.warning),
                      SizedBox(width: 8),
                      Text(
                        'Live Match Notifications',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  if (notifications.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        ref.read(inAppNotificationsProvider.notifier).clearAll();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Clear'),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (notifications.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 30),
                  child: Center(
                    child: Text(
                      'No new notifications for followed matches.',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: notifications.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final notif = notifications[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: notif.type == 'wicket'
                              ? AppColors.destructive.withValues(alpha: 0.2)
                              : AppColors.success.withValues(alpha: 0.2),
                          child: Icon(
                            notif.type == 'wicket' ? Icons.sports_cricket : Icons.emoji_events,
                            size: 18,
                            color: notif.type == 'wicket' ? AppColors.destructive : AppColors.success,
                          ),
                        ),
                        title: Text(notif.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        subtitle: Text(notif.message, style: const TextStyle(fontSize: 12)),
                        onTap: () {
                          Navigator.pop(ctx);
                          context.push('/matches/${notif.matchId}/viewer');
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authStateProvider).value;
    final userProfile = ref.watch(userProfileProvider).value;
    final liveMatchesAsync = ref.watch(liveMatchesProvider);
    final followedIdsAsync = ref.watch(followedMatchIdsProvider);
    final followedIds = followedIdsAsync.value ?? [];
    final notifications = ref.watch(inAppNotificationsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final displayName = userProfile?.name.isNotEmpty == true
        ? userProfile!.name
        : (authUser?.displayName ?? 'Cricketer');

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(
                color: AppColors.lightPrimary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.sports_cricket, color: Colors.white, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              'CricScore',
              style: AppTypography.textTheme(
                isDark ? Colors.white : AppColors.lightForeground,
                AppColors.lightMutedForeground,
              ).titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Live Alerts',
                onPressed: () => _showNotificationCenter(context, ref),
              ),
              if (notifications.isNotEmpty)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppColors.destructive,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 8, minHeight: 8),
                  ),
                ),
            ],
          ),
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
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: isDark ? AppGradients.pitchDark : AppGradients.pitchLight,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Welcome, $displayName! 🏏',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Start scoring local cricket matches or manage your teams.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.lightPrimary,
                          minimumSize: const Size(125, 38),
                        ),
                        onPressed: () => context.push('/create'),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('New Match'),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white70),
                          minimumSize: const Size(130, 38),
                        ),
                        onPressed: () => context.push('/tournaments'),
                        icon: const Icon(Icons.emoji_events_outlined, size: 18),
                        label: const Text('Tournaments'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Followed Live Matches Section
            if (followedIds.isNotEmpty) ...[
              liveMatchesAsync.when(
                data: (allLive) {
                  final followedLive = allLive.where((m) => followedIds.contains(m.id)).toList();
                  if (followedLive.isEmpty) return const SizedBox.shrink();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.star, size: 18, color: AppColors.warning),
                          SizedBox(width: 6),
                          Text(
                            'Followed Live Matches',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ...followedLive.map((match) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: MatchCard(
                              match: match,
                              onTap: () {
                                if (authUser != null && match.scorerUid == authUser.uid) {
                                  context.push('/matches/${match.id}/score');
                                } else {
                                  context.push('/matches/${match.id}/viewer');
                                }
                              },
                            ),
                          )),
                      const SizedBox(height: 16),
                    ],
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ],

            // Live Matches Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Live Matches',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                TextButton(
                  onPressed: () => context.go('/matches'),
                  child: const Text('View all'),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Live Matches List from Firestore
            liveMatchesAsync.when(
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text('Error loading live matches: $err'),
              ),
              data: (matches) {
                if (matches.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.sports_cricket_outlined,
                          size: 44,
                          color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No live matches right now',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Create a match to start live scoring ball by ball.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/create'),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Start Match'),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: matches.map((match) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: MatchCard(
                        match: match,
                        onTap: () {
                          if (authUser != null && match.scorerUid == authUser.uid) {
                            context.push('/matches/${match.id}/score');
                          } else {
                            context.push('/matches/${match.id}/viewer');
                          }
                        },
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
