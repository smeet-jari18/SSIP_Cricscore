import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/services/device_service.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/matches/data/followed_matches_service.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/ball_pill.dart';

class LiveViewerScreen extends ConsumerStatefulWidget {
  final String matchId;

  const LiveViewerScreen({
    super.key,
    required this.matchId,
  });

  @override
  ConsumerState<LiveViewerScreen> createState() => _LiveViewerScreenState();
}

class _LiveViewerScreenState extends ConsumerState<LiveViewerScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _pulseController;
  Timer? _tickerTimer;
  DateTime _lastDataTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _tickerTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pulseController.dispose();
    _tickerTimer?.cancel();
    super.dispose();
  }

  String _formatUpdatedAgo() {
    final diff = DateTime.now().difference(_lastDataTime).inSeconds;
    if (diff < 2) return 'Updated just now';
    if (diff < 60) return 'Updated ${diff}s ago';
    final mins = diff ~/ 60;
    return 'Updated ${mins}m ago';
  }

  void _shareMatch(CricketMatch match) {
    final summary = match.currentSummary;
    final scoreStr = summary != null ? '${summary.score}/${summary.wickets} (${summary.overs} ov)' : '0/0';
    final shareText = '${match.teamAName} vs ${match.teamBName} • $scoreStr\nWatch live: cricscore://match/${match.id}';

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Share Match',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 140,
              height: 140,
              child: QrImageView(
                data: 'cricscore://match/${match.id}',
                version: QrVersions.auto,
                size: 140.0,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'cricscore://match/${match.id}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Share.share(shareText, subject: 'Live Cricket Score');
                },
                icon: const Icon(Icons.share),
                label: const Text('Share Link'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matchAsync = ref.watch(matchProvider(widget.matchId));
    final onlineAsync = ref.watch(isOnlineProvider);
    final isOnline = onlineAsync.value ?? true;
    final currentUser = ref.watch(authStateProvider).value;
    final isFollowingAsync = ref.watch(isFollowingMatchProvider(widget.matchId));
    final isFollowing = isFollowingAsync.value ?? false;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return matchAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
          ),
          title: const Text('Live Match'),
        ),
        body: Center(child: Text('Error loading match: $e')),
      ),
      data: (match) {
        _lastDataTime = DateTime.now();

        // Feed to in-app notification tracker
        ref.read(inAppNotificationsProvider.notifier).processMatchUpdate(match);

        final bool isLive = match.status == 'live';
        final bool isCompleted = match.status == 'completed';

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${match.teamAName} vs ${match.teamBName}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  children: [
                    if (isLive) ...[
                      FadeTransition(
                        opacity: _pulseController,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Text(
                        'LIVE • ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                    ],
                    Text(
                      _formatUpdatedAgo(),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: isOnline ? AppColors.success : Colors.grey,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        fontSize: 10,
                        color: isOnline ? AppColors.success : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: Icon(
                  isFollowing ? Icons.notifications_active : Icons.notifications_none,
                  color: isFollowing ? AppColors.warning : null,
                ),
                tooltip: isFollowing ? 'Unfollow match' : 'Follow match',
                onPressed: currentUser == null
                    ? null
                    : () {
                        ref
                            .read(followedMatchesServiceProvider)
                            .toggleFollow(currentUser.uid, match.id);
                      },
              ),
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share match',
                onPressed: () => _shareMatch(match),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Summary'),
                Tab(text: 'Scorecard'),
                Tab(text: 'Commentary'),
                Tab(text: 'Info'),
              ],
            ),
          ),
          body: Column(
            children: [
              // Automatic Result Banner when match completes
              if (isCompleted && match.result != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: isDark ? const Color(0xFF1E281F) : const Color(0xFFE8F5E9),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.emoji_events, size: 18, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          match.result!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.lightPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _ViewerSummaryTab(match: match),
                    _ViewerScorecardTab(matchId: match.id, match: match),
                    _ViewerCommentaryTab(matchId: match.id, match: match),
                    _ViewerInfoTab(match: match),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// TAB 1: SUMMARY TAB
/// Listens ONLY to matches/{id}. Zero reads on balls subcollection!
class _ViewerSummaryTab extends StatelessWidget {
  final CricketMatch match;

  const _ViewerSummaryTab({required this.match});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final summary = match.currentSummary;
    final score = summary?.score ?? 0;
    final wickets = summary?.wickets ?? 0;
    final overs = summary?.overs ?? 0.0;

    // Calculate CRR
    final double completedOversTotal = overs.floor() + ((overs - overs.floor()) * 10 / 6);
    final crr = completedOversTotal > 0
        ? (score / completedOversTotal).toStringAsFixed(2)
        : '0.00';

    // Striker & Non-striker names resolved from match.players snapshot
    final strikerName = match.resolvePlayerName(summary?.strikerId);
    final nonStrikerName = match.resolvePlayerName(summary?.nonStrikerId);
    final bowlerName = match.resolvePlayerName(summary?.bowlerId);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main Score Hero Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: isDark ? AppGradients.pitchDark : AppGradients.pitchLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      match.currentInnings == 1 ? match.teamAName : match.teamBName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'CRR: $crr',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$score/$wickets',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '($overs / ${match.overs} ov)',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                if (match.target != null && match.currentInnings == 2) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Target: ${match.target} • Need ${match.target! - score} runs',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Batters & Bowler Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.sports_cricket, size: 16, color: AppColors.lightPrimary),
                          const SizedBox(width: 6),
                          Text(
                            '$strikerName *',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                      const Text('On Strike', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const SizedBox(width: 22),
                          Text(
                            nonStrikerName,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                      const Text('Non-striker', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.sports_baseball, size: 16, color: AppColors.info),
                          const SizedBox(width: 6),
                          Text(
                            bowlerName,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                        ],
                      ),
                      const Text('Bowling', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Match Venue & Toss Info
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        match.groundName.isNotEmpty ? match.groundName : 'Local Ground',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                  if (match.toss != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.toll_outlined, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '${match.toss!.winnerId == match.teamAId ? match.teamAName : match.teamBName} chose to ${match.toss!.electedTo}',
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// TAB 2: SCORECARD TAB
/// Lazy loaded with limit snapshot query ONLY when opened
class _ViewerScorecardTab extends StatefulWidget {
  final String matchId;
  final CricketMatch match;

  const _ViewerScorecardTab({required this.matchId, required this.match});

  @override
  State<_ViewerScorecardTab> createState() => _ViewerScorecardTabState();
}

class _ViewerScorecardTabState extends State<_ViewerScorecardTab> {
  StreamSubscription? _sub;
  List<BallEvent> _balls = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Paginated listener (50 limit)
    _sub = FirebaseFirestore.instance
        .collection('matches')
        .doc(widget.matchId)
        .collection('balls')
        .orderBy('seq', descending: false)
        .limit(200)
        .snapshots()
        .listen((snap) {
      if (mounted) {
        setState(() {
          _balls = snap.docs.map((d) => BallEvent.fromMap(d.data())).toList();
          _isLoading = false;
        });
      }
    }, onError: (_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_balls.isEmpty) {
      return const Center(child: Text('No balls recorded yet.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _balls.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final b = _balls[index];
        final striker = widget.match.resolvePlayerName(b.strikerId);
        final bowler = widget.match.resolvePlayerName(b.bowlerId);
        return ListTile(
          dense: true,
          leading: Text('${b.overNo}.${b.ballNo}', style: const TextStyle(fontWeight: FontWeight.bold)),
          title: Text('$bowler to $striker'),
          trailing: Text('${b.runsBat} runs', style: const TextStyle(fontWeight: FontWeight.bold)),
        );
      },
    );
  }
}

/// TAB 3: COMMENTARY TAB
/// Lazy loaded newest first with limit snapshot query ONLY when opened
class _ViewerCommentaryTab extends StatefulWidget {
  final String matchId;
  final CricketMatch match;

  const _ViewerCommentaryTab({required this.matchId, required this.match});

  @override
  State<_ViewerCommentaryTab> createState() => _ViewerCommentaryTabState();
}

class _ViewerCommentaryTabState extends State<_ViewerCommentaryTab> {
  StreamSubscription? _sub;
  List<BallEvent> _balls = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    // Newest first, limit 50
    _sub = FirebaseFirestore.instance
        .collection('matches')
        .doc(widget.matchId)
        .collection('balls')
        .orderBy('seq', descending: true)
        .limit(50)
        .snapshots()
        .listen((snap) {
      if (mounted) {
        setState(() {
          _balls = snap.docs.map((d) => BallEvent.fromMap(d.data())).toList();
          _isLoading = false;
        });
      }
    }, onError: (_) {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_balls.isEmpty) {
      return const Center(child: Text('Commentary will appear ball by ball.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _balls.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final b = _balls[index];
        final striker = widget.match.resolvePlayerName(b.strikerId);
        final bowler = widget.match.resolvePlayerName(b.bowlerId);

        String commentaryText = '$bowler to $striker, ${b.runsBat} run(s).';
        if (b.isWicket) {
          commentaryText = 'OUT! $bowler strikes! $striker departs.';
        } else if (b.runsBat == 4) {
          commentaryText = 'FOUR! $striker finds the boundary.';
        } else if (b.runsBat == 6) {
          commentaryText = 'SIX! Huge hit over the ropes by $striker!';
        }

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BallPill(ball: b),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Over ${b.overNo}.${b.ballNo}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      b.commentary != null && b.commentary!.isNotEmpty ? b.commentary! : commentaryText,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// TAB 4: INFO TAB
class _ViewerInfoTab extends StatelessWidget {
  final CricketMatch match;

  const _ViewerInfoTab({required this.match});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _InfoTile(label: 'Match Type', value: '${match.matchType} (${match.overs} overs)'),
        _InfoTile(label: 'Ball Type', value: match.ballType),
        _InfoTile(label: 'Ground', value: match.groundName),
        _InfoTile(label: 'Team 1', value: match.teamAName),
        _InfoTile(label: 'Team 2', value: match.teamBName),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  final String label;
  final String value;

  const _InfoTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      subtitle: Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
    );
  }
}
