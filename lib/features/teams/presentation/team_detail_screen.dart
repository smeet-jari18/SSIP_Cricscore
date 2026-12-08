import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/utils/code_utils.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_player.dart';
import 'package:cricscore_flutter/features/teams/models/join_request.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/invite_players_sheet.dart';
import 'package:cricscore_flutter/features/teams/data/team_stats_service.dart';
import 'package:cricscore_flutter/features/teams/presentation/widgets/team_stats_card.dart';

class TeamDetailScreen extends ConsumerStatefulWidget {
  final String teamId;
  const TeamDetailScreen({super.key, required this.teamId});

  @override
  ConsumerState<TeamDetailScreen> createState() => _TeamDetailScreenState();
}

class _TeamDetailScreenState extends ConsumerState<TeamDetailScreen> {
  bool _joinSending = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final teamAsync = ref.watch(teamProvider(widget.teamId));
    final playersAsync = ref.watch(teamPlayersProvider(widget.teamId));
    final currentUser = ref.watch(authStateProvider).value;

    return teamAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                const Text('Team not found',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(err.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ),
      ),
      data: (team) {
        final isAdmin =
            currentUser != null && team.isAdmin(currentUser.uid);
        final players = playersAsync.value ?? [];
        final requests = isAdmin
            ? (ref.watch(teamJoinRequestsProvider(widget.teamId)).value ?? [])
            : const <JoinRequest>[];
        final myRequestDoc = !isAdmin
            ? ref.watch(myJoinRequestProvider(widget.teamId)).value
            : null;
        final isMember =
            players.any((p) => p.uid == currentUser?.uid);
        final pendingRequests = requests
            .where((r) => r.status == JoinRequestStatus.pending)
            .toList();
        final myRequest = myRequestDoc != null &&
                myRequestDoc.status == JoinRequestStatus.pending
            ? [myRequestDoc]
            : const <JoinRequest>[];

        return Scaffold(
          body: CustomScrollView(
            slivers: [
              // ── Hero Header ───────────────────────────────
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
                      Row(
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
                            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
                          ),
                          const Spacer(),
                          if (isAdmin) ...[
                            IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.share,
                                    color: Colors.white, size: 18),
                              ),
                              tooltip: 'Invite players',
                              onPressed: () =>
                                  InvitePlayersSheet.show(context, team),
                            ),
                            IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color:
                                      Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.edit,
                                    color: Colors.white, size: 18),
                              ),
                              onPressed: () =>
                                  _showEditDialog(context, team),
                            ),
                            IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color:
                                      Colors.white.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.delete_outline,
                                    color: Colors.white, size: 18),
                              ),
                              onPressed: () =>
                                  _confirmDeleteTeam(team),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color:
                                  Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              team.name.length >= 2
                                  ? team.name
                                      .substring(0, 2)
                                      .toUpperCase()
                                  : team.name.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  team.name,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${players.length} players · ${team.city}',
                                  style: TextStyle(
                                    color: Colors.white
                                        .withValues(alpha: 0.8),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Join / Member / Pending status
                      if (!isAdmin && !isMember)
                        myRequest.isNotEmpty
                            ? Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                decoration: BoxDecoration(
                                  color: Colors.white
                                      .withValues(alpha: 0.15),
                                  borderRadius:
                                      BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.schedule,
                                        color: Colors.white, size: 18),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'Request pending captain approval',
                                        style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 13),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => _cancelRequest(
                                          myRequest.first),
                                      child: const Text(
                                        'Cancel',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                          decoration:
                                              TextDecoration.underline,
                                          decorationColor: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor:
                                        AppColors.lightPrimary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(16),
                                    ),
                                  ),
                                  onPressed: _joinSending
                                      ? null
                                      : () =>
                                          _showJoinDialog(context, team),
                                  icon:
                                      const Icon(Icons.person_add_alt),
                                  label:
                                      const Text('Request to join'),
                                ),
                              ),
                      if (isMember && !isAdmin)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color:
                                Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.verified_user,
                                  color: Colors.white, size: 18),
                              SizedBox(width: 8),
                              Text(
                                "You're part of this squad",
                                style: TextStyle(
                                    color: Colors.white, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              // ── Stats Row ─────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Transform.translate(
                    offset: const Offset(0, -12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkCard
                            : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          _StatItem(
                              label: 'Players',
                              value: '${players.length}'),
                          _StatItem(
                              label: 'Matches', value: '—'),
                          _StatItem(
                            label: 'Captain',
                            value: players
                                    .where(
                                        (p) => p.uid == team.captainUid)
                                    .map((p) => p.name)
                                    .firstOrNull ??
                                '—',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ── Team Performance Stats Card ─────────────────
              SliverToBoxAdapter(
                child: TeamStatsCard(
                  statsAsync: ref.watch(teamStatsProvider(widget.teamId)),
                  onRetry: () =>
                      ref.invalidate(teamStatsProvider(widget.teamId)),
                ),
              ),

              // ── Join Requests (Admin only) ────────────────
              if (isAdmin && pendingRequests.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Join requests',
                              style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .primary,
                                borderRadius:
                                    BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${pendingRequests.length}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ...pendingRequests
                            .map((r) => _JoinRequestCard(
                                  request: r,
                                  onAccept: () =>
                                      _acceptRequest(r),
                                  onReject: () =>
                                      _rejectRequest(r),
                                )),
                      ],
                    ),
                  ),
                ),

              // ── Squad ──────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Squad',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold),
                      ),
                      if (isAdmin)
                        PopupMenuButton<String>(
                          onSelected: (val) {
                            if (val == 'add_player') {
                              context.push('/teams/${team.id}/add-player');
                            } else if (val == 'invite') {
                              InvitePlayersSheet.show(context, team);
                            } else if (val == 'search') {
                              _showAddPlayerDialog(context, team);
                            } else if (val == 'guest') {
                              _showAddGuestPlayerDialog(context, team);
                            }
                          },
                          itemBuilder: (ctx) => [
                            const PopupMenuItem(
                              value: 'add_player',
                              child: Row(
                                children: [
                                  Icon(Icons.person_add, size: 18),
                                  SizedBox(width: 8),
                                  Text('Add registered player (ID / QR / Name)'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'invite',
                              child: Row(
                                children: [
                                  Icon(Icons.share, size: 18),
                                  SizedBox(width: 8),
                                  Text('Invite via Link / QR'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'search',
                              child: Row(
                                children: [
                                  Icon(Icons.person_search, size: 18),
                                  SizedBox(width: 8),
                                  Text('Quick search by name'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'guest',
                              child: Row(
                                children: [
                                  Icon(Icons.person_add_alt_1, size: 18),
                                  SizedBox(width: 8),
                                  Text('Add guest player (name only)'),
                                ],
                              ),
                            ),
                          ],
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add,
                                    size: 16,
                                    color:
                                        Theme.of(context).colorScheme.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'Add Player',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(Icons.arrow_drop_down,
                                    size: 16,
                                    color:
                                        Theme.of(context).colorScheme.primary),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              if (players.isEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          'No players added yet.',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark
                                ? AppColors.darkMutedForeground
                                : AppColors.lightMutedForeground,
                          ),
                        ),
                      ),
                    ),
                  ),
                )
              else
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final player = players[index];
                      return Padding(
                        padding: const EdgeInsets.fromLTRB(
                            16, 0, 16, 8),
                        child: _PlayerCard(
                          player: player,
                          isCaptain:
                              player.uid == team.captainUid,
                          isAdmin: isAdmin,
                          onRemove: () => _removePlayer(
                              team, player),
                          onLinkAccount: () =>
                              _showLinkGuestDialog(context, player),
                          onTap: () {
                            if (player.isGuest) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        '${player.name} is a guest player')),
                              );
                            } else {
                              context.push('/players/${player.uid}');
                            }
                          },
                        ),
                      );
                    },
                    childCount: players.length,
                  ),
                ),

              // ── Matches Placeholder ────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Matches',
                        style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            vertical: 24),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            'Match history coming soon.',
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark
                                  ? AppColors.darkMutedForeground
                                  : AppColors.lightMutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(
                  child: SizedBox(height: 32)),
            ],
          ),
        );
      },
    );
  }

  // ── Actions ────────────────────────────────────────────────────

  void _showJoinDialog(BuildContext context, Team team) {
    final nameController = TextEditingController();
    final msgController = TextEditingController();
    final profile = ref.read(userProfileProvider).value;
    nameController.text = profile?.name ?? '';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Request to join ${team.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Your name',
                hintText: 'As you want it on the team',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: msgController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Message (optional)',
                hintText: "Hi captain, I'm an all-rounder…",
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "The captain will review your request before you're added to the squad.",
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkMutedForeground
                    : AppColors.lightMutedForeground,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              await _sendJoinRequest(team, name, msgController.text.trim());
            },
            child: const Text('Send request'),
          ),
        ],
      ),
    );
  }

  Future<void> _sendJoinRequest(
      Team team, String name, String message) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    setState(() => _joinSending = true);
    try {
      final repo = ref.read(teamRepositoryProvider);
      final request = JoinRequest(
        uid: user.uid,
        requesterName: name,
        message: message.isEmpty ? null : message,
      );
      await repo.sendJoinRequest(widget.teamId, request);
      ref.invalidate(teamJoinRequestsProvider(widget.teamId));
      ref.invalidate(myJoinRequestProvider(widget.teamId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Request sent — waiting for captain approval')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send request: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _joinSending = false);
    }
  }

  Future<void> _cancelRequest(JoinRequest request) async {
    final repo = ref.read(teamRepositoryProvider);
    await repo.cancelJoinRequest(widget.teamId, request.uid);
    ref.invalidate(teamJoinRequestsProvider(widget.teamId));
    ref.invalidate(myJoinRequestProvider(widget.teamId));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request cancelled')),
      );
    }
  }

  Future<void> _acceptRequest(JoinRequest request) async {
    final repo = ref.read(teamRepositoryProvider);
    try {
      await repo.acceptJoinRequest(widget.teamId, request);
      ref.invalidate(teamPlayersProvider(widget.teamId));
      ref.invalidate(teamJoinRequestsProvider(widget.teamId));
      ref.invalidate(teamProvider(widget.teamId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Player added to team')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  Future<void> _rejectRequest(JoinRequest request) async {
    final repo = ref.read(teamRepositoryProvider);
    await repo.rejectJoinRequest(widget.teamId, request.uid);
    ref.invalidate(teamJoinRequestsProvider(widget.teamId));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request declined')),
      );
    }
  }

  void _showAddPlayerDialog(BuildContext context, Team team) {
    final searchController = TextEditingController();
    List<Map<String, dynamic>> results = [];
    bool searching = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add player'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search by name…',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (q) async {
                    if (q.trim().length < 2) {
                      setDialogState(() => results = []);
                      return;
                    }
                    setDialogState(() => searching = true);
                    final repo = ref.read(teamRepositoryProvider);
                    final r = await repo.searchUsers(q.trim());
                    setDialogState(() {
                      results = r;
                      searching = false;
                    });
                  },
                ),
                const SizedBox(height: 8),
                if (searching)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  )
                else if (results.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Search for users to add',
                        style: TextStyle(fontSize: 13)),
                  )
                else
                  ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxHeight: 250),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: results.length,
                      itemBuilder: (_, i) {
                        final u = results[i];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              (u['name'] as String)
                                  .substring(0, 1)
                                  .toUpperCase(),
                            ),
                          ),
                          title: Text(u['name'] as String),
                          subtitle: Text(u['role'] as String),
                          trailing: IconButton(
                            icon: const Icon(Icons.person_add),
                            onPressed: () async {
                              Navigator.pop(ctx);
                              await _addPlayerToTeam(
                                team,
                                u['id'] as String,
                                u['name'] as String,
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addPlayerToTeam(
      Team team, String uid, String name) async {
    final repo = ref.read(teamRepositoryProvider);
    try {
      final player = TeamPlayer(uid: uid, name: name);
      await repo.addPlayer(widget.teamId, player);
      ref.invalidate(teamPlayersProvider(widget.teamId));
      ref.invalidate(teamProvider(widget.teamId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$name added to team')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  void _showAddGuestPlayerDialog(BuildContext context, Team team) {
    final nameController = TextEditingController();
    String selectedRole = 'All-rounder';
    bool saving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Add guest player'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Add players without an account by name only.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Player name',
                  hintText: 'e.g. Rahul Sharma',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedRole,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'Batsman', child: Text('Batsman')),
                  DropdownMenuItem(value: 'Bowler', child: Text('Bowler')),
                  DropdownMenuItem(
                      value: 'All-rounder', child: Text('All-rounder')),
                  DropdownMenuItem(
                      value: 'Wicketkeeper', child: Text('Wicketkeeper')),
                ],
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedRole = val);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) return;
                      final scaffoldMessenger = ScaffoldMessenger.of(context);
                      final navigator = Navigator.of(ctx);
                      setDialogState(() => saving = true);
                      try {
                        final repo = ref.read(teamRepositoryProvider);
                        await repo.addGuestPlayer(widget.teamId, name,
                            role: selectedRole);
                        ref.invalidate(teamPlayersProvider(widget.teamId));
                        ref.invalidate(teamProvider(widget.teamId));
                        navigator.pop();
                        scaffoldMessenger.showSnackBar(
                          SnackBar(
                              content: Text('Guest player "$name" added')),
                        );
                      } catch (e) {
                        setDialogState(() => saving = false);
                        scaffoldMessenger.showSnackBar(
                          SnackBar(content: Text('Failed: $e')),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Add guest'),
            ),
          ],
        ),
      ),
    );
  }

  void _showLinkGuestDialog(BuildContext context, TeamPlayer player) {
    final codeController = TextEditingController();
    bool isLinking = false;
    String? errorMessage;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Link ${player.name} to Account'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter the player’s unique Player ID (e.g. CS-ABC123) to link this guest profile to their registered account.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: 'Player ID',
                  hintText: 'CS-XXXXXX',
                  errorText: errorMessage,
                  prefixIcon: const Icon(Icons.badge_outlined),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isLinking
                  ? null
                  : () async {
                      final rawCode = codeController.text.trim();
                      if (!CodeUtils.isValidPlayerCode(rawCode)) {
                        setDialogState(() {
                          errorMessage =
                              'Invalid Player ID format (e.g. CS-ABC123)';
                        });
                        return;
                      }

                      setDialogState(() {
                        isLinking = true;
                        errorMessage = null;
                      });

                      try {
                        final authRepo = ref.read(authRepositoryProvider);
                        final userMap =
                            await authRepo.lookupPlayerByCode(rawCode);
                        if (userMap == null) {
                          setDialogState(() {
                            errorMessage =
                                'No registered user found with this Player ID';
                            isLinking = false;
                          });
                          return;
                        }

                        final targetUid = userMap['uid'].toString();
                        final targetName =
                            userMap['name']?.toString() ?? player.name;
                        final normCode = CodeUtils.normalizePlayerCode(rawCode);

                        // 1. Update team player doc to point future matches to uid
                        final firestore = FirebaseFirestore.instance;
                        await firestore
                            .collection('teams')
                            .doc(widget.teamId)
                            .collection('players')
                            .doc(player.uid)
                            .update({
                          'uid': targetUid,
                          'name': targetName,
                          'is_guest': false,
                          'player_code': normCode,
                          'linked_at': FieldValue.serverTimestamp(),
                        });

                        // 2. Keep a link record without rewriting old match docs
                        await firestore
                            .collection('guest_links')
                            .doc(player.uid)
                            .set({
                          'guest_player_id': player.uid,
                          'uid': targetUid,
                          'team_id': widget.teamId,
                          'player_code': normCode,
                          'linked_at': FieldValue.serverTimestamp(),
                        });

                        if (ctx.mounted) Navigator.pop(ctx);
                        ref.invalidate(teamPlayersProvider(widget.teamId));
                        if (mounted && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'Successfully linked ${player.name} to $targetName!'),
                              backgroundColor: AppColors.success,
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          errorMessage = 'Failed to link account: $e';
                          isLinking = false;
                        });
                      }
                    },
              child: isLinking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Link Account'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _removePlayer(Team team, TeamPlayer player) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove player'),
        content:
            Text('Remove ${player.name} from ${team.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.destructive),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = ref.read(teamRepositoryProvider);
    try {
      await repo.removePlayer(widget.teamId, player.uid);
      ref.invalidate(teamPlayersProvider(widget.teamId));
      ref.invalidate(teamProvider(widget.teamId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${player.name} removed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  void _showEditDialog(BuildContext context, Team team) {
    final nameController = TextEditingController(text: team.name);
    final cityController = TextEditingController(text: team.city);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit team'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration:
                  const InputDecoration(labelText: 'Team name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cityController,
              decoration:
                  const InputDecoration(labelText: 'City'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final repo = ref.read(teamRepositoryProvider);
              await repo.updateTeam(
                widget.teamId,
                name: nameController.text.trim(),
                city: cityController.text.trim(),
              );
              ref.invalidate(teamProvider(widget.teamId));
              ref.invalidate(allTeamsProvider);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteTeam(Team team) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete team'),
        content: Text(
          'Permanently delete "${team.name}" and all its data? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.destructive),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final repo = ref.read(teamRepositoryProvider);
    await repo.deleteTeam(widget.teamId);
    ref.invalidate(allTeamsProvider);
    if (mounted) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/teams');
      }
    }
  }
}

// ── Helper Widgets ──────────────────────────────────────────────────

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkMutedForeground
                  : AppColors.lightMutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final TeamPlayer player;
  final bool isCaptain;
  final bool isAdmin;
  final VoidCallback onRemove;
  final VoidCallback? onLinkAccount;
  final VoidCallback onTap;

  const _PlayerCard({
    required this.player,
    required this.isCaptain,
    required this.isAdmin,
    required this.onRemove,
    this.onLinkAccount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: Theme.of(context)
                  .colorScheme
                  .primary
                  .withValues(alpha: 0.12),
              child: Text(
                player.name.isNotEmpty
                    ? player.name[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          player.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isCaptain) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.star,
                            size: 14, color: AppColors.warning),
                      ],
                      if (player.isGuest) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Guest',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    player.role,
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
            if (isAdmin) ...[
              if (player.isGuest && onLinkAccount != null)
                IconButton(
                  icon: const Icon(Icons.link,
                      size: 20, color: AppColors.lightPrimary),
                  tooltip: 'Link to account',
                  onPressed: onLinkAccount,
                ),
              IconButton(
                icon: Icon(
                  Icons.remove_circle_outline,
                  size: 20,
                  color: isDark
                      ? AppColors.darkMutedForeground
                      : AppColors.lightMutedForeground,
                ),
                onPressed: onRemove,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _JoinRequestCard extends StatelessWidget {
  final JoinRequest request;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _JoinRequestCard({
    required this.request,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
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
            children: [
              CircleAvatar(
                radius: 20,
                child: Text(
                  request.requesterName.isNotEmpty
                      ? request.requesterName[0].toUpperCase()
                      : '?',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.requesterName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (request.message != null &&
                        request.message!.isNotEmpty)
                      Text(
                        '"${request.message}"',
                        style: TextStyle(
                          fontSize: 12,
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onReject,
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text('Decline'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: onAccept,
                  icon: const Icon(Icons.check, size: 16),
                  label: const Text('Accept'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
