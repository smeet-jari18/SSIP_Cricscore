import 'package:flutter/material.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/engine/scoring_engine.dart';

class BallPill extends StatelessWidget {
  final BallEvent ball;

  const BallPill({
    super.key,
    required this.ball,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg = Colors.white;
    String text;

    if (ball.isWicket) {
      bg = AppColors.wicket;
      text = 'W';
    } else if (ball.extraType == ExtraType.wide) {
      bg = AppColors.extra;
      text = ball.extraRuns > 1 ? 'Wd+${ball.extraRuns - 1}' : 'Wd';
    } else if (ball.extraType == ExtraType.noBall) {
      bg = AppColors.extra;
      text = ball.runsBat > 0 ? 'Nb+${ball.runsBat}' : 'Nb';
    } else if (ball.extraType == ExtraType.bye) {
      bg = AppColors.extra.withValues(alpha: 0.8);
      text = 'B${ball.extraRuns}';
    } else if (ball.extraType == ExtraType.legBye) {
      bg = AppColors.extra.withValues(alpha: 0.8);
      text = 'Lb${ball.extraRuns}';
    } else if (ball.runsBat == 4) {
      bg = AppColors.fourBoundary;
      text = '4';
    } else if (ball.runsBat == 6) {
      bg = AppColors.sixMaximum;
      text = '6';
    } else if (ball.runsBat == 0) {
      bg = isDark ? Colors.white10 : Colors.black12;
      fg = isDark ? Colors.white70 : Colors.black87;
      text = '•';
    } else {
      bg = AppColors.singleRun;
      text = '${ball.runsBat}';
    }

    return Container(
      width: 38,
      height: 38,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: ball.isFreeHit
            ? Border.all(color: AppColors.warning, width: 2.5)
            : null,
        boxShadow: [
          if (ball.runsBat >= 4 || ball.isWicket)
            BoxShadow(
              color: bg.withValues(alpha: 0.35),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Center(
        child: Text(
          text,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.bold,
            fontSize: text.length > 2 ? 10 : 13,
          ),
        ),
      ),
    );
  }
}
