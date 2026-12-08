import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

class WicketSheet extends StatefulWidget {
  final String strikerId;
  final String nonStrikerId;
  final List<String> battingSquad;
  final List<String> fieldingSquad;
  final Map<String, String> playerNames;
  final bool isFreeHit;
  final Function({
    required WicketEvent wicket,
    required String? newBatterId,
  }) onWicketConfirmed;

  const WicketSheet({
    super.key,
    required this.strikerId,
    required this.nonStrikerId,
    required this.battingSquad,
    required this.fieldingSquad,
    required this.playerNames,
    this.isFreeHit = false,
    required this.onWicketConfirmed,
  });

  @override
  State<WicketSheet> createState() => _WicketSheetState();
}

class _WicketSheetState extends State<WicketSheet> {
  WicketType _selectedType = WicketType.bowled;
  late String _outPlayerId;
  String? _fielderId;
  bool _batsmenCrossed = false;
  int _runOutRuns = 0;
  String? _newBatterId;

  @override
  void initState() {
    super.initState();
    _outPlayerId = widget.strikerId;
    if (widget.isFreeHit) {
      _selectedType = WicketType.runOut;
    }
  }

  String _displayName(String id, {String fallback = 'Player'}) {
    final rawName = widget.playerNames[id];
    if (rawName != null && rawName.trim().isNotEmpty && !rawName.startsWith('guest_')) {
      return rawName.trim();
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Filter available next batsmen from batting squad
    final availableNextBatsmen = widget.battingSquad.where((pId) {
      return pId != widget.strikerId && pId != widget.nonStrikerId;
    }).toList();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Wicket Fall',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (widget.isFreeHit)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'FREE HIT: Run out only',
                        style: TextStyle(
                          color: AppColors.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Dismissal Type Selector
              const Text(
                'Dismissal Type',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (!widget.isFreeHit) ...[
                    _typeChip('Bowled', WicketType.bowled),
                    _typeChip('Caught', WicketType.caught),
                    _typeChip('LBW', WicketType.lbw),
                    _typeChip('Stumped', WicketType.stumped),
                    _typeChip('Hit Wicket', WicketType.hitWicket),
                  ],
                  _typeChip('Run Out', WicketType.runOut),
                  _typeChip('Retired Hurt', WicketType.retiredHurt),
                ],
              ),
              const SizedBox(height: 18),

              // Who is out? (for run out / retired hurt)
              if (_selectedType == WicketType.runOut || _selectedType == WicketType.retiredHurt) ...[
                const Text(
                  'Dismissed Batsman',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _playerChoiceTile(
                        title: '${_displayName(widget.strikerId, fallback: 'Striker')} (Striker)',
                        isSelected: _outPlayerId == widget.strikerId,
                        onTap: () => setState(() => _outPlayerId = widget.strikerId),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _playerChoiceTile(
                        title: '${_displayName(widget.nonStrikerId, fallback: 'Non-striker')} (Non-striker)',
                        isSelected: _outPlayerId == widget.nonStrikerId,
                        onTap: () => setState(() => _outPlayerId = widget.nonStrikerId),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],

              // Run out runs completed
              if (_selectedType == WicketType.runOut) ...[
                const Text(
                  'Runs Completed Before Run Out',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [0, 1, 2, 3].map((r) {
                    final sel = _runOutRuns == r;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: InkWell(
                          onTap: () => setState(() => _runOutRuns = r),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: sel
                                  ? (isDark ? AppColors.darkPrimary.withValues(alpha: 0.3) : AppColors.lightPrimary.withValues(alpha: 0.15))
                                  : (isDark ? AppColors.darkCard : AppColors.lightSecondary),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: sel
                                    ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                                    : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                              ),
                            ),
                            child: Text(
                              '$r',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: sel
                                    ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],

              // Batsmen crossed toggle (for caught)
              if (_selectedType == WicketType.caught) ...[
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Did the batsmen cross?',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'New batsman will be at non-striker end if crossed',
                    style: TextStyle(fontSize: 12),
                  ),
                  value: _batsmenCrossed,
                  onChanged: (v) => setState(() => _batsmenCrossed = v),
                ),
                const SizedBox(height: 8),
              ],

              // Fielder Selector (if caught / run out / stumped)
              if (_selectedType == WicketType.caught ||
                  _selectedType == WicketType.runOut ||
                  _selectedType == WicketType.stumped) ...[
                const Text(
                  'Fielder Involved',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _fielderId,
                  decoration: InputDecoration(
                    hintText: 'Select fielder...',
                    filled: true,
                    fillColor: isDark ? AppColors.darkCard : AppColors.lightSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  items: widget.fieldingSquad.map((fId) {
                    final name = _displayName(fId);
                    return DropdownMenuItem(value: fId, child: Text(name));
                  }).toList(),
                  onChanged: (v) => setState(() => _fielderId = v),
                ),
                const SizedBox(height: 16),
              ],

              // Next Batsman Picker
              if (availableNextBatsmen.isNotEmpty) ...[
                const Text(
                  'Next Batsman',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _newBatterId,
                  decoration: InputDecoration(
                    hintText: 'Select incoming batsman...',
                    filled: true,
                    fillColor: isDark ? AppColors.darkCard : AppColors.lightSecondary,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                      ),
                    ),
                  ),
                  items: availableNextBatsmen.map((bId) {
                    final name = _displayName(bId);
                    return DropdownMenuItem(value: bId, child: Text(name));
                  }).toList(),
                  onChanged: (v) => setState(() => _newBatterId = v),
                ),
                const SizedBox(height: 20),
              ],

              // Confirm button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.destructive,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    final wicket = WicketEvent(
                      type: _selectedType,
                      playerOutId: _outPlayerId,
                      fielderId: _fielderId,
                      batsmenCrossed: _batsmenCrossed,
                      runOutCompletedRuns: _runOutRuns,
                    );
                    Navigator.pop(context);
                    widget.onWicketConfirmed(
                      wicket: wicket,
                      newBatterId: _newBatterId,
                    );
                  },
                  child: const Text(
                    'Confirm Wicket',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeChip(String label, WicketType type) {
    final sel = _selectedType == type;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ChoiceChip(
      label: Text(label),
      selected: sel,
      selectedColor: AppColors.destructive.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        color: sel ? AppColors.destructive : (isDark ? Colors.white70 : Colors.black87),
        fontWeight: sel ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => setState(() {
        _selectedType = type;
        if (type != WicketType.runOut && type != WicketType.retiredHurt) {
          _outPlayerId = widget.strikerId;
        }
      }),
    );
  }

  Widget _playerChoiceTile({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? AppColors.darkPrimary.withValues(alpha: 0.25) : AppColors.lightPrimary.withValues(alpha: 0.12))
              : (isDark ? AppColors.darkCard : AppColors.lightSecondary),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected
                ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected
                ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                : null,
          ),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
