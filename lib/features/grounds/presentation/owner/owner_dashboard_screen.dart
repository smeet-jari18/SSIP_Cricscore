import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(
    Booking booking,
    String status, {
    String? reason,
  }) async {
    try {
      await ref.read(groundRepositoryProvider).ownerUpdateBookingStatus(
            booking: booking,
            status: status,
            reason: reason,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Booking updated to $status'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _showRejectDialog(Booking booking) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Booking Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('The slot lock will be removed immediately.'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Reason for rejection',
                hintText: 'e.g. Ground under maintenance',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Reject Request'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _updateStatus(
        booking,
        'rejected',
        reason: reasonController.text.trim().isNotEmpty
            ? reasonController.text.trim()
            : 'Rejected by owner',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bookingsAsync = ref.watch(ownerBookingsProvider);
    final groundsAsync = ref.watch(ownerGroundsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ownerDashboardTitle),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: l10n.ownerTabRequests),
            Tab(text: l10n.ownerTabToday),
            Tab(text: l10n.ownerTabMyGrounds),
          ],
        ),
      ),
      body: bookingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            l10n.errorGeneric,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (allBookings) {
          final pendingRequests =
              allBookings.where((b) => b.status == 'pending').toList();

          final todayIso = DateFormat('yyyy-MM-dd').format(DateTime.now());
          final todaySchedule = allBookings.where((b) {
            return b.date == todayIso &&
                (b.status == 'confirmed' || b.status == 'completed');
          }).toList();

          // Calculate stats
          final totalCount = allBookings.length;
          final completedBookings =
              allBookings.where((b) => b.status == 'completed').toList();
          final totalEarnings = completedBookings.fold<int>(
            0,
            (acc, b) => acc + b.amount,
          );

          return Column(
            children: [
              // Stats Row
              _buildStatsRow(
                context: context,
                l10n: l10n,
                total: totalCount,
                completed: completedBookings.length,
                earnings: totalEarnings,
              ),
              const Divider(height: 1),

              // Tab Content
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildRequestsList(pendingRequests, l10n),
                    _buildTodaySchedule(todaySchedule, l10n),
                    _buildMyGroundsList(groundsAsync, l10n),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatsRow({
    required BuildContext context,
    required AppLocalizations l10n,
    required int total,
    required int completed,
    required int earnings,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: Theme.of(context).cardColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(context, label: l10n.ownerStatsTotalBookings, value: '$total'),
          _buildStatDivider(context),
          _buildStatItem(context, label: l10n.ownerStatsCompleted, value: '$completed'),
          _buildStatDivider(context),
          _buildStatItem(
            context,
            label: l10n.ownerStatsEarnings,
            value: '₹$earnings',
            valueColor: AppColors.success,
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider(BuildContext context) {
    return Container(
      height: 30,
      width: 1,
      color: Theme.of(context).dividerColor,
    );
  }

  Widget _buildStatItem(
    BuildContext context, {
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildRequestsList(List<Booking> requests, AppLocalizations l10n) {
    if (requests.isEmpty) {
      return const Center(child: Text('No pending booking requests'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final booking = requests[index];

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      booking.userName,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      '₹${booking.amount}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${booking.date} | ${booking.startTime} - ${booking.endTime}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (booking.note != null && booking.note!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Note: ${booking.note}',
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showRejectDialog(booking),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: const BorderSide(color: AppColors.error),
                        ),
                        child: Text(l10n.ownerRejectBooking),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => _updateStatus(booking, 'confirmed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(l10n.ownerAcceptBooking),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTodaySchedule(List<Booking> todaySchedule, AppLocalizations l10n) {
    if (todaySchedule.isEmpty) {
      return const Center(child: Text('No bookings scheduled for today'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: todaySchedule.length,
      itemBuilder: (context, index) {
        final booking = todaySchedule[index];
        final isCompleted = booking.status == 'completed';

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${booking.startTime} - ${booking.endTime}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      booking.status.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isCompleted
                            ? AppColors.primary
                            : AppColors.success,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Player: ${booking.userName} • ₹${booking.amount}'),
                if (!isCompleted) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _updateStatus(booking, 'no_show'),
                          child: Text(l10n.ownerMarkNoShow),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () => _updateStatus(booking, 'completed'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                          child: Text(l10n.ownerMarkCompleted),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyGroundsList(
    AsyncValue<List<Ground>> groundsAsync,
    AppLocalizations l10n,
  ) {
    return groundsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading grounds: $e')),
      data: (grounds) {
        if (grounds.isEmpty) {
          return const Center(child: Text('No grounds listed yet'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: grounds.length,
          itemBuilder: (context, index) {
            final ground = grounds[index];

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            ground.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: ground.isVerifiedBadge
                                ? AppColors.success.withValues(alpha: 0.12)
                                : Colors.blue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            ground.verificationLevel.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: ground.isVerifiedBadge
                                  ? AppColors.success
                                  : AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${ground.city} • ₹${ground.pricePerHour}/hr • ${ground.totalCompletedBookings} bookings completed',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => context
                                .push('/owner/availability/${ground.id}'),
                            icon: const Icon(Icons.date_range_outlined, size: 16),
                            label: Text(
                              l10n.ownerManageAvailability,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () =>
                                context.push('/owner/edit/${ground.id}'),
                            icon: const Icon(Icons.edit_outlined, size: 16),
                            label: Text(
                              l10n.ownerEditGround,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
