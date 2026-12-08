import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class ScoringKeypad extends StatelessWidget {
  final ValueChanged<int> onRunsPressed;
  final VoidCallback onWidePressed;
  final VoidCallback onNoBallPressed;
  final VoidCallback onByePressed;
  final VoidCallback onLegByePressed;
  final VoidCallback onWicketPressed;
  final VoidCallback onUndoPressed;
  final bool isFreeHit;
  final bool isEnabled;

  const ScoringKeypad({
    super.key,
    required this.onRunsPressed,
    required this.onWidePressed,
    required this.onNoBallPressed,
    required this.onByePressed,
    required this.onLegByePressed,
    required this.onWicketPressed,
    required this.onUndoPressed,
    this.isFreeHit = false,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    final wicketLabel = l10n?.cricketWicket ?? 'Wicket';
    final wideLabel = l10n?.cricketWide ?? 'Wide';
    final noBallLabel = l10n?.cricketNoBall ?? 'No ball';
    final byeLabel = l10n?.cricketBye ?? 'Bye';
    final legByeLabel = l10n?.cricketLegBye ?? 'Leg bye';
    final undoLabel = 'Undo';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Dot, 1, 2, 3
          Row(
            children: [
              _buildBtn(context, '0', isDark, isEnabled ? () => onRunsPressed(0) : null, isMuted: true, enabled: isEnabled, semanticLabel: '0 runs, dot ball'),
              const SizedBox(width: 8),
              _buildBtn(context, '1', isDark, isEnabled ? () => onRunsPressed(1) : null, enabled: isEnabled, semanticLabel: '1 run'),
              const SizedBox(width: 8),
              _buildBtn(context, '2', isDark, isEnabled ? () => onRunsPressed(2) : null, enabled: isEnabled, semanticLabel: '2 runs'),
              const SizedBox(width: 8),
              _buildBtn(context, '3', isDark, isEnabled ? () => onRunsPressed(3) : null, enabled: isEnabled, semanticLabel: '3 runs'),
            ],
          ),
          const SizedBox(height: 8),

          // Row 2: 4, 6, Wicket, Undo
          Row(
            children: [
              _buildBtn(
                context,
                '4',
                isDark,
                isEnabled ? () => onRunsPressed(4) : null,
                accentColor: AppColors.fourBoundary,
                isBold: true,
                enabled: isEnabled,
                semanticLabel: 'Four runs, boundary',
              ),
              const SizedBox(width: 8),
              _buildBtn(
                context,
                '6',
                isDark,
                isEnabled ? () => onRunsPressed(6) : null,
                accentColor: AppColors.sixMaximum,
                isBold: true,
                enabled: isEnabled,
                semanticLabel: 'Six runs, maximum',
              ),
              const SizedBox(width: 8),
              _buildBtn(
                context,
                wicketLabel,
                isDark,
                isEnabled ? onWicketPressed : null,
                accentColor: AppColors.destructive,
                isBold: true,
                enabled: isEnabled,
                semanticLabel: 'Wicket fell',
              ),
              const SizedBox(width: 8),
              _buildBtn(
                context,
                undoLabel,
                isDark,
                onUndoPressed,
                icon: Icons.undo,
                isSecondary: true,
                enabled: true,
                semanticLabel: 'Undo last ball',
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Row 3: Wide, No ball, Bye, Leg bye
          Row(
            children: [
              _buildBtn(
                context,
                wideLabel,
                isDark,
                isEnabled ? onWidePressed : null,
                accentColor: AppColors.extra,
                enabled: isEnabled,
                semanticLabel: 'Wide ball extra',
              ),
              const SizedBox(width: 8),
              _buildBtn(
                context,
                noBallLabel,
                isDark,
                isEnabled ? onNoBallPressed : null,
                accentColor: AppColors.extra,
                enabled: isEnabled,
                semanticLabel: 'No ball extra',
              ),
              const SizedBox(width: 8),
              _buildBtn(
                context,
                byeLabel,
                isDark,
                isEnabled ? onByePressed : null,
                accentColor: AppColors.extra.withValues(alpha: 0.85),
                enabled: isEnabled,
                semanticLabel: 'Bye extra',
              ),
              const SizedBox(width: 8),
              _buildBtn(
                context,
                legByeLabel,
                isDark,
                isEnabled ? onLegByePressed : null,
                accentColor: AppColors.extra.withValues(alpha: 0.85),
                enabled: isEnabled,
                semanticLabel: 'Leg bye extra',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBtn(
    BuildContext context,
    String label,
    bool isDark,
    VoidCallback? onTap, {
    Color? accentColor,
    IconData? icon,
    bool isBold = false,
    bool isMuted = false,
    bool isSecondary = false,
    bool enabled = true,
    String? semanticLabel,
  }) {
    Color bg;
    Color fg;

    if (!enabled) {
      bg = isDark ? Colors.white.withValues(alpha: 0.05) : Colors.black.withValues(alpha: 0.04);
      fg = isDark ? Colors.white24 : Colors.black26;
    } else if (accentColor != null) {
      bg = isDark ? accentColor.withValues(alpha: 0.22) : accentColor.withValues(alpha: 0.14);
      fg = isDark ? accentColor : (accentColor == AppColors.extra ? Colors.orange.shade900 : accentColor);
    } else if (isSecondary) {
      bg = isDark ? AppColors.darkCard : AppColors.lightSecondary;
      fg = isDark ? Colors.white70 : Colors.black87;
    } else if (isMuted) {
      bg = isDark ? AppColors.darkCard : AppColors.lightSecondary;
      fg = isDark ? Colors.white60 : Colors.black54;
    } else {
      bg = isDark ? AppColors.darkCard : AppColors.lightCard;
      fg = isDark ? Colors.white : Colors.black87;
    }

    return Expanded(
      child: Semantics(
        button: true,
        label: semanticLabel ?? label,
        enabled: enabled && onTap != null,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              height: 56, // >= 48dp minimum touch target
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: accentColor != null
                      ? accentColor.withValues(alpha: 0.35)
                      : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  width: accentColor != null ? 1.5 : 1.0,
                ),
              ),
              child: icon != null
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(icon, size: 18, color: fg),
                        const SizedBox(width: 4),
                        Text(
                          label,
                          style: TextStyle(
                            color: fg,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    )
                  : Text(
                      label,
                      style: TextStyle(
                        color: fg,
                        fontSize: label.length > 4 ? 13 : 20,
                        fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
