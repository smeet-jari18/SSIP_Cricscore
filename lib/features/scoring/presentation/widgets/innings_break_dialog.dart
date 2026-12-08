import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

class InningsBreakDialog extends StatefulWidget {
  final ScoringState state;
  final String teamAName;
  final String teamBName;
  final List<String> teamASquad;
  final List<String> teamBSquad;
  final Map<String, String> playerNames;
  final Function({
    required String strikerId,
    required String nonStrikerId,
    required String bowlerId,
  }) onStartSecondInnings;

  const InningsBreakDialog({
    super.key,
    required this.state,
    required this.teamAName,
    required this.teamBName,
    required this.teamASquad,
    required this.teamBSquad,
    required this.playerNames,
    required this.onStartSecondInnings,
  });

  @override
  State<InningsBreakDialog> createState() => _InningsBreakDialogState();
}

class _InningsBreakDialogState extends State<InningsBreakDialog> {
  String? _strikerId;
  String? _nonStrikerId;
  String? _bowlerId;

  @override
  void initState() {
    super.initState();
    // Default 2nd innings batting team is the bowling team from 1st innings
    final secondBattingSquad = widget.state.bowlingTeamId == widget.teamASquad.firstOrNull
        ? widget.teamASquad
        : widget.teamBSquad;
    final secondBowlingSquad = secondBattingSquad == widget.teamASquad
        ? widget.teamBSquad
        : widget.teamASquad;

    if (secondBattingSquad.isNotEmpty) {
      _strikerId = secondBattingSquad.first;
      if (secondBattingSquad.length > 1) {
        _nonStrikerId = secondBattingSquad[1];
      }
    }
    if (secondBowlingSquad.isNotEmpty) {
      _bowlerId = secondBowlingSquad.first;
    }
  }

  String _displayName(String id) {
    final rawName = widget.playerNames[id];
    if (rawName != null && rawName.trim().isNotEmpty && !rawName.startsWith('guest_')) {
      return rawName.trim();
    }
    return 'Player';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final target = widget.state.totalRuns + 1;

    final secondBattingSquad = widget.state.bowlingTeamId == widget.teamASquad.firstOrNull
        ? widget.teamASquad
        : widget.teamBSquad;
    final secondBowlingSquad = secondBattingSquad == widget.teamASquad
        ? widget.teamBSquad
        : widget.teamASquad;

    return PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: isDark ? AppColors.darkCard : AppColors.lightCard,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    'Innings 1 Complete',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: isDark ? AppGradients.pitchDark : AppGradients.hero,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '1st Innings: ${widget.state.totalRuns}/${widget.state.wickets} (${widget.state.oversDisplay} ov)',
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Target: $target runs from ${widget.state.maxOvers} overs',
                        textAlign: TextAlign.center,
                        softWrap: true,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Select 2nd Innings Openers',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // Striker
                const Text('Striker', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: _strikerId,
                  items: secondBattingSquad.map((id) {
                    final name = _displayName(id);
                    return DropdownMenuItem(value: id, child: Text(name));
                  }).toList(),
                  onChanged: (v) => setState(() => _strikerId = v),
                ),
                const SizedBox(height: 10),

                // Non-striker
                const Text('Non-striker', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: _nonStrikerId,
                  items: secondBattingSquad.map((id) {
                    final name = _displayName(id);
                    return DropdownMenuItem(value: id, child: Text(name));
                  }).toList(),
                  onChanged: (v) => setState(() => _nonStrikerId = v),
                ),
                const SizedBox(height: 10),

                // Bowler
                const Text('Opening Bowler', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  initialValue: _bowlerId,
                  items: secondBowlingSquad.map((id) {
                    final name = _displayName(id);
                    return DropdownMenuItem(value: id, child: Text(name));
                  }).toList(),
                  onChanged: (v) => setState(() => _bowlerId = v),
                ),
                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      if (_strikerId == null ||
                          _nonStrikerId == null ||
                          _bowlerId == null ||
                          _strikerId == _nonStrikerId) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please select unique openers and bowler')),
                        );
                        return;
                      }
                      Navigator.pop(context);
                      widget.onStartSecondInnings(
                        strikerId: _strikerId!,
                        nonStrikerId: _nonStrikerId!,
                        bowlerId: _bowlerId!,
                      );
                    },
                    child: const Text(
                      'Start 2nd Innings',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
