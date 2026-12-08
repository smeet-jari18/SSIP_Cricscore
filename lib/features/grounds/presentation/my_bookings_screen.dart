import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key});

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen>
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

  bool _isPast(Booking booking) {
    try {
      final parts = booking.date.split('-');
      final timeParts = booking.endTime.split(':');
      final dt = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
        int.parse(timeParts[0]),
        int.parse(timeParts[1]),
      );
      return DateTime.now().isAfter(dt);
    } catch (_) {
      return false;
    }
  }

  Future<void> _showCancelDialog(Booking booking) async {
    final l10n = AppLocalizations.of(context)!;
    final reasonController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.bookingCancelBtn),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.bookingCancelPrompt),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: InputDecoration(
                hintText: l10n.bookingCancellationReasonHint,
                labelText: l10n.bookingCancellationReason,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Booking'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: Text(l10n.bookingCancelBtn),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final reason = reasonController.text.trim().isNotEmpty
            ? reasonController.text.trim()
            : 'Cancelled by user';
        await ref.read(groundRepositoryProvider).cancelBooking(
              booking: booking,
              reason: reason,
            );
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.bookingCancelSuccess),
            backgroundColor: AppColors.success,
          ),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final bookingsAsync = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: Text(l10n.myBookingsTitle),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: Theme.of(context).textTheme.bodySmall?.color,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: l10n.bookingUpcoming),
            Tab(text: l10n.bookingPast),
            Tab(text: l10n.bookingCancelled),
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
        data: (bookings) {
          final upcoming = bookings.where((b) {
            return (b.status == 'pending' || b.status == 'confirmed') &&
                !_isPast(b);
          }).toList();

          final past = bookings.where((b) {
            return b.status == 'completed' ||
                ((b.status == 'pending' || b.status == 'confirmed') &&
                    _isPast(b));
          }).toList();

          final cancelled = bookings.where((b) {
            return b.status == 'cancelled' || b.status == 'rejected';
          }).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildBookingsList(upcoming, l10n, isUpcoming: true),
              _buildBookingsList(past, l10n),
              _buildBookingsList(cancelled, l10n),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBookingsList(
    List<Booking> list,
    AppLocalizations l10n, {
    bool isUpcoming = false,
  }) {
    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_busy_outlined,
                size: 56,
                color: Theme.of(context).disabledColor,
              ),
              const SizedBox(height: 12),
              Text(
                'No bookings in this tab',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).disabledColor,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final booking = list[index];
        final canCancel = booking.canCancel();
        final parsedDate = DateTime.tryParse(booking.date);

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: Theme.of(context).dividerColor),
          ),
          child: InkWell(
            onTap: () => context.push('/bookings/${booking.id}'),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Ground Name & Status Chip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          booking.groundName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildStatusChip(booking.status, l10n),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // Date & Time
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        parsedDate != null
                            ? DateFormat('EEE, d MMM yyyy').format(parsedDate)
                            : booking.date,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(width: 14),
                      const Icon(Icons.access_time_outlined,
                          size: 14, color: AppColors.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        '${booking.startTime} - ${booking.endTime}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Amount & Payment Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₹${booking.amount}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l10n.bookingPayAtVenue,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Cancel Action if applicable
                  if (isUpcoming) ...[
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (canCancel)
                          TextButton.icon(
                            onPressed: () => _showCancelDialog(booking),
                            icon: const Icon(Icons.cancel_outlined,
                                size: 16, color: AppColors.error),
                            label: Text(
                              l10n.bookingCancelBtn,
                              style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 13,
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: Text(
                              l10n.bookingCannotCancel,
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).disabledColor,
                              ),
                            ),
                          ),
                        const Icon(Icons.chevron_right, size: 20),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusChip(String status, AppLocalizations l10n) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'confirmed':
        bg = AppColors.success.withValues(alpha: 0.12);
        fg = AppColors.success;
        label = l10n.bookingConfirmed;
        break;
      case 'pending':
        bg = Colors.amber.withValues(alpha: 0.12);
        fg = Colors.amber.shade800;
        label = l10n.bookingPending;
        break;
      case 'cancelled':
        bg = AppColors.error.withValues(alpha: 0.12);
        fg = AppColors.error;
        label = l10n.bookingCancelled;
        break;
      case 'completed':
        bg = AppColors.primary.withValues(alpha: 0.12);
        fg = AppColors.primary;
        label = 'Completed';
        break;
      case 'rejected':
        bg = AppColors.error.withValues(alpha: 0.12);
        fg = AppColors.error;
        label = 'Rejected';
        break;
      default:
        bg = Colors.grey.withValues(alpha: 0.12);
        fg = Colors.grey.shade700;
        label = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
