import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/services/device_service.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/presentation/scoring_controller.dart';

class ScorerWarningBanner extends ConsumerWidget {
  final String matchId;

  const ScorerWarningBanner({
    super.key,
    required this.matchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batteryAsync = ref.watch(batteryLevelProvider);
    final onlineAsync = ref.watch(isOnlineProvider);
    final syncStateAsync = ref.watch(syncStatusProvider(matchId));

    final int batteryLevel = batteryAsync.value ?? -1;
    final bool isOnline = onlineAsync.value ?? true;
    final int pendingBalls = syncStateAsync.value?.pendingCount ?? 0;

    final bool isLowBattery = batteryLevel > 0 && batteryLevel <= 15;
    final bool isOffline = !isOnline;

    if (!isLowBattery && !isOffline) {
      return const SizedBox.shrink();
    }

    String warningText;
    IconData icon;
    Color color;

    if (isLowBattery && isOffline) {
      warningText = 'Low Battery ($batteryLevel%) & Offline • $pendingBalls balls pending';
      icon = Icons.battery_alert;
      color = AppColors.destructive;
    } else if (isLowBattery) {
      warningText = 'Low Battery ($batteryLevel%) • Connect charger soon';
      icon = Icons.battery_alert;
      color = AppColors.warning;
    } else {
      warningText = 'Network Offline • $pendingBalls balls stored safely on phone';
      icon = Icons.cloud_off;
      color = Colors.amber.shade800;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        border: Border(
          bottom: BorderSide(color: color.withValues(alpha: 0.4), width: 1),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              warningText,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isOffline)
            TextButton(
              onPressed: () {
                ref.read(scoringSyncQueueProvider).syncNow(matchId);
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                'Retry',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

