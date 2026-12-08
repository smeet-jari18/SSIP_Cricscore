import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/teams/models/team_player.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';
import 'package:cricscore_flutter/features/matches/domain/match_validator.dart';

class PlayingXIScreen extends ConsumerStatefulWidget {
  const PlayingXIScreen({super.key});

  @override
  ConsumerState<PlayingXIScreen> createState() => _PlayingXIScreenState();
}

class _PlayingXIScreenState extends ConsumerState<PlayingXIScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Set<String> _selectedTeamAPlayerIds = {};
  final Set<String> _selectedTeamBPlayerIds = {};
  String _teamACaptainId = '';
  String _teamBCaptainId = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(matchSetupProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final teamAPlayersAsync = ref.watch(teamPlayersProvider(setup.teamAId));
    final teamBPlayersAsync = ref.watch(teamPlayersProvider(setup.teamBId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Playing XI & Squads'),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: '${setup.teamAName} (${_selectedTeamAPlayerIds.length})'),
            Tab(text: '${setup.teamBName} (${_selectedTeamBPlayerIds.length})'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTeamRosterSelector(
            teamId: setup.teamAId,
            teamName: setup.teamAName,
            playersAsync: teamAPlayersAsync,
            selectedIds: _selectedTeamAPlayerIds,
            captainId: _teamACaptainId,
            onCaptainChanged: (id) => setState(() => _teamACaptainId = id),
            isDark: isDark,
          ),
          _buildTeamRosterSelector(
            teamId: setup.teamBId,
            teamName: setup.teamBName,
            playersAsync: teamBPlayersAsync,
            selectedIds: _selectedTeamBPlayerIds,
            captainId: _teamBCaptainId,
            onCaptainChanged: (id) => setState(() => _teamBCaptainId = id),
            isDark: isDark,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _handleContinue,
            child: const Text('Continue to Toss'),
          ),
        ),
      ),
    );
  }

  Widget _buildTeamRosterSelector({
    required String teamId,
    required String teamName,
    required AsyncValue<List<TeamPlayer>> playersAsync,
    required Set<String> selectedIds,
    required String captainId,
    required ValueChanged<String> onCaptainChanged,
    required bool isDark,
  }) {
    return playersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading players: $e')),
      data: (players) {
        // Auto-select players up to 11 if not set yet
        if (selectedIds.isEmpty && players.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {
                final takeCount = players.length >= 11 ? 11 : players.length;
                for (int i = 0; i < takeCount; i++) {
                  selectedIds.add(players[i].uid);
                }
                if (captainId.isEmpty && players.isNotEmpty) {
                  onCaptainChanged(players.first.uid);
                }
              });
            }
          });
        }

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Select players for $teamName (min 2):',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showQuickAddGuestDialog(teamId, teamName),
                    icon: const Icon(Icons.person_add_alt_1, size: 16),
                    label: const Text('Add Guest', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
            if (players.isEmpty)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.group_off, size: 48, color: Colors.grey),
                      const SizedBox(height: 12),
                      Text('No players in $teamName roster.'),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _showQuickAddGuestDialog(teamId, teamName),
                        icon: const Icon(Icons.add),
                        label: const Text('Add guest players now'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: players.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final player = players[index];
                    final isSelected = selectedIds.contains(player.uid);
                    final isCaptain = captainId == player.uid;

                    return Container(
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.darkCard : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                        ),
                      ),
                      child: CheckboxListTile(
                        value: isSelected,
                        onChanged: (checked) {
                          setState(() {
                            if (checked == true) {
                              selectedIds.add(player.uid);
                              if (captainId.isEmpty) {
                                onCaptainChanged(player.uid);
                              }
                            } else {
                              selectedIds.remove(player.uid);
                              if (captainId == player.uid) {
                                onCaptainChanged(selectedIds.isNotEmpty ? selectedIds.first : '');
                              }
                            }
                          });
                        },
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                player.name,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (player.isGuest) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.amber.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Guest',
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.amber),
                                ),
                              ),
                            ],
                            if (isCaptain) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.lightPrimary.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'C',
                                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.lightPrimary),
                                ),
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          player.role,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                          ),
                        ),
                        secondary: isSelected
                            ? IconButton(
                                icon: Icon(
                                  isCaptain ? Icons.star : Icons.star_border,
                                  color: isCaptain ? AppColors.warning : Colors.grey,
                                ),
                                tooltip: 'Set as Captain',
                                onPressed: () => onCaptainChanged(player.uid),
                              )
                            : null,
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  void _showQuickAddGuestDialog(String teamId, String teamName) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add Guest to $teamName'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Player name',
            hintText: 'e.g. Suresh Kumar',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              final repo = ref.read(teamRepositoryProvider);
              await repo.addGuestPlayer(teamId, name);
              ref.invalidate(teamPlayersProvider(teamId));
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _handleContinue() {
    final teamAError = MatchValidator.validateSquadPlayers(
      _selectedTeamAPlayerIds.toList(),
      minPlayers: 2,
    );
    if (teamAError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Team A: $teamAError')),
      );
      _tabController.animateTo(0);
      return;
    }

    final teamBError = MatchValidator.validateSquadPlayers(
      _selectedTeamBPlayerIds.toList(),
      minPlayers: 2,
    );
    if (teamBError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Team B: $teamBError')),
      );
      _tabController.animateTo(1);
      return;
    }

    ref.read(matchSetupProvider.notifier).setSquads(
          teamAPlayerIds: _selectedTeamAPlayerIds.toList(),
          teamBPlayerIds: _selectedTeamBPlayerIds.toList(),
          teamACaptainId: _teamACaptainId.isNotEmpty
              ? _teamACaptainId
              : _selectedTeamAPlayerIds.first,
          teamBCaptainId: _teamBCaptainId.isNotEmpty
              ? _teamBCaptainId
              : _selectedTeamBPlayerIds.first,
        );

    context.push('/matches/setup/toss');
  }
}
