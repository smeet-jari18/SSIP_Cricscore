import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/matches/models/cricket_match.dart';

class ChangeScorerDialog extends StatefulWidget {
  final CricketMatch match;
  final String currentUserId;

  const ChangeScorerDialog({
    super.key,
    required this.match,
    required this.currentUserId,
  });

  static Future<void> show(BuildContext context, CricketMatch match, String currentUserId) async {
    await showDialog(
      context: context,
      builder: (_) => ChangeScorerDialog(match: match, currentUserId: currentUserId),
    );
  }

  @override
  State<ChangeScorerDialog> createState() => _ChangeScorerDialogState();
}

class _ChangeScorerDialogState extends State<ChangeScorerDialog> {
  String? _selectedUid;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedUid = widget.match.scorerUid;
  }

  @override
  Widget build(BuildContext context) {
    final match = widget.match;
    // Extract candidate scorers: owner + players in squads with valid UIDs
    final Map<String, String> candidateMap = {};

    // 1. Owner
    if (match.ownerUid.isNotEmpty) {
      candidateMap[match.ownerUid] = 'Match Owner';
    }

    // 2. Squad players with valid accounts from players map
    if (match.players != null) {
      for (final entry in match.players!.entries) {
        final pId = entry.key;
        final data = entry.value;
        final isGuest = data['is_guest'] == true || pId.startsWith('guest_');
        final uid = data['uid']?.toString() ?? pId;
        final name = data['name']?.toString() ?? 'Player';

        if (!isGuest && uid.isNotEmpty && !uid.startsWith('guest_')) {
          candidateMap[uid] = name;
        }
      }
    }

    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.swap_horiz, color: AppColors.lightPrimary),
          SizedBox(width: 8),
          Text('Change Scorer'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select an eligible team member or owner to transfer live scoring responsibilities:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ...candidateMap.entries.map((cand) {
              final isCurrent = cand.key == widget.match.scorerUid;
              final isSelected = cand.key == _selectedUid;
              return ListTile(
                leading: Icon(
                  isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: isSelected ? AppColors.lightPrimary : Colors.grey,
                ),
                title: Text(
                  cand.value,
                  style: TextStyle(
                    fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: isCurrent ? const Text('Current Scorer', style: TextStyle(fontSize: 11, color: AppColors.success)) : null,
                onTap: _isLoading
                    ? null
                    : () {
                        setState(() => _selectedUid = cand.key);
                      },
              );
            }),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: (_isLoading || _selectedUid == null || _selectedUid == widget.match.scorerUid)
              ? null
              : () => _applyTransfer(context),
          child: _isLoading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Transfer Scorer'),
        ),
      ],
    );
  }

  Future<void> _applyTransfer(BuildContext context) async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('matches')
          .doc(widget.match.id)
          .update({
        'scorer_uid': _selectedUid,
      });

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Scorer transferred successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to transfer scorer: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    }
  }
}
