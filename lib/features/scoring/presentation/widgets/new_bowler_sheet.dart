import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';

class NewBowlerSheet extends StatelessWidget {
  final String? previousBowlerId;
  final List<String> fieldingSquad;
  final Map<String, String> playerNames;
  final ValueChanged<String> onBowlerSelected;

  const NewBowlerSheet({
    super.key,
    this.previousBowlerId,
    required this.fieldingSquad,
    required this.playerNames,
    required this.onBowlerSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: false, // Non-dismissible: Must select a new bowler to continue
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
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
              const Row(
                children: [
                  Icon(Icons.sports_cricket, color: AppColors.lightPrimary),
                  SizedBox(width: 8),
                  Text(
                    'Over Complete · Select New Bowler',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Previous bowler cannot bowl two consecutive overs.',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark
                      ? AppColors.darkMutedForeground
                      : AppColors.lightMutedForeground,
                ),
              ),
              const SizedBox(height: 16),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: fieldingSquad.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final bowlerId = fieldingSquad[index];
                    final rawName = playerNames[bowlerId];
                    final name = (rawName != null && rawName.trim().isNotEmpty && !rawName.startsWith('guest_'))
                        ? rawName.trim()
                        : 'Player';
                    final isPrevious = bowlerId == previousBowlerId;

                    return ListTile(
                      enabled: !isPrevious,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                        ),
                      ),
                      tileColor: isPrevious
                          ? (isDark ? Colors.white.withValues(alpha: 0.02) : Colors.black.withValues(alpha: 0.03))
                          : (isDark ? Colors.white.withValues(alpha: 0.05) : AppColors.lightSecondary),
                      title: Text(
                        name,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isPrevious ? Colors.grey : null,
                        ),
                      ),
                      subtitle: isPrevious
                          ? const Text(
                              'Just bowled previous over',
                              style: TextStyle(fontSize: 11, color: Colors.grey),
                            )
                          : null,
                      trailing: isPrevious
                          ? const Icon(Icons.block, size: 18, color: Colors.grey)
                          : const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: isPrevious
                          ? null
                          : () {
                              Navigator.pop(context);
                              onBowlerSelected(bowlerId);
                            },
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
