import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

class ExtrasPickerSheet extends StatelessWidget {
  final ExtraType extraType;
  final Function({
    required int runsBat,
    required ExtraType extraType,
    required int extraRuns,
  }) onSelected;

  const ExtrasPickerSheet({
    super.key,
    required this.extraType,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    switch (extraType) {
      case ExtraType.wide:
        return _buildWideSheet(context);
      case ExtraType.noBall:
        return _buildNoBallSheet(context);
      case ExtraType.bye:
        return _buildByesSheet(context, 'Bye', ExtraType.bye);
      case ExtraType.legBye:
        return _buildByesSheet(context, 'Leg Bye', ExtraType.legBye);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildWideSheet(BuildContext context) {
    final options = [
      {'label': 'Wide (1 run)', 'total': 1},
      {'label': 'Wide + 1 (2 runs)', 'total': 2},
      {'label': 'Wide + 2 (3 runs)', 'total': 3},
      {'label': 'Wide + 3 (4 runs)', 'total': 4},
      {'label': 'Wide + 4 (5 runs)', 'total': 5},
    ];

    return _SheetContainer(
      title: 'Wide Ball Runs',
      subtitle: 'Includes 1 penalty run automatically',
      children: options.map((opt) {
        final total = opt['total'] as int;
        return _OptionTile(
          title: opt['label'] as String,
          onTap: () {
            if (Navigator.canPop(context)) Navigator.pop(context);
            onSelected(
              runsBat: 0,
              extraType: ExtraType.wide,
              extraRuns: total,
            );
          },
        );
      }).toList(),
    );
  }

  Widget _buildNoBallSheet(BuildContext context) {
    final options = [
      {'label': 'No ball (1 run)', 'runsBat': 0, 'extraRuns': 1},
      {'label': 'No ball + 1 off bat (2 runs)', 'runsBat': 1, 'extraRuns': 1},
      {'label': 'No ball + 2 off bat (3 runs)', 'runsBat': 2, 'extraRuns': 1},
      {'label': 'No ball + 3 off bat (4 runs)', 'runsBat': 3, 'extraRuns': 1},
      {'label': 'No ball + 4 off bat (5 runs)', 'runsBat': 4, 'extraRuns': 1},
      {'label': 'No ball + 6 off bat (7 runs)', 'runsBat': 6, 'extraRuns': 1},
      {'label': 'No ball + 1 bye (2 runs)', 'runsBat': 0, 'extraRuns': 2},
      {'label': 'No ball + 4 byes (5 runs)', 'runsBat': 0, 'extraRuns': 5},
    ];

    return _SheetContainer(
      title: 'No Ball Runs',
      subtitle: 'Grants Free Hit on next delivery',
      children: options.map((opt) {
        return _OptionTile(
          title: opt['label'] as String,
          onTap: () {
            if (Navigator.canPop(context)) Navigator.pop(context);
            onSelected(
              runsBat: opt['runsBat'] as int,
              extraType: ExtraType.noBall,
              extraRuns: opt['extraRuns'] as int,
            );
          },
        );
      }).toList(),
    );
  }

  Widget _buildByesSheet(BuildContext context, String typeLabel, ExtraType type) {
    // Exactly 1 to 4 runs. 0 is not offered.
    final runs = [1, 2, 3, 4];

    return _SheetContainer(
      title: '$typeLabel Runs',
      subtitle: 'Runs go to team extras, not credited to batsman or bowler',
      children: runs.map((r) {
        return _OptionTile(
          title: '$r $typeLabel${r > 1 ? 's' : ''}',
          onTap: () {
            if (Navigator.canPop(context)) Navigator.pop(context);
            onSelected(
              runsBat: 0,
              extraType: type,
              extraRuns: r,
            );
          },
        );
      }).toList(),
    );
  }
}

class _SheetContainer extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _SheetContainer({
    required this.title,
    required this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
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
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
              ),
            ),
            const SizedBox(height: 16),
            ...children,
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  final String title;
  final VoidCallback onTap;

  const _OptionTile({
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        tileColor: isDark ? Colors.white.withValues(alpha: 0.03) : AppColors.lightSecondary,
        title: Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onTap,
      ),
    );
  }
}
