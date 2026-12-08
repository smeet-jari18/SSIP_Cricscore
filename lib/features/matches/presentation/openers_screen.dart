import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_providers.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';

class OpenersScreen extends ConsumerStatefulWidget {
  const OpenersScreen({super.key});

  @override
  ConsumerState<OpenersScreen> createState() => _OpenersScreenState();
}

class _OpenersScreenState extends ConsumerState<OpenersScreen> {
  String _strikerId = '';
  String _nonStrikerId = '';
  String _bowlerId = '';
  bool _creating = false;

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(matchSetupProvider);
    final user = ref.watch(authStateProvider).value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final isBattingTeamA = setup.battingFirstTeamId == setup.teamAId;
    final battingTeamName = isBattingTeamA ? setup.teamAName : setup.teamBName;
    final bowlingTeamName = isBattingTeamA ? setup.teamBName : setup.teamAName;
    final battingTeamId = isBattingTeamA ? setup.teamAId : setup.teamBId;
    final bowlingTeamId = isBattingTeamA ? setup.teamBId : setup.teamAId;
    final battingSelectedIds = isBattingTeamA ? setup.teamAPlayerIds : setup.teamBPlayerIds;
    final bowlingSelectedIds = isBattingTeamA ? setup.teamBPlayerIds : setup.teamAPlayerIds;

    final battingPlayersAsync = ref.watch(teamPlayersProvider(battingTeamId));
    final bowlingPlayersAsync = ref.watch(teamPlayersProvider(bowlingTeamId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Openers'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Opening Players',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Select the two opening batsmen and the opening bowler to begin the match.',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                ),
              ),
              const SizedBox(height: 24),

              // Batting Team Card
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
                    Row(
                      children: [
                        const Icon(Icons.sports_cricket, color: AppColors.lightPrimary, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '$battingTeamName (Batting)',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Striker
                    battingPlayersAsync.when(
                      loading: () => const CircularProgressIndicator(),
                      error: (e, _) => Text('Error: $e'),
                      data: (allPlayers) {
                        final squad = allPlayers.where((p) => battingSelectedIds.contains(p.uid)).toList();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Striker (Facing 1st ball)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _strikerId.isNotEmpty ? _strikerId : null,
                              hint: const Text('Select striker'),
                              isExpanded: true,
                              items: squad.map((p) {
                                return DropdownMenuItem(value: p.uid, child: Text(p.name));
                              }).toList(),
                              onChanged: (id) {
                                setState(() {
                                  _strikerId = id ?? '';
                                  if (_strikerId == _nonStrikerId) {
                                    _nonStrikerId = '';
                                  }
                                });
                              },
                            ),
                            const SizedBox(height: 16),

                            // Non-Striker
                            const Text('Non-Striker', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _nonStrikerId.isNotEmpty ? _nonStrikerId : null,
                              hint: const Text('Select non-striker'),
                              isExpanded: true,
                              items: squad
                                  .where((p) => p.uid != _strikerId)
                                  .map((p) => DropdownMenuItem(value: p.uid, child: Text(p.name)))
                                  .toList(),
                              onChanged: (id) => setState(() => _nonStrikerId = id ?? ''),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Bowling Team Card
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
                    Row(
                      children: [
                        const Icon(Icons.sports, color: AppColors.info, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          '$bowlingTeamName (Bowling)',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    bowlingPlayersAsync.when(
                      loading: () => const CircularProgressIndicator(),
                      error: (e, _) => Text('Error: $e'),
                      data: (allPlayers) {
                        final squad = allPlayers.where((p) => bowlingSelectedIds.contains(p.uid)).toList();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Opening Bowler', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _bowlerId.isNotEmpty ? _bowlerId : null,
                              hint: const Text('Select bowler for Over 1'),
                              isExpanded: true,
                              items: squad.map((p) {
                                return DropdownMenuItem(value: p.uid, child: Text(p.name));
                              }).toList(),
                              onChanged: (id) => setState(() => _bowlerId = id ?? ''),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _creating ? null : () => _startLiveMatch(user?.uid ?? ''),
            child: _creating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Text("Let's play"),
          ),
        ),
      ),
    );
  }

  Future<void> _startLiveMatch(String ownerUid) async {
    final authUser = ref.read(authRepositoryProvider).currentUser;
    final resolvedOwnerUid = ownerUid.isNotEmpty ? ownerUid : (authUser?.uid ?? '');
    if (resolvedOwnerUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please sign in to start a match')),
      );
      return;
    }

    if (_strikerId.isEmpty || _nonStrikerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select both opening batsmen')),
      );
      return;
    }
    if (_strikerId == _nonStrikerId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Striker and Non-striker must be different players')),
      );
      return;
    }
    if (_bowlerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the opening bowler')),
      );
      return;
    }

    setState(() => _creating = true);
    try {
      ref.read(matchSetupProvider.notifier).setOpeners(
            strikerId: _strikerId,
            nonStrikerId: _nonStrikerId,
            bowlerId: _bowlerId,
          );

      final setup = ref.read(matchSetupProvider);
      final repo = ref.read(matchRepositoryProvider);

      final newMatch = setup.toCricketMatch(
        matchId: '',
        ownerUid: resolvedOwnerUid,
      );

      final created = await repo.createMatch(newMatch);

      // Link tournament fixture if match was started from a tournament fixture
      if (setup.tournamentId != null &&
          setup.tournamentId!.isNotEmpty &&
          setup.fixtureId != null &&
          setup.fixtureId!.isNotEmpty) {
        try {
          await FirebaseFirestore.instance
              .collection('tournaments')
              .doc(setup.tournamentId)
              .collection('fixtures')
              .doc(setup.fixtureId)
              .update({
            'status': 'live',
            'match_id': created.id,
          });
        } catch (_) {}
      }

      // Invalidate match streams
      ref.invalidate(liveMatchesProvider);
      ref.invalidate(upcomingMatchesProvider);
      ref.invalidate(completedMatchesProvider);
      ref.invalidate(allMatchesProvider);

      ref.read(matchSetupProvider.notifier).reset();

      if (mounted) {
        context.pushReplacement('/matches/${created.id}/score');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _creating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to start match: $e')),
        );
      }
    }
  }
}
