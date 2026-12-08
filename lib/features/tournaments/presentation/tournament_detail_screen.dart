// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_fixture_engine.dart';
import 'package:cricscore_flutter/features/tournaments/engine/tournament_standings_engine.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/tournament_providers.dart';

class TournamentDetailScreen extends ConsumerStatefulWidget {
  final String tournamentId;

  const TournamentDetailScreen({super.key, required this.tournamentId});

  @override
  ConsumerState<TournamentDetailScreen> createState() =>
      _TournamentDetailScreenState();
}

class _TournamentDetailScreenState extends ConsumerState<TournamentDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showShareDialog(BuildContext context, Tournament tournament) {
    final shareUrl = 'cricscore://tournament/${tournament.id}';
    final shareText = '${tournament.name} (${tournament.shortName})\n'
        'Format: ${tournament.format} • ${tournament.overs} Overs\n'
        'Dates: ${DateFormat("dd MMM").format(tournament.startDate)} - ${DateFormat("dd MMM yyyy").format(tournament.endDate)}\n'
        'Join Code: ${tournament.joinCode}\n'
        'Follow live: $shareUrl';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Share Tournament'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 180,
              height: 180,
              child: QrImageView(
                data: shareUrl,
                version: QrVersions.auto,
                size: 180,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Join Code: ${tournament.joinCode}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 6),
            const Text(
              'Scan QR or share link to view fixtures, table & live matches.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy Code'),
            onPressed: () {
              Clipboard.setData(ClipboardData(text: tournament.joinCode));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Join code copied to clipboard')),
              );
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.share, size: 16),
            label: const Text('Share'),
            onPressed: () {
              Navigator.pop(ctx);
              Share.share(shareText, subject: tournament.name);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tournamentAsync = ref.watch(tournamentDetailProvider(widget.tournamentId));
    final currentUid = ref.watch(authStateProvider).value?.uid;

    return tournamentAsync.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, _) => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
          ),
        ),
        body: Center(child: Text('Error loading tournament: $err')),
      ),
      data: (tournament) {
        final isOrganizer = tournament.isOrganizer(currentUid);
        final isAdmin = tournament.isAdmin(currentUid);
        final isCompleted = tournament.status == 'completed';

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
            ),
            title: Text(tournament.shortName.isNotEmpty ? tournament.shortName : tournament.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.share_outlined),
                tooltip: 'Share Tournament',
                onPressed: () => _showShareDialog(context, tournament),
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Fixtures'),
                Tab(text: 'Table'),
                Tab(text: 'Bracket'),
                Tab(text: 'Teams'),
                Tab(text: 'Stats'),
              ],
            ),
          ),
          body: Column(
            children: [
              if (isCompleted) _buildChampionBanner(context, tournament),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _OverviewTab(tournament: tournament, isOrganizer: isOrganizer, isAdmin: isAdmin),
                    _FixturesTab(tournament: tournament, isAdmin: isAdmin),
                    _TableTab(tournament: tournament),
                    _BracketTab(tournament: tournament, isAdmin: isAdmin),
                    _TeamsTab(tournament: tournament, isAdmin: isAdmin),
                    _StatsTab(tournament: tournament),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChampionBanner(BuildContext context, Tournament tournament) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
        ),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.emoji_events, color: Colors.black, size: 22),
          SizedBox(width: 8),
          Text(
            'TOURNAMENT COMPLETED 🏆',
            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 1. OVERVIEW TAB
// ─────────────────────────────────────────────────────────────
class _OverviewTab extends ConsumerWidget {
  final Tournament tournament;
  final bool isOrganizer;
  final bool isAdmin;

  const _OverviewTab({
    required this.tournament,
    required this.isOrganizer,
    required this.isAdmin,
  });

  String _formatDate(DateTime dt) => DateFormat('dd MMM yyyy').format(dt);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixturesAsync = ref.watch(tournamentFixturesProvider(tournament.id));
    final teamsAsync = ref.watch(tournamentTeamsProvider(tournament.id));
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: isDark ? AppGradients.pitchDark : AppGradients.pitchLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        tournament.format.replaceAll('_', ' ').toUpperCase(),
                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        tournament.status.toUpperCase(),
                        style: const TextStyle(
                          color: AppColors.lightPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  tournament.name,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                ),
                if (tournament.location.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.white70, size: 16),
                      const SizedBox(width: 4),
                      Text(tournament.location, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  '${_formatDate(tournament.startDate)} - ${_formatDate(tournament.endDate)}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Quick metrics
          Row(
            children: [
              _metricTile('Teams', '${tournament.teamIds.length}', Icons.groups),
              const SizedBox(width: 8),
              _metricTile(
                'Matches',
                fixturesAsync.when(
                  data: (f) => '${f.length}',
                  loading: () => '-',
                  error: (_, _) => '-',
                ),
                Icons.sports_cricket,
              ),
              const SizedBox(width: 8),
              _metricTile('Overs', '${tournament.overs}', Icons.timer),
              const SizedBox(width: 8),
              _metricTile('Ball', tournament.ballType.toUpperCase(), Icons.circle),
            ],
          ),
          const SizedBox(height: 20),

          // Join code banner
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const Icon(Icons.vpn_key, color: AppColors.lightPrimary),
              title: const Text('Tournament Join Code', style: TextStyle(fontSize: 13, color: Colors.grey)),
              subtitle: Text(
                tournament.joinCode,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.copy),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: tournament.joinCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Join code copied to clipboard')),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Status & Organizer Actions
          if (isAdmin) ...[
            const Text('Organizer Controls', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            _buildStatusController(context, ref, tournament),
            const SizedBox(height: 12),
            _buildFixtureGeneratorButton(context, ref, tournament, teamsAsync, fixturesAsync),
            const SizedBox(height: 12),
            _buildAdminManagement(context, ref, tournament),
            const SizedBox(height: 24),
          ],

          // Rules preview
          if (tournament.rulesText.isNotEmpty) ...[
            const Text('Tournament Rules', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
              ),
              child: Text(tournament.rulesText, style: const TextStyle(fontSize: 13, height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metricTile(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppColors.lightPrimary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: AppColors.lightPrimary),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusController(BuildContext context, WidgetRef ref, Tournament tournament) {
    return Row(
      children: [
        if (tournament.status == 'draft')
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () async {
                await ref.read(tournamentRepositoryProvider).updateTournament(
                      tournament.copyWith(status: 'registration'),
                    );
              },
              icon: const Icon(Icons.how_to_reg),
              label: const Text('Open Registration'),
            ),
          ),
        if (tournament.status == 'registration') ...[
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.success, foregroundColor: Colors.white),
              onPressed: () async {
                await ref.read(tournamentRepositoryProvider).updateTournament(
                      tournament.copyWith(status: 'live'),
                    );
              },
              icon: const Icon(Icons.play_arrow),
              label: const Text('Start Tournament (Live)'),
            ),
          ),
        ],
        if (tournament.status == 'live') ...[
          Expanded(
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('End Tournament?'),
                    content: const Text('This will mark the tournament completed and crown the champion.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                      ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('End Tournament')),
                    ],
                  ),
                );
                if (confirm == true) {
                  await ref.read(tournamentRepositoryProvider).updateTournament(
                        tournament.copyWith(status: 'completed'),
                      );
                }
              },
              icon: const Icon(Icons.emoji_events),
              label: const Text('Complete Tournament'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildFixtureGeneratorButton(
    BuildContext context,
    WidgetRef ref,
    Tournament tournament,
    AsyncValue<List<TournamentTeam>> teamsAsync,
    AsyncValue<List<TournamentFixture>> fixturesAsync,
  ) {
    final fixtures = fixturesAsync.value ?? [];
    final teams = teamsAsync.value ?? [];

    if (fixtures.isNotEmpty) return const SizedBox.shrink();

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 44)),
      icon: const Icon(Icons.auto_awesome),
      label: Text('Auto-Generate Fixtures (${teams.length} Teams)'),
      onPressed: teams.length < 2
          ? null
          : () async {
              final repo = ref.read(tournamentRepositoryProvider);
              List<TournamentFixture> generated = [];

              if (tournament.format == 'round_robin') {
                generated = TournamentFixtureEngine.generateRoundRobin(
                  tournamentId: tournament.id,
                  teamIds: teams.map((t) => t.teamId).toList(),
                  teamNames: {for (var t in teams) t.teamId: t.teamName},
                  doubleRoundRobin: tournament.doubleRoundRobin,
                  groundName: tournament.location.isNotEmpty ? tournament.location : 'Tournament Ground',
                );
              } else if (tournament.format == 'group_stage_knockout') {
                final groups = TournamentFixtureEngine.distributeGroups(
                  teams: teams,
                  groupsCount: tournament.groupsCount,
                );
                generated = TournamentFixtureEngine.generateGroupStage(
                  tournamentId: tournament.id,
                  groups: groups,
                  doubleRoundRobin: tournament.doubleRoundRobin,
                  groundName: tournament.location.isNotEmpty ? tournament.location : 'Tournament Ground',
                );
              } else if (tournament.format == 'knockout') {
                generated = TournamentFixtureEngine.generateKnockoutBracket(
                  tournamentId: tournament.id,
                  seededTeams: teams,
                  groundName: tournament.location.isNotEmpty ? tournament.location : 'Tournament Ground',
                );
              }

              if (generated.isNotEmpty) {
                await repo.batchCreateFixtures(tournament.id, generated);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${generated.length} fixtures generated!')),
                  );
                }
              }
            },
    );
  }

  Widget _buildAdminManagement(BuildContext context, WidgetRef ref, Tournament tournament) {
    if (!isOrganizer) return const SizedBox.shrink();

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.person_add_outlined),
            label: const Text('Add Tournament Admin'),
            onPressed: () => _showAddAdminDialog(context, ref, tournament),
          ),
        ),
        if (tournament.status == 'draft') ...[
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            tooltip: 'Delete Draft Tournament',
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Delete Tournament?'),
                  content: const Text('Draft tournaments can be permanently deleted.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (confirm == true) {
                await ref.read(tournamentRepositoryProvider).deleteTournament(tournament.id);
                if (context.mounted) {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/tournaments');
                  }
                }
              }
            },
          ),
        ],
      ],
    );
  }

  void _showAddAdminDialog(BuildContext context, WidgetRef ref, Tournament tournament) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Tournament Admin'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Admin User ID',
            hintText: 'Enter UID of co-organizer',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final newUid = controller.text.trim();
              if (newUid.isNotEmpty && !tournament.adminUids.contains(newUid)) {
                final updatedAdmins = [...tournament.adminUids, newUid];
                await ref.read(tournamentRepositoryProvider).updateTournament(
                      tournament.copyWith(adminUids: updatedAdmins),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Add Admin'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 2. FIXTURES TAB
// ─────────────────────────────────────────────────────────────
class _FixturesTab extends ConsumerWidget {
  final Tournament tournament;
  final bool isAdmin;

  const _FixturesTab({required this.tournament, required this.isAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixturesAsync = ref.watch(tournamentFixturesProvider(tournament.id));

    return fixturesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (fixtures) {
        if (fixtures.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.sports_cricket_outlined, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No fixtures scheduled yet.', style: TextStyle(color: Colors.grey)),
                  if (isAdmin) ...[
                    const SizedBox(height: 12),
                    const Text('Go to Overview to auto-generate fixtures.', style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ],
              ),
            ),
          );
        }

        // Group fixtures by round / stage
        final Map<String, List<TournamentFixture>> grouped = {};
        for (final f in fixtures) {
          final key = f.group != null ? 'Group ${f.group} • Round ${f.round}' : 'Round ${f.round} (${f.stage.toUpperCase()})';
          grouped.putIfAbsent(key, () => []).add(f);
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: grouped.entries.map((entry) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    entry.key,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.lightPrimary),
                  ),
                ),
                ...entry.value.map((fix) => _FixtureCard(
                      fixture: fix,
                      tournament: tournament,
                      isAdmin: isAdmin,
                    )),
                const SizedBox(height: 12),
              ],
            );
          }).toList(),
        );
      },
    );
  }
}

class _FixtureCard extends ConsumerWidget {
  final TournamentFixture fixture;
  final Tournament tournament;
  final bool isAdmin;

  const _FixtureCard({
    required this.fixture,
    required this.tournament,
    required this.isAdmin,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final res = fixture.resultSummary;

    Color statusColor;
    switch (fixture.status) {
      case 'live':
        statusColor = AppColors.success;
        break;
      case 'completed':
        statusColor = AppColors.info;
        break;
      case 'walkover':
        statusColor = AppColors.warning;
        break;
      default:
        statusColor = Colors.grey;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('EEE, dd MMM • hh:mm a').format(fixture.scheduledAt),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    fixture.status.toUpperCase(),
                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: statusColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Teams & Scoreline
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(fixture.teamAName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      if (res != null) ...[
                        Text(
                          '${res.teamARuns}/${res.teamAAllOut ? 10 : ""} (${(res.teamABalls / 6.0).toStringAsFixed(1)} ov)',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text('vs', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(fixture.teamBName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      if (res != null) ...[
                        Text(
                          '${res.teamBRuns}/${res.teamBAllOut ? 10 : ""} (${(res.teamBBalls / 6.0).toStringAsFixed(1)} ov)',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),

            if (res != null && res.marginText.isNotEmpty) ...[
              const SizedBox(height: 6),
              Center(
                child: Text(
                  res.marginText,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.lightPrimary),
                ),
              ),
            ],

            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(fixture.groundName, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
                Row(
                  children: [
                    // Start match action
                    if (fixture.status == 'scheduled')
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(100, 32),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.play_arrow, size: 14),
                        label: const Text('Start Match', style: TextStyle(fontSize: 12)),
                        onPressed: () {
                          // Prefill match setup state
                          ref.read(matchSetupProvider.notifier).prefillFromFixture(
                                tournamentId: tournament.id,
                                fixtureId: fixture.id,
                                tournamentAdminUid: tournament.organizerUid,
                                teamAId: fixture.teamAId,
                                teamAName: fixture.teamAName,
                                teamBId: fixture.teamBId,
                                teamBName: fixture.teamBName,
                                overs: tournament.overs,
                                ballType: tournament.ballType,
                                matchType: tournament.matchType,
                                groundName: fixture.groundName,
                                scheduledAt: fixture.scheduledAt,
                              );
                          context.push('/create');
                        },
                      ),
                    if (fixture.status == 'live' && fixture.matchId != null)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(80, 32)),
                        icon: const Icon(Icons.visibility, size: 14),
                        label: const Text('View Live', style: TextStyle(fontSize: 12)),
                        onPressed: () => context.push('/matches/${fixture.matchId}/viewer'),
                      ),
                    if (isAdmin && !fixture.isCompleted) ...[
                      const SizedBox(width: 4),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, size: 18),
                        onSelected: (val) {
                          if (val == 'walkover') {
                            _showWalkoverDialog(context, ref, fixture);
                          } else if (val == 'no_result') {
                            _showNoResultDialog(context, ref, fixture);
                          } else if (val == 'edit') {
                            _showEditFixtureDialog(context, ref, fixture);
                          }
                        },
                        itemBuilder: (ctx) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit Date / Ground')),
                          PopupMenuItem(value: 'walkover', child: Text('Award Walkover')),
                          PopupMenuItem(value: 'no_result', child: Text('Mark No Result')),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showWalkoverDialog(BuildContext context, WidgetRef ref, TournamentFixture fixture) {
    String selectedWinner = fixture.teamAId;
    final reasonController = TextEditingController(text: 'Opponent team forfeiture');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Award Walkover'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              RadioListTile<String>(
                title: Text(fixture.teamAName),
                value: fixture.teamAId,
                groupValue: selectedWinner,
                onChanged: (v) => setSt(() => selectedWinner = v!),
              ),
              RadioListTile<String>(
                title: Text(fixture.teamBName),
                value: fixture.teamBId,
                groupValue: selectedWinner,
                onChanged: (v) => setSt(() => selectedWinner = v!),
              ),
              TextField(
                controller: reasonController,
                decoration: const InputDecoration(labelText: 'Walkover Reason'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await ref.read(tournamentRepositoryProvider).markFixtureWalkover(
                      tournamentId: fixture.tournamentId,
                      fixtureId: fixture.id,
                      winnerTeamId: selectedWinner,
                      reason: reasonController.text.trim(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Confirm Walkover'),
            ),
          ],
        ),
      ),
    );
  }

  void _showNoResultDialog(BuildContext context, WidgetRef ref, TournamentFixture fixture) {
    final reasonController = TextEditingController(text: 'Match abandoned due to rain');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark No Result'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Reason for No Result'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              await ref.read(tournamentRepositoryProvider).markFixtureNoResult(
                    tournamentId: fixture.tournamentId,
                    fixtureId: fixture.id,
                    reason: reasonController.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  void _showEditFixtureDialog(BuildContext context, WidgetRef ref, TournamentFixture fixture) {
    final groundController = TextEditingController(text: fixture.groundName);
    DateTime scheduled = fixture.scheduledAt;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          title: const Text('Edit Fixture'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: groundController,
                decoration: const InputDecoration(labelText: 'Ground / Venue'),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Date & Time'),
                subtitle: Text(DateFormat('dd MMM yyyy • hh:mm a').format(scheduled)),
                trailing: const Icon(Icons.edit_calendar),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: scheduled,
                    firstDate: DateTime.now().subtract(const Duration(days: 10)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (d != null && ctx.mounted) {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay.fromDateTime(scheduled),
                    );
                    if (t != null) {
                      setSt(() {
                        scheduled = DateTime(d.year, d.month, d.day, t.hour, t.minute);
                      });
                    }
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await ref.read(tournamentRepositoryProvider).updateFixture(
                      fixture.copyWith(
                        groundName: groundController.text.trim(),
                        scheduledAt: scheduled,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 3. POINTS TABLE TAB
// ─────────────────────────────────────────────────────────────
class _TableTab extends ConsumerWidget {
  final Tournament tournament;

  const _TableTab({required this.tournament});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standingsAsync = ref.watch(tournamentStandingsProvider(tournament.id));

    return standingsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading standings: $err')),
      data: (allRows) {
        if (allRows.isEmpty) {
          return const Center(child: Text('No standings data available yet.'));
        }

        // If groups exist, group by group label
        final hasGroups = tournament.format == 'group_stage_knockout';
        if (hasGroups) {
          final Map<String, List<TournamentStandingRow>> byGroup = {};
          for (final row in allRows) {
            final grp = row.group ?? 'A';
            byGroup.putIfAbsent(grp, () => []).add(row);
          }

          return ListView(
            padding: const EdgeInsets.all(12),
            children: byGroup.entries.map((entry) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Text(
                      'Group ${entry.key}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.lightPrimary),
                    ),
                  ),
                  _buildTableCard(entry.value, tournament.qualifiersCount ~/ tournament.groupsCount),
                  const SizedBox(height: 16),
                ],
              );
            }).toList(),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: _buildTableCard(allRows, tournament.qualifiersCount),
        );
      },
    );
  }

  Widget _buildTableCard(List<TournamentStandingRow> rows, int qualifiersLimit) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 14,
          headingRowHeight: 40,
          dataRowMinHeight: 44,
          dataRowMaxHeight: 48,
          columns: const [
            DataColumn(label: Text('#', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Team', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('P', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('W', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('L', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('T', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('NR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Pts', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('NRR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            DataColumn(label: Text('Form', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          ],
          rows: rows.asMap().entries.map((entry) {
            final idx = entry.key;
            final r = entry.value;
            final isQualified = idx < qualifiersLimit;

            return DataRow(
              color: isQualified
                  ? WidgetStateProperty.all(AppColors.success.withValues(alpha: 0.05))
                  : null,
              cells: [
                DataCell(Text('${idx + 1}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                DataCell(
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 120),
                    child: Text(
                      r.teamName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                    ),
                  ),
                ),
                DataCell(Text('${r.played}', style: const TextStyle(fontSize: 12))),
                DataCell(Text('${r.won}', style: const TextStyle(fontSize: 12))),
                DataCell(Text('${r.lost}', style: const TextStyle(fontSize: 12))),
                DataCell(Text('${r.tied}', style: const TextStyle(fontSize: 12))),
                DataCell(Text('${r.noResult}', style: const TextStyle(fontSize: 12))),
                DataCell(Text('${r.points}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                DataCell(Text(r.nrrFormatted, style: const TextStyle(fontSize: 11, fontFamily: 'monospace'))),
                DataCell(Row(
                  mainAxisSize: MainAxisSize.min,
                  children: r.form.map((f) => _formPill(f)).toList(),
                )),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _formPill(String outcome) {
    Color color;
    switch (outcome) {
      case 'W':
        color = AppColors.success;
        break;
      case 'L':
        color = AppColors.destructive;
        break;
      case 'T':
        color = AppColors.warning;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(right: 3),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
      child: Text(outcome, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 4. BRACKET TAB (Knockout Tree)
// ─────────────────────────────────────────────────────────────
class _BracketTab extends ConsumerWidget {
  final Tournament tournament;
  final bool isAdmin;

  const _BracketTab({required this.tournament, required this.isAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fixturesAsync = ref.watch(tournamentFixturesProvider(tournament.id));

    return fixturesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (fixtures) {
        final knockoutFixtures = fixtures.where((f) => f.stage != 'league').toList();

        if (knockoutFixtures.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.account_tree_outlined, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  const Text('No knockout bracket generated yet.', style: TextStyle(color: Colors.grey)),
                  if (isAdmin) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('Generate Next Knockout Stage'),
                      onPressed: () => _generateNextKnockoutStage(context, ref),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        // Group by stage
        final quarters = knockoutFixtures.where((f) => f.stage == 'quarter' || f.stage.contains('round_of')).toList();
        final semis = knockoutFixtures.where((f) => f.stage == 'semi').toList();
        final finals = knockoutFixtures.where((f) => f.stage == 'final').toList();
        final thirdPlace = knockoutFixtures.where((f) => f.stage == 'third_place').toList();

        return Column(
          children: [
            if (isAdmin)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Advance Stage'),
                      onPressed: () => _generateNextKnockoutStage(context, ref),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (quarters.isNotEmpty) _buildBracketColumn('Quarter-Finals', quarters),
                    if (semis.isNotEmpty) _buildBracketColumn('Semi-Finals', semis),
                    if (finals.isNotEmpty) _buildBracketColumn('Final', finals),
                    if (thirdPlace.isNotEmpty) _buildBracketColumn('3rd Place', thirdPlace),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBracketColumn(String title, List<TournamentFixture> list) {
    return Container(
      width: 220,
      margin: const EdgeInsets.only(right: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.lightPrimary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.lightPrimary),
            ),
          ),
          const SizedBox(height: 12),
          ...list.map((f) => _BracketNode(fixture: f)),
        ],
      ),
    );
  }

  Future<void> _generateNextKnockoutStage(BuildContext context, WidgetRef ref) async {
    // Determine next stage
    final repo = ref.read(tournamentRepositoryProvider);
    final standings = ref.read(tournamentStandingsProvider(tournament.id)).value ?? [];

    if (standings.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough teams to generate knockout stage')),
      );
      return;
    }

    final top4 = standings.take(4).map((s) => (teamId: s.teamId, teamName: s.teamName)).toList();
    await repo.advanceNextKnockoutStage(
      tournamentId: tournament.id,
      nextStage: 'semi',
      qualifiedTeams: top4,
      isCrossGroup: tournament.format == 'group_stage_knockout',
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Next knockout stage generated!')),
      );
    }
  }
}

class _BracketNode extends StatelessWidget {
  final TournamentFixture fixture;

  const _BracketNode({required this.fixture});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final res = fixture.resultSummary;
    final winnerId = res?.winnerTeamId;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.darkBorder : AppColors.lightBorder),
      ),
      child: Column(
        children: [
          _teamRow(
            fixture.teamAName,
            res != null ? '${res.teamARuns}' : null,
            winnerId == fixture.teamAId,
          ),
          const Divider(height: 1),
          _teamRow(
            fixture.teamBName,
            res != null ? '${res.teamBRuns}' : null,
            winnerId == fixture.teamBId,
          ),
        ],
      ),
    );
  }

  Widget _teamRow(String name, String? score, bool isWinner) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
                color: isWinner ? AppColors.success : null,
              ),
            ),
          ),
          if (score != null)
            Text(
              score,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isWinner ? FontWeight.bold : FontWeight.normal,
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 5. TEAMS TAB
// ─────────────────────────────────────────────────────────────
class _TeamsTab extends ConsumerWidget {
  final Tournament tournament;
  final bool isAdmin;

  const _TeamsTab({required this.tournament, required this.isAdmin});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teamsAsync = ref.watch(tournamentTeamsProvider(tournament.id));

    return teamsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (teams) {
        return Scaffold(
          body: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: teams.length,
            itemBuilder: (context, index) {
              final t = teams[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.lightPrimary.withValues(alpha: 0.15),
                    child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  title: Text(t.teamName, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    t.group != null ? 'Group ${t.group} • Seed ${t.seed ?? (index + 1)}' : 'Seed ${t.seed ?? (index + 1)}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: isAdmin && (tournament.status == 'draft' || tournament.status == 'registration')
                      ? IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () async {
                            await ref.read(tournamentRepositoryProvider).removeTeam(tournament.id, t.teamId);
                          },
                        )
                      : null,
                ),
              );
            },
          ),
          floatingActionButton: isAdmin && (tournament.status == 'draft' || tournament.status == 'registration')
              ? FloatingActionButton.extended(
                  onPressed: () => _showAddTeamDialog(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Team'),
                )
              : null,
        );
      },
    );
  }

  void _showAddTeamDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Team to Tournament'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Team Name', hintText: 'Enter team name'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                final id = 'team_q_${DateTime.now().millisecondsSinceEpoch}';
                await ref.read(tournamentRepositoryProvider).addTeam(
                      tournament.id,
                      TournamentTeam(
                        teamId: id,
                        teamName: name,
                        seed: tournament.teamIds.length + 1,
                        registeredBy: tournament.organizerUid,
                        createdAt: DateTime.now(),
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Add Team'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 6. STATS TAB
// ─────────────────────────────────────────────────────────────
class _StatsTab extends ConsumerWidget {
  final Tournament tournament;

  const _StatsTab({required this.tournament});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final topRunsAsync = ref.watch(tournamentTopRunScorersProvider(tournament.id));
    final topWicketsAsync = ref.watch(tournamentTopWicketTakersProvider(tournament.id));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Orange Cap (Top Run Scorers)
        _buildStatHeader('Orange Cap • Top Run Scorers', Colors.orange, Icons.sports_cricket),
        const SizedBox(height: 8),
        topRunsAsync.when(
          data: (stats) {
            if (stats.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No batting stats recorded yet.', style: TextStyle(color: Colors.grey, fontSize: 13)),
              );
            }
            return Column(
              children: stats.map((s) => _statItem(s.playerName, '${s.runs} runs (${s.balls} b)', Colors.orange)).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Text('Stats index building...', style: TextStyle(color: Colors.grey)),
        ),
        const SizedBox(height: 24),

        // Purple Cap (Top Wicket Takers)
        _buildStatHeader('Purple Cap • Top Wicket Takers', Colors.purple, Icons.sports_baseball),
        const SizedBox(height: 8),
        topWicketsAsync.when(
          data: (stats) {
            if (stats.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No bowling stats recorded yet.', style: TextStyle(color: Colors.grey, fontSize: 13)),
              );
            }
            return Column(
              children: stats
                  .map((s) => _statItem(s.playerName, '${s.bowling.wickets} wkts (${s.bowling.runsConceded} r)', Colors.purple))
                  .toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Text('Stats index building...', style: TextStyle(color: Colors.grey)),
        ),
      ],
    );
  }

  Widget _buildStatHeader(String title, Color color, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _statItem(String name, String stat, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
          child: Text(stat, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
        ),
      ),
    );
  }
}
