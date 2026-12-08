import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/tournaments/domain/tournament_models.dart';
import 'package:cricscore_flutter/features/tournaments/presentation/tournament_providers.dart';

class CreateTournamentWizardScreen extends ConsumerStatefulWidget {
  const CreateTournamentWizardScreen({super.key});

  @override
  ConsumerState<CreateTournamentWizardScreen> createState() =>
      _CreateTournamentWizardScreenState();
}

class _CreateTournamentWizardScreenState
    extends ConsumerState<CreateTournamentWizardScreen> {
  int _currentStep = 0;
  bool _isSubmitting = false;

  // Step 1: Details
  final _nameController = TextEditingController();
  final _shortNameController = TextEditingController();
  final _locationController = TextEditingController(text: 'Local Cricket Ground');
  final _rulesController = TextEditingController(
    text: 'Standard cricket rules apply. 20 overs per side. All-out innings use full 20 overs for NRR.',
  );
  DateTime _startDate = DateTime.now().add(const Duration(days: 3));
  DateTime _endDate = DateTime.now().add(const Duration(days: 10));
  String _visibility = 'public';

  // Step 2: Format & Rules
  String _format = 'round_robin'; // 'round_robin' | 'knockout' | 'group_stage_knockout'
  int _overs = 20;
  String _ballType = 'tennis';
  final String _matchType = 'T20';
  bool _doubleRoundRobin = false;
  int _qualifiersCount = 4;
  int _groupsCount = 2;
  int _winPoints = 2;
  int _tiePoints = 1;
  int _noResultPoints = 1;
  int _lossPoints = 0;

  // Step 3: Teams
  final List<({String teamId, String teamName, String? group, int? seed})> _teams = [];
  final _quickTeamNameController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _shortNameController.dispose();
    _locationController.dispose();
    _rulesController.dispose();
    _quickTeamNameController.dispose();
    super.dispose();
  }

  void _addQuickTeam() {
    final name = _quickTeamNameController.text.trim();
    if (name.isEmpty) return;

    final id = 'team_q_${DateTime.now().millisecondsSinceEpoch}_${_teams.length + 1}';
    setState(() {
      _teams.add((
        teamId: id,
        teamName: name,
        group: _format == 'group_stage_knockout' ? (_teams.length % 2 == 0 ? 'A' : 'B') : null,
        seed: _teams.length + 1,
      ));
      _quickTeamNameController.clear();
    });
  }

  String _generateJoinCode() {
    const chars = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    final rand = DateTime.now().microsecondsSinceEpoch;
    final buffer = StringBuffer();
    for (int i = 0; i < 6; i++) {
      buffer.write(chars[(rand + i * 17) % chars.length]);
    }
    return buffer.toString();
  }

  Future<void> _submitTournament() async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be signed in to create a tournament')),
      );
      return;
    }

    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a tournament name')),
      );
      return;
    }

    if (_teams.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add at least 2 teams to the tournament')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final repo = ref.read(tournamentRepositoryProvider);
      final tournamentId = 'tourn_${const Uuid().v4().substring(0, 8)}';
      final joinCode = _generateJoinCode();

      final tournament = Tournament(
        id: tournamentId,
        name: _nameController.text.trim(),
        shortName: _shortNameController.text.trim(),
        location: _locationController.text.trim(),
        startDate: _startDate,
        endDate: _endDate,
        format: _format,
        overs: _overs,
        ballType: _ballType,
        matchType: _matchType,
        pointsConfig: TournamentPointsConfig(
          win: _winPoints,
          tie: _tiePoints,
          noResult: _noResultPoints,
          loss: _lossPoints,
        ),
        qualifiersCount: _qualifiersCount,
        groupsCount: _groupsCount,
        doubleRoundRobin: _doubleRoundRobin,
        organizerUid: user.uid,
        adminUids: [user.uid],
        status: 'draft',
        teamIds: _teams.map((t) => t.teamId).toList(),
        visibility: _visibility,
        joinCode: joinCode,
        rulesText: _rulesController.text.trim(),
        createdAt: DateTime.now(),
      );

      final created = await repo.createTournament(tournament);

      // Add each team to the teams subcollection
      for (final t in _teams) {
        await repo.addTeam(
          created.id,
          TournamentTeam(
            teamId: t.teamId,
            teamName: t.teamName,
            group: t.group,
            seed: t.seed,
            status: 'joined',
            registeredBy: user.uid,
            createdAt: DateTime.now(),
          ),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tournament created successfully!')),
        );
        context.pushReplacement('/tournaments/${created.id}');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to create tournament: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('New Tournament', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: Stepper(
        type: StepperType.horizontal,
        currentStep: _currentStep,
        onStepContinue: () {
          if (_currentStep < 3) {
            if (_currentStep == 0 && _nameController.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Tournament name is required')),
              );
              return;
            }
            if (_currentStep == 2 && _teams.length < 2) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Please add at least 2 teams')),
              );
              return;
            }
            setState(() => _currentStep += 1);
          } else {
            _submitTournament();
          }
        },
        onStepCancel: () {
          if (_currentStep > 0) {
            setState(() => _currentStep -= 1);
          } else {
            context.pop();
          }
        },
        controlsBuilder: (context, details) {
          final isLast = _currentStep == 3;
          return Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.lightPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: _isSubmitting ? null : details.onStepContinue,
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : Text(isLast ? 'Create Tournament' : 'Continue'),
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _isSubmitting ? null : details.onStepCancel,
                  child: Text(_currentStep == 0 ? 'Cancel' : 'Back'),
                ),
              ],
            ),
          );
        },
        steps: [
          Step(
            title: const Text('Details'),
            isActive: _currentStep >= 0,
            state: _currentStep > 0 ? StepState.complete : StepState.indexed,
            content: _buildStep1Details(),
          ),
          Step(
            title: const Text('Format'),
            isActive: _currentStep >= 1,
            state: _currentStep > 1 ? StepState.complete : StepState.indexed,
            content: _buildStep2Format(),
          ),
          Step(
            title: const Text('Teams'),
            isActive: _currentStep >= 2,
            state: _currentStep > 2 ? StepState.complete : StepState.indexed,
            content: _buildStep3Teams(),
          ),
          Step(
            title: const Text('Review'),
            isActive: _currentStep >= 3,
            state: StepState.indexed,
            content: _buildStep4Review(),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1Details() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: 'Tournament Name *',
            hintText: 'e.g. Mumbai Premier League 2026',
            prefixIcon: Icon(Icons.emoji_events_outlined),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _shortNameController,
          decoration: const InputDecoration(
            labelText: 'Short Name / Acronym',
            hintText: 'e.g. MPL 2026',
            prefixIcon: Icon(Icons.short_text),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _locationController,
          decoration: const InputDecoration(
            labelText: 'Location / Main Venue',
            hintText: 'e.g. Shivaji Park, Mumbai',
            prefixIcon: Icon(Icons.location_on_outlined),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Start Date', style: TextStyle(fontSize: 13, color: Colors.grey)),
                subtitle: Text(DateFormat('dd MMM yyyy').format(_startDate)),
                trailing: const Icon(Icons.calendar_today, size: 18),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _startDate,
                    firstDate: DateTime.now().subtract(const Duration(days: 30)),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => _startDate = picked);
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('End Date', style: TextStyle(fontSize: 13, color: Colors.grey)),
                subtitle: Text(DateFormat('dd MMM yyyy').format(_endDate)),
                trailing: const Icon(Icons.calendar_today, size: 18),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _endDate,
                    firstDate: _startDate,
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) setState(() => _endDate = picked);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _visibility,
          decoration: const InputDecoration(labelText: 'Visibility', prefixIcon: Icon(Icons.visibility_outlined)),
          items: const [
            DropdownMenuItem(value: 'public', child: Text('Public (Listed on app)')),
            DropdownMenuItem(value: 'private', child: Text('Private (Join code only)')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _visibility = val);
          },
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _rulesController,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Tournament Rules',
            hintText: 'Add tournament guidelines, tiebreaker rules, etc.',
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Format() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Format', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _format,
          decoration: const InputDecoration(prefixIcon: Icon(Icons.category_outlined)),
          items: const [
            DropdownMenuItem(value: 'round_robin', child: Text('Round Robin (League)')),
            DropdownMenuItem(value: 'knockout', child: Text('Knockout (Bracket)')),
            DropdownMenuItem(value: 'group_stage_knockout', child: Text('Group Stage + Knockout')),
          ],
          onChanged: (val) {
            if (val != null) setState(() => _format = val);
          },
        ),
        if (_format == 'round_robin') ...[
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Double Round Robin (Home & Away)'),
            value: _doubleRoundRobin,
            onChanged: (val) => setState(() => _doubleRoundRobin = val),
          ),
        ],
        if (_format == 'group_stage_knockout') ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _groupsCount,
                  decoration: const InputDecoration(labelText: 'Groups Count'),
                  items: const [
                    DropdownMenuItem(value: 2, child: Text('2 Groups')),
                    DropdownMenuItem(value: 4, child: Text('4 Groups')),
                  ],
                  onChanged: (val) => setState(() => _groupsCount = val ?? 2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _qualifiersCount,
                  decoration: const InputDecoration(labelText: 'Qualifiers to Knockout'),
                  items: const [
                    DropdownMenuItem(value: 2, child: Text('Top 2 (Final)')),
                    DropdownMenuItem(value: 4, child: Text('Top 4 (Semi-Finals)')),
                    DropdownMenuItem(value: 8, child: Text('Top 8 (Quarter-Finals)')),
                  ],
                  onChanged: (val) => setState(() => _qualifiersCount = val ?? 4),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        const Text('Match Rules', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  initialValue: _overs,
                  decoration: const InputDecoration(labelText: 'Overs per side'),
                  items: const [
                    DropdownMenuItem(value: 10, child: Text('10 Overs (T10)')),
                    DropdownMenuItem(value: 20, child: Text('20 Overs (T20)')),
                    DropdownMenuItem(value: 50, child: Text('50 Overs (ODI)')),
                  ],
                  onChanged: (val) => setState(() => _overs = val ?? 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _ballType,
                  decoration: const InputDecoration(labelText: 'Ball Type'),
                  items: const [
                    DropdownMenuItem(value: 'tennis', child: Text('Tennis')),
                    DropdownMenuItem(value: 'leather', child: Text('Leather')),
                  ],
                  onChanged: (val) => setState(() => _ballType = val ?? 'tennis'),
                ),
              ),
            ],
        ),
        const SizedBox(height: 16),
        const Text('Points Config (Standings)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        Row(
          children: [
            _pointsField('Win', _winPoints, (v) => setState(() => _winPoints = v)),
            const SizedBox(width: 8),
            _pointsField('Tie', _tiePoints, (v) => setState(() => _tiePoints = v)),
            const SizedBox(width: 8),
            _pointsField('No Result', _noResultPoints, (v) => setState(() => _noResultPoints = v)),
            const SizedBox(width: 8),
            _pointsField('Loss', _lossPoints, (v) => setState(() => _lossPoints = v)),
          ],
        ),
      ],
    );
  }

  Widget _pointsField(String label, int val, ValueChanged<int> onChanged) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          DropdownButtonFormField<int>(
            initialValue: val,
            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
            items: [0, 1, 2, 3, 4].map((i) => DropdownMenuItem(value: i, child: Text('$i'))).toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Teams() {
    final myTeamsAsync = ref.watch(allTeamsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Participating Teams (Min 2)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 4),
        const Text(
          'Add teams participating in this tournament. You can pick from your teams or create quick teams.',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 14),

        // Add Quick Team Inline
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _quickTeamNameController,
                decoration: const InputDecoration(
                  labelText: 'Quick Team Name',
                  hintText: 'e.g. Royal Challengers',
                  prefixIcon: Icon(Icons.add_moderator),
                ),
                onSubmitted: (_) => _addQuickTeam(),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _addQuickTeam,
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Add'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Pick from My Teams
        myTeamsAsync.when(
          data: (myTeams) {
            if (myTeams.isEmpty) return const SizedBox.shrink();
            final available = myTeams.where((t) => !_teams.any((added) => added.teamId == t.id)).toList();
            if (available.isEmpty) return const SizedBox.shrink();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Pick from My Teams:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: available.map((team) {
                    return ActionChip(
                      avatar: const Icon(Icons.add, size: 16),
                      label: Text(team.name),
                      onPressed: () {
                        setState(() {
                          _teams.add((
                            teamId: team.id,
                            teamName: team.name,
                            group: _format == 'group_stage_knockout' ? (_teams.length % 2 == 0 ? 'A' : 'B') : null,
                            seed: _teams.length + 1,
                          ));
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
            );
          },
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),

        // Added Teams List
        const Divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Teams in Tournament (${_teams.length})', style: const TextStyle(fontWeight: FontWeight.bold)),
            if (_teams.length < 2)
              const Text('Add at least 2 teams', style: TextStyle(color: Colors.red, fontSize: 12)),
          ],
        ),
        const SizedBox(height: 8),
        if (_teams.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text('No teams added yet. Add a quick team or pick from your teams above.',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          )
        else
          ..._teams.asMap().entries.map((entry) {
            final idx = entry.key;
            final t = entry.value;
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.lightPrimary.withValues(alpha: 0.15),
                  child: Text('${idx + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                title: Text(t.teamName, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  _format == 'group_stage_knockout'
                      ? 'Group ${t.group ?? "A"} • Seed ${t.seed ?? (idx + 1)}'
                      : 'Seed ${t.seed ?? (idx + 1)}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => setState(() => _teams.removeAt(idx)),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildStep4Review() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review Tournament Details', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 12),
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _reviewRow('Tournament Name', _nameController.text.trim()),
                if (_shortNameController.text.trim().isNotEmpty)
                  _reviewRow('Short Name', _shortNameController.text.trim()),
                _reviewRow('Location', _locationController.text.trim()),
                _reviewRow('Dates',
                    '${DateFormat('dd MMM').format(_startDate)} - ${DateFormat('dd MMM yyyy').format(_endDate)}'),
                _reviewRow('Format', _format.replaceAll('_', ' ').toUpperCase()),
                _reviewRow('Match Overs', '$_overs Overs ($_ballType ball)'),
                _reviewRow('Points System', 'W: $_winPoints, T: $_tiePoints, NR: $_noResultPoints, L: $_lossPoints'),
                _reviewRow('Teams Count', '${_teams.length} teams'),
                _reviewRow('Visibility', _visibility.toUpperCase()),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Note: Fixtures will be generated in the next screen where you can review, edit match times, and start matches.',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
