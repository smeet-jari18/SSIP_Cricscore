import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/tournament_providers.dart';

class TournamentListScreen extends ConsumerStatefulWidget {
  const TournamentListScreen({super.key});

  @override
  ConsumerState<TournamentListScreen> createState() => _TournamentListScreenState();
}

class _TournamentListScreenState extends ConsumerState<TournamentListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFormatFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final liveAsync = ref.watch(tournamentsStreamProvider('live'));
    final upcomingAsync = ref.watch(tournamentsStreamProvider('registration'));
    final completedAsync = ref.watch(tournamentsStreamProvider('completed'));
    final myTournamentsAsync = ref.watch(myTournamentsStreamProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournaments', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Create Tournament',
            onPressed: () => context.push('/tournaments/new'),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Live'),
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
            Tab(text: 'My Tournaments'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Search & Format Filters
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search tournaments by name or location...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                _formatChip('all', 'All Formats'),
                const SizedBox(width: 8),
                _formatChip('round_robin', 'Round Robin'),
                const SizedBox(width: 8),
                _formatChip('knockout', 'Knockout'),
                const SizedBox(width: 8),
                _formatChip('group_stage_knockout', 'Group + Knockout'),
              ],
            ),
          ),
          const Divider(height: 16),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _TournamentListView(
                  asyncList: liveAsync,
                  searchQuery: _searchQuery,
                  formatFilter: _selectedFormatFilter,
                  emptyText: 'No live tournaments ongoing right now.',
                ),
                _TournamentListView(
                  asyncList: upcomingAsync,
                  searchQuery: _searchQuery,
                  formatFilter: _selectedFormatFilter,
                  emptyText: 'No upcoming tournaments accepting registration.',
                ),
                _TournamentListView(
                  asyncList: completedAsync,
                  searchQuery: _searchQuery,
                  formatFilter: _selectedFormatFilter,
                  emptyText: 'No completed tournaments yet.',
                ),
                _TournamentListView(
                  asyncList: myTournamentsAsync,
                  searchQuery: _searchQuery,
                  formatFilter: _selectedFormatFilter,
                  emptyText: 'You have not created any tournaments yet.',
                  showCreateButton: true,
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/tournaments/new'),
        icon: const Icon(Icons.emoji_events_outlined),
        label: const Text('Host Tournament'),
        backgroundColor: AppColors.lightPrimary,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _formatChip(String key, String label) {
    final isSelected = _selectedFormatFilter == key;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) setState(() => _selectedFormatFilter = key);
      },
    );
  }
}

class _TournamentListView extends ConsumerWidget {
  final AsyncValue<List<Tournament>> asyncList;
  final String searchQuery;
  final String formatFilter;
  final String emptyText;
  final bool showCreateButton;

  const _TournamentListView({
    required this.asyncList,
    required this.searchQuery,
    required this.formatFilter,
    required this.emptyText,
    this.showCreateButton = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return asyncList.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Error loading tournaments: $err'),
        ),
      ),
      data: (tournaments) {
        var filtered = tournaments;
        if (searchQuery.isNotEmpty) {
          filtered = filtered.where((t) {
            return t.name.toLowerCase().contains(searchQuery) ||
                t.location.toLowerCase().contains(searchQuery) ||
                t.shortName.toLowerCase().contains(searchQuery);
          }).toList();
        }
        if (formatFilter != 'all') {
          filtered = filtered.where((t) => t.format == formatFilter).toList();
        }

        if (filtered.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.emoji_events_outlined, size: 54, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(
                    emptyText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, fontSize: 14),
                  ),
                  if (showCreateButton) ...[
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/tournaments/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Create Tournament'),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final t = filtered[index];
            return _TournamentCard(tournament: t);
          },
        );
      },
    );
  }
}

class _TournamentCard extends ConsumerWidget {
  final Tournament tournament;

  const _TournamentCard({required this.tournament});

  String _formatDate(DateTime dt) => DateFormat('dd MMM yyyy').format(dt);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentUid = ref.watch(authStateProvider).value?.uid;
    final isOrg = tournament.isOrganizer(currentUid);

    Color statusColor;
    switch (tournament.status) {
      case 'live':
        statusColor = AppColors.success;
        break;
      case 'registration':
        statusColor = AppColors.info;
        break;
      case 'completed':
        statusColor = Colors.purple;
        break;
      default:
        statusColor = AppColors.warning;
    }

    String formatLabel;
    switch (tournament.format) {
      case 'knockout':
        formatLabel = 'Knockout';
        break;
      case 'group_stage_knockout':
        formatLabel = 'Groups + Knockout';
        break;
      default:
        formatLabel = tournament.doubleRoundRobin ? 'Double Round Robin' : 'Round Robin';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/tournaments/${tournament.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.lightPrimary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.emoji_events, color: AppColors.lightPrimary, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tournament.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        if (tournament.shortName.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            tournament.shortName,
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      tournament.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  _chip(Icons.sports_cricket, '${tournament.overs} Overs (${tournament.ballType})'),
                  _chip(Icons.category, formatLabel),
                  _chip(Icons.groups, '${tournament.teamIds.length} Teams'),
                  if (tournament.location.isNotEmpty)
                    _chip(Icons.location_on, tournament.location),
                ],
              ),
              const Divider(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatDate(tournament.startDate)} - ${_formatDate(tournament.endDate)}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  if (isOrg)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'ORGANIZER',
                        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.warning),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.grey),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

