import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/scoring/data/scoring_sync_queue.dart';
import 'package:cricscore_flutter/features/scoring/presentation/scoring_controller.dart';

class SyncStatusIndicator extends ConsumerWidget {
  final String matchId;

  const SyncStatusIndicator({
    super.key,
    required this.matchId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncStateAsync = ref.watch(syncStatusProvider(matchId));
    final queue = ref.read(scoringSyncQueueProvider);

    return syncStateAsync.when(
      data: (state) => _buildBadge(context, state, queue),
      loading: () => _buildBadge(
        context,
        queue.currentState,
        queue,
      ),
      error: (e, _) => _buildBadge(
        context,
        SyncStateInfo(
          status: SyncStatusType.failed,
          lastError: e.toString(),
        ),
        queue,
      ),
    );
  }

  Widget _buildBadge(BuildContext context, SyncStateInfo state, ScoringSyncQueue queue) {
    Widget icon;
    String label = '';
    Color bg;
    Color fg;

    switch (state.status) {
      case SyncStatusType.synced:
        icon = const Icon(Icons.cloud_done, size: 16, color: AppColors.success);
        bg = AppColors.success.withValues(alpha: 0.15);
        fg = AppColors.success;
        label = 'Synced';
        break;

      case SyncStatusType.syncing:
        icon = const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.info),
        );
        bg = AppColors.info.withValues(alpha: 0.15);
        fg = AppColors.info;
        label = 'Syncing...';
        break;

      case SyncStatusType.pending:
        icon = const Icon(Icons.cloud_queue, size: 16, color: AppColors.warning);
        bg = AppColors.warning.withValues(alpha: 0.18);
        fg = AppColors.warning;
        label = state.pendingCount > 0 ? '${state.pendingCount} pending' : 'Pending';
        break;

      case SyncStatusType.offline:
        icon = const Icon(Icons.cloud_off, size: 16, color: Colors.grey);
        bg = Colors.grey.withValues(alpha: 0.2);
        fg = Colors.grey;
        label = 'Offline';
        break;

      case SyncStatusType.conflict:
        icon = const Icon(Icons.warning_amber_rounded, size: 16, color: Colors.deepOrange);
        bg = Colors.deepOrange.withValues(alpha: 0.2);
        fg = Colors.deepOrange;
        label = 'Conflict';
        break;

      case SyncStatusType.failed:
        icon = const Icon(Icons.sync_problem, size: 16, color: AppColors.destructive);
        bg = AppColors.destructive.withValues(alpha: 0.18);
        fg = AppColors.destructive;
        label = 'Failed (Retry)';
        break;
    }

    return InkWell(
      onTap: () => _showDetailsSheet(context, state, queue),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            icon,
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailsSheet(
    BuildContext context,
    SyncStateInfo state,
    ScoringSyncQueue queue,
  ) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final lastTimeStr = state.lastSyncTime != null
            ? DateFormat('hh:mm:ss a').format(state.lastSyncTime!)
            : 'Not yet synced';

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sync Details',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _DetailRow(label: 'Status', value: state.status.name.toUpperCase()),
              const Divider(height: 16),
              _DetailRow(label: 'Pending Operations', value: '${state.pendingCount} balls'),
              const Divider(height: 16),
              _DetailRow(label: 'Last Synced At', value: lastTimeStr),
              if (state.lastError != null) ...[
                const Divider(height: 16),
                _DetailRow(
                  label: 'Last Error',
                  value: state.lastError!,
                  isError: true,
                ),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    queue.syncNow(matchId);
                  },
                  icon: const Icon(Icons.sync),
                  label: const Text('Sync Now'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isError;

  const _DetailRow({
    required this.label,
    required this.value,
    this.isError = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isError ? AppColors.destructive : null,
            ),
          ),
        ),
      ],
    );
  }
}
