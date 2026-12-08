import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';
import 'package:cricscore_flutter/features/matches/domain/match_validator.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';

class CreateMatchWizardScreen extends ConsumerStatefulWidget {
  const CreateMatchWizardScreen({super.key});

  @override
  ConsumerState<CreateMatchWizardScreen> createState() =>
      _CreateMatchWizardScreenState();
}

class _CreateMatchWizardScreenState
    extends ConsumerState<CreateMatchWizardScreen> {
  // Step 1
  String _selectedFormat = 'T20';
  int _overs = 20;
  String _ballType = 'tennis';
  final _customOversController = TextEditingController();

  // Step 2
  String _teamAMode = 'select'; // 'select' | 'quick'
  String _teamAId = '';
  String _teamAName = '';
  final _teamAQuickNameController = TextEditingController();
  final _teamAPlayerInputController = TextEditingController();
  final List<String> _teamAPlayers = [];
  String? _teamACreatedQuickId;
  String? _teamACreatedName;
  List<String>? _teamACreatedPlayers;

  String _teamBMode = 'select'; // 'select' | 'quick'
  String _teamBId = '';
  String _teamBName = '';
  final _teamBQuickNameController = TextEditingController();
  final _teamBPlayerInputController = TextEditingController();
  final List<String> _teamBPlayers = [];
  String? _teamBCreatedQuickId;
  String? _teamBCreatedName;
  List<String>? _teamBCreatedPlayers;

  final _searchOpponentController = TextEditingController();
  bool _isSubmitting = false;

  // Step 3
  final _groundController = TextEditingController(text: 'Local Cricket Ground');
  DateTime _scheduledAt = DateTime.now();

  // Step 4
  String _selectedScorerUid = '';
  String _selectedScorerName = 'Myself';

  @override
  void initState() {
    super.initState();
    final setup = ref.read(matchSetupProvider);
    _selectedFormat = setup.matchType;
    _overs = setup.overs;
    _ballType = setup.ballType;
    _teamAId = setup.teamAId;
    _teamAName = setup.teamAName;
    _teamBId = setup.teamBId;
    _teamBName = setup.teamBName;
    if (setup.groundName.isNotEmpty) {
      _groundController.text = setup.groundName;
    }
    if (_overs != 20 && _overs != 10 && _overs != 50) {
      _customOversController.text = '$_overs';
    }
  }

  @override
  void dispose() {
    _customOversController.dispose();
    _teamAQuickNameController.dispose();
    _teamAPlayerInputController.dispose();
    _teamBQuickNameController.dispose();
    _teamBPlayerInputController.dispose();
    _searchOpponentController.dispose();
    _groundController.dispose();
    super.dispose();
  }

  void _addPlayerToTeamA() {
    final name = _teamAPlayerInputController.text.trim();
    if (name.isEmpty) return;
    if (_teamAPlayers.length >= 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Squad cannot exceed 15 players')),
      );
      return;
    }
    _teamAPlayerInputController.clear();
    setState(() {
      _teamAPlayers.add(name);
    });
  }

  void _removePlayerFromTeamA(int index) {
    setState(() {
      _teamAPlayers.removeAt(index);
    });
  }

  void _addPlayerToTeamB() {
    final name = _teamBPlayerInputController.text.trim();
    if (name.isEmpty) return;
    if (_teamBPlayers.length >= 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Squad cannot exceed 15 players')),
      );
      return;
    }
    _teamBPlayerInputController.clear();
    setState(() {
      _teamBPlayers.add(name);
    });
  }

  void _removePlayerFromTeamB(int index) {
    setState(() {
      _teamBPlayers.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentStep = ref.watch(matchSetupProvider).step;
    final user = ref.watch(authStateProvider).value;

    if (_selectedScorerUid.isEmpty && user != null) {
      _selectedScorerUid = user.uid;
      _selectedScorerName = user.displayName ?? 'Myself';
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Match'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (currentStep > 1) {
              ref.read(matchSetupProvider.notifier).setStep(currentStep - 1);
            } else {
              context.pop();
            }
          },
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Step Dots Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: _StepDots(step: currentStep),
            ),
            const Divider(height: 1),

            // Step Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _buildStepContent(currentStep, isDark),
              ),
            ),

            // Bottom Navigation Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                border: Border(
                  top: BorderSide(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
              ),
              child: Row(
                children: [
                  if (currentStep > 1) ...[
                    OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              ref
                                  .read(matchSetupProvider.notifier)
                                  .setStep(currentStep - 1);
                            },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(88, 48),
                      ),
                      child: const Text('Back'),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => _handleNextStep(currentStep),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              currentStep == 4
                                  ? 'Confirm & Select XI'
                                  : 'Continue',
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepContent(int step, bool isDark) {
    switch (step) {
      case 1:
        return _buildStep1Format(isDark);
      case 2:
        return _buildStep2Teams(isDark);
      case 3:
        return _buildStep3Ground(isDark);
      case 4:
        return _buildStep4Review(isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── Step 1: Format, Overs, Ball Type ───────────────────────────────
  Widget _buildStep1Format(bool isDark) {
    final formats = [
      {'type': 'T20', 'overs': 20, 'desc': '20 overs per side · Standard'},
      {'type': 'ODI', 'overs': 50, 'desc': '50 overs per side · One Day'},
      {'type': 'Practice', 'overs': 10, 'desc': '10 overs per side · Quick Match'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Match format',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Pick how long today\'s game runs and the ball type.',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
          ),
        ),
        const SizedBox(height: 20),

        ...formats.map((f) {
          final isSelected = _selectedFormat == f['type'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFormat = f['type'] as String;
                  _overs = f['overs'] as int;
                });
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (isDark ? AppColors.darkSecondary : AppColors.lightSecondary)
                      : (isDark ? AppColors.darkCard : AppColors.lightCard),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? Theme.of(context).colorScheme.primary
                        : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: isSelected ? AppGradients.pitchLight : null,
                        color: isSelected ? null : (isDark ? AppColors.darkBackground : AppColors.lightBackground),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.emoji_events,
                        color: isSelected ? Colors.white : (isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f['type'] as String,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            f['desc'] as String,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
                  ],
                ),
              ),
            ),
          );
        }),

        const SizedBox(height: 16),
        const Text('Ball Type', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Tennis Ball')),
                selected: _ballType == 'tennis',
                onSelected: (val) {
                  if (val) setState(() => _ballType = 'tennis');
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ChoiceChip(
                label: const Center(child: Text('Leather Ball')),
                selected: _ballType == 'leather',
                onSelected: (val) {
                  if (val) setState(() => _ballType = 'leather');
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Step 2: Select Teams ───────────────────────────────────────────
  Widget _buildStep2Teams(bool isDark) {
    final myTeamsAsync = ref.watch(myTeamsProvider);
    final teams = myTeamsAsync.value ?? const <Team>[];

    if (myTeamsAsync.isLoading && teams.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select teams',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Pick Team A and Team B from existing teams or create a Quick team on the fly.',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
          ),
        ),
        const SizedBox(height: 20),

        // Team A Card (user's own teams)
        _buildTeamCard(
          teamLabel: 'TEAM A (HOME)',
          labelColor: AppColors.lightPrimary,
          mode: _teamAMode,
          onModeChanged: (mode) => setState(() => _teamAMode = mode),
          selectedTeamId: _teamAId,
          onTeamSelected: (t) {
            setState(() {
              _teamAId = t.id;
              _teamAName = t.name;
            });
          },
          teams: teams,
          nameController: _teamAQuickNameController,
          playerInputController: _teamAPlayerInputController,
          players: _teamAPlayers,
          onAddPlayer: _addPlayerToTeamA,
          onRemovePlayer: _removePlayerFromTeamA,
          modeKeyPrefix: 'team_a',
          isDark: isDark,
        ),

        const SizedBox(height: 16),
        const Center(
          child: CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.lightSecondary,
            child: Text('VS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 16),

        // Team B Card (Opponent Search / Other Teams / Quick)
        _buildTeamBCard(
          myTeams: teams.where((t) => t.id != _teamAId).toList(),
          isDark: isDark,
        ),
      ],
    );
  }

  Widget _buildTeamBCard({
    required List<Team> myTeams,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Text(
                'TEAM B (AWAY / OPPONENT)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: AppColors.info,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: const Key('team_b_mode_select'),
                  label: const Center(child: Text('My teams / search')),
                  selected: _teamBMode == 'select',
                  onSelected: (val) {
                    if (val) setState(() => _teamBMode = 'select');
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: const Key('team_b_mode_quick'),
                  label: const Center(child: Text('Quick team')),
                  selected: _teamBMode == 'quick',
                  onSelected: (val) {
                    if (val) setState(() => _teamBMode = 'quick');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (_teamBMode == 'select') ...[
            if (_teamBId.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.shield_outlined, color: AppColors.info, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _teamBName,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        setState(() {
                          _teamBId = '';
                          _teamBName = '';
                        });
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextField(
              controller: _searchOpponentController,
              decoration: InputDecoration(
                hintText: 'Search opponent teams (min 3 chars)...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchOpponentController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 16),
                        onPressed: () {
                          _searchOpponentController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_searchOpponentController.text.trim().length >= 3) ...[
              const SizedBox(height: 8),
              Consumer(
                builder: (context, ref, _) {
                  final oppAsync = ref.watch(
                    searchOpponentsProvider(_searchOpponentController.text.trim()),
                  );
                  return oppAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.all(8),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                    error: (e, _) => Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text('Search error: $e', style: const TextStyle(fontSize: 12, color: AppColors.destructive)),
                    ),
                    data: (opponents) {
                      if (opponents.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.all(8),
                          child: Text(
                            'No opponent teams found with that name. Use Quick Team instead.',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        );
                      }
                      return Container(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: opponents.length,
                          separatorBuilder: (context, index) => const Divider(height: 1),
                          itemBuilder: (ctx, idx) {
                            final opp = opponents[idx];
                            return ListTile(
                              dense: true,
                              leading: const Icon(Icons.shield_outlined, size: 20),
                              title: Text(opp.name),
                              subtitle: Text(opp.city.isNotEmpty ? opp.city : '${opp.memberCount} players'),
                              onTap: () {
                                setState(() {
                                  _teamBId = opp.id;
                                  _teamBName = opp.name;
                                  _searchOpponentController.clear();
                                });
                              },
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ],
            if (myTeams.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Or select from your other teams:', style: TextStyle(fontSize: 12, color: Colors.grey)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                key: const Key('team_b_select_dropdown'),
                initialValue: _teamBId.isNotEmpty && myTeams.any((t) => t.id == _teamBId) ? _teamBId : null,
                hint: const Text('Select another team of yours'),
                isExpanded: true,
                items: myTeams.map((t) {
                  return DropdownMenuItem(
                    value: t.id,
                    child: Text(t.isQuick ? '${t.name} (Quick)' : t.name),
                  );
                }).toList(),
                onChanged: (id) {
                  if (id != null) {
                    final t = myTeams.firstWhere((e) => e.id == id);
                    setState(() {
                      _teamBId = t.id;
                      _teamBName = t.name;
                    });
                  }
                },
              ),
            ],
          ] else ...[
            TextField(
              key: const Key('team_b_quick_name_field'),
              controller: _teamBQuickNameController,
              decoration: const InputDecoration(
                labelText: 'Team name',
                hintText: 'e.g. Rising Stars',
                prefixIcon: Icon(Icons.shield_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('team_b_quick_player_field'),
                    controller: _teamBPlayerInputController,
                    decoration: const InputDecoration(
                      labelText: 'Add player name',
                      hintText: 'Type player name',
                      prefixIcon: Icon(Icons.person_add_outlined),
                    ),
                    onSubmitted: (_) => _addPlayerToTeamB(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  key: const Key('team_b_quick_add_player_button'),
                  onPressed: _addPlayerToTeamB,
                  child: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (int i = 0; i < _teamBPlayers.length; i++)
                  Chip(
                    label: Text(_teamBPlayers[i]),
                    onDeleted: () => _removePlayerFromTeamB(i),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTeamCard({
    required String teamLabel,
    required Color labelColor,
    required String mode,
    required ValueChanged<String> onModeChanged,
    required String selectedTeamId,
    required ValueChanged<Team> onTeamSelected,
    required List<Team> teams,
    required TextEditingController nameController,
    required TextEditingController playerInputController,
    required List<String> players,
    required VoidCallback onAddPlayer,
    required ValueChanged<int> onRemovePlayer,
    required String modeKeyPrefix,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Text(
                teamLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  color: labelColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Mode switch: "My teams / search" vs "Quick team"
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  key: Key('${modeKeyPrefix}_mode_select'),
                  label: const Center(child: Text('My teams / search')),
                  selected: mode == 'select',
                  onSelected: (val) {
                    if (val) onModeChanged('select');
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  key: Key('${modeKeyPrefix}_mode_quick'),
                  label: const Center(child: Text('Quick team')),
                  selected: mode == 'quick',
                  onSelected: (val) {
                    if (val) onModeChanged('quick');
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (mode == 'select') ...[
            DropdownButtonFormField<String>(
              key: Key('${modeKeyPrefix}_select_dropdown'),
              initialValue: selectedTeamId.isNotEmpty ? selectedTeamId : null,
              hint: Text('Select ${teamLabel.contains("TEAM A") ? "Team A" : "Team B"}'),
              isExpanded: true,
              items: teams.map((t) {
                return DropdownMenuItem(
                  value: t.id,
                  child: Text(t.isQuick ? '${t.name} (Quick)' : t.name),
                );
              }).toList(),
              onChanged: (id) {
                if (id != null) {
                  final t = teams.firstWhere((e) => e.id == id);
                  onTeamSelected(t);
                }
              },
            ),
          ] else ...[
            TextField(
              key: Key('${modeKeyPrefix}_quick_name_field'),
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Team name',
                hintText: 'e.g. Royal Strikers',
                prefixIcon: Icon(Icons.shield_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: Key('${modeKeyPrefix}_quick_player_field'),
                    controller: playerInputController,
                    decoration: const InputDecoration(
                      labelText: 'Add player name',
                      hintText: 'Type player name',
                      prefixIcon: Icon(Icons.person_add_outlined),
                    ),
                    onSubmitted: (_) => onAddPlayer(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  key: Key('${modeKeyPrefix}_quick_add_player_button'),
                  onPressed: onAddPlayer,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Text('Add'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Players: ${players.length} / 15 (min 2)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: players.length < 2
                        ? (isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground)
                        : Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (players.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Add at least 2 players by typing names above.',
                  style: TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                  ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: players.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final pName = entry.value;
                  return Chip(
                    avatar: CircleAvatar(
                      radius: 10,
                      backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
                      child: Text(
                        '${idx + 1}',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ),
                    label: Text(pName),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () => onRemovePlayer(idx),
                  );
                }).toList(),
              ),
          ],
        ],
      ),
    );
  }

  // ── Step 3: Ground & Date ───────────────────────────────────────────
  Widget _buildStep3Ground(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ground & Schedule',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Where and when will this cricket match take place?',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
          ),
        ),
        const SizedBox(height: 20),

        Consumer(
          builder: (context, ref, _) {
            final bookingsAsync = ref.watch(myBookingsProvider);
            return bookingsAsync.maybeWhen(
              data: (bookings) {
                final confirmed = bookings.where((b) => b.status == 'confirmed' || b.status == 'pending').toList();
                if (confirmed.isEmpty) return const SizedBox.shrink();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pick from your bookings:',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: confirmed.map((b) {
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
                            child: ActionChip(
                              avatar: const Icon(Icons.stadium_outlined, size: 16),
                              label: Text('${b.groundName} (${b.date})'),
                              onPressed: () {
                                setState(() {
                                  _groundController.text = b.groundName;
                                  try {
                                    final parts = b.date.split('-');
                                    final tParts = b.startTime.split(':');
                                    _scheduledAt = DateTime(
                                      int.parse(parts[0]),
                                      int.parse(parts[1]),
                                      int.parse(parts[2]),
                                      int.parse(tParts[0]),
                                      int.parse(tParts[1]),
                                    );
                                  } catch (_) {}
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            );
          },
        ),

        TextField(
          controller: _groundController,
          decoration: const InputDecoration(
            labelText: 'Ground / Venue name',
            hintText: 'e.g. Shivaji Park Ground',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(16),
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
              const Text('Scheduled start', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_today_outlined),
                title: Text(
                  '${_scheduledAt.day}/${_scheduledAt.month}/${_scheduledAt.year} at ${_scheduledAt.hour.toString().padLeft(2, '0')}:${_scheduledAt.minute.toString().padLeft(2, '0')}',
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: _scheduledAt,
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (pickedDate != null && mounted) {
                      final pickedTime = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(_scheduledAt),
                      );
                      if (pickedTime != null) {
                        setState(() {
                          _scheduledAt = DateTime(
                            pickedDate.year,
                            pickedDate.month,
                            pickedDate.day,
                            pickedTime.hour,
                            pickedTime.minute,
                          );
                        });
                      }
                    }
                  },
                  child: const Text('Change'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 4: Confirm & Scorer ────────────────────────────────────────
  Widget _buildStep4Review(bool isDark) {
    final user = ref.watch(authStateProvider).value;
    final isUserScorer = user == null ||
        _selectedScorerUid == user.uid ||
        _selectedScorerName == 'Myself';
    final scorerDisplayTitle =
        isUserScorer ? 'Scorer: You' : 'Scorer: $_selectedScorerName';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Confirm & Assign Scorer',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          'Review match setup and verify scorer permissions.',
          style: TextStyle(
            fontSize: 13,
            color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
          ),
        ),
        const SizedBox(height: 20),

        // Summary Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Column(
            children: [
              _SummaryRow(
                icon: Icons.sports_cricket,
                label: 'Teams',
                value: '$_teamAName vs $_teamBName',
              ),
              const Divider(height: 24),
              _SummaryRow(
                icon: Icons.timer_outlined,
                label: 'Format',
                value: '$_selectedFormat · $_overs overs per side',
              ),
              const Divider(height: 24),
              _SummaryRow(
                icon: Icons.sports,
                label: 'Ball',
                value: '$_ballType ball',
              ),
              const Divider(height: 24),
              _SummaryRow(
                icon: Icons.location_on_outlined,
                label: 'Ground',
                value: _groundController.text.trim(),
              ),
              const Divider(height: 24),
              _SummaryRow(
                icon: Icons.edit_note,
                label: 'Scorer',
                value: isUserScorer ? 'You' : _selectedScorerName,
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Scorer Card
        Container(
          padding: const EdgeInsets.all(16),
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
              const Text('Match Scorer', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(
                'Only the designated scorer can record live balls and score. Everyone else can only watch.',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.15),
                  child: const Icon(Icons.edit_note, color: AppColors.lightPrimary),
                ),
                title: Text(
                  scorerDisplayTitle,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: const Text(
                  'Only the scorer can score and everyone else can only watch.',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleNextStep(int currentStep) async {
    if (_isSubmitting) return;

    if (currentStep == 1) {
      final oversError = MatchValidator.validateOvers(_overs);
      if (oversError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(oversError)),
        );
        return;
      }
      ref.read(matchSetupProvider.notifier).setFormat(
            matchType: _selectedFormat,
            overs: _overs,
            ballType: _ballType,
          );
      ref.read(matchSetupProvider.notifier).setStep(2);
    } else if (currentStep == 2) {
      if (_teamAMode == 'quick') {
        final err = MatchValidator.validateQuickTeam(
          name: _teamAQuickNameController.text,
          playerNames: _teamAPlayers,
        );
        if (err != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Team A: $err')),
          );
          return;
        }
      }

      if (_teamBMode == 'quick') {
        final err = MatchValidator.validateQuickTeam(
          name: _teamBQuickNameController.text,
          playerNames: _teamBPlayers,
        );
        if (err != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Team B: $err')),
          );
          return;
        }
      }

      if (_teamAMode == 'quick' && _teamBMode == 'quick') {
        if (_teamAQuickNameController.text.trim().toLowerCase() ==
            _teamBQuickNameController.text.trim().toLowerCase()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Team A and Team B must have different names')),
          );
          return;
        }
      }

      String? currentUid;
      if (_teamAMode == 'quick' || _teamBMode == 'quick') {
        final currentUser = ref.read(authRepositoryProvider).currentUser;
        currentUid =
            currentUser?.uid ?? ref.read(authStateProvider).value?.uid;

        if (currentUid == null || currentUid.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You must be signed in to create quick teams')),
          );
          return;
        }
      }

      setState(() => _isSubmitting = true);
      try {
        if (_teamAMode == 'quick') {
          final quickName = _teamAQuickNameController.text.trim();
          final needsCreate = _teamACreatedQuickId == null ||
              _teamACreatedName != quickName ||
              !listEquals(_teamACreatedPlayers, _teamAPlayers);
          if (needsCreate) {
            final teamA = await ref.read(teamRepositoryProvider).createQuickTeam(
                  name: quickName,
                  adminUid: currentUid!,
                  playerNames: _teamAPlayers,
                );
            _teamACreatedQuickId = teamA.id;
            _teamACreatedName = teamA.name;
            _teamACreatedPlayers = List.from(_teamAPlayers);
            _teamAId = teamA.id;
            _teamAName = teamA.name;
          } else {
            _teamAId = _teamACreatedQuickId!;
            _teamAName = _teamACreatedName!;
          }
        }

        if (_teamBMode == 'quick') {
          final quickName = _teamBQuickNameController.text.trim();
          final needsCreate = _teamBCreatedQuickId == null ||
              _teamBCreatedName != quickName ||
              !listEquals(_teamBCreatedPlayers, _teamBPlayers);
          if (needsCreate) {
            final teamB = await ref.read(teamRepositoryProvider).createQuickTeam(
                  name: quickName,
                  adminUid: currentUid!,
                  playerNames: _teamBPlayers,
                );
            _teamBCreatedQuickId = teamB.id;
            _teamBCreatedName = teamB.name;
            _teamBCreatedPlayers = List.from(_teamBPlayers);
            _teamBId = teamB.id;
            _teamBName = teamB.name;
          } else {
            _teamBId = _teamBCreatedQuickId!;
            _teamBName = _teamBCreatedName!;
          }
        }

        if (!mounted) return;
        final teamsError = MatchValidator.validateTeams(
          teamAId: _teamAId,
          teamBId: _teamBId,
        );
        if (teamsError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(teamsError)),
          );
          return;
        }

        ref.read(matchSetupProvider.notifier).setTeams(
              teamAId: _teamAId,
              teamAName: _teamAName,
              teamBId: _teamBId,
              teamBName: _teamBName,
            );
        ref.read(matchSetupProvider.notifier).setStep(3);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to setup teams: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isSubmitting = false);
      }
    } else if (currentStep == 3) {
      final ground = _groundController.text.trim();
      final groundError = MatchValidator.validateGround(ground);
      if (groundError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(groundError)),
        );
        return;
      }
      ref.read(matchSetupProvider.notifier).setGroundAndDate(
            groundName: ground,
            scheduledAt: _scheduledAt,
          );
      ref.read(matchSetupProvider.notifier).setStep(4);
    } else if (currentStep == 4) {
      ref.read(matchSetupProvider.notifier).setScorer(
            scorerUid: _selectedScorerUid,
            scorerName: _selectedScorerName,
          );
      // Navigate to Playing XI screen
      context.push('/matches/setup/xi');
    }
  }
}

class _StepDots extends StatelessWidget {
  final int step;
  const _StepDots({required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(4, (index) {
        final dotNum = index + 1;
        final isDone = step > dotNum;
        final isCurrent = step == dotNum;
        return Expanded(
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDone || isCurrent
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                ),
                alignment: Alignment.center,
                child: isDone
                    ? const Icon(Icons.check, size: 16, color: Colors.white)
                    : Text(
                        '$dotNum',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: isCurrent ? Colors.white : Colors.grey,
                        ),
                      ),
              ),
              if (index < 3)
                Expanded(
                  child: Container(
                    height: 2,
                    color: isDone
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
