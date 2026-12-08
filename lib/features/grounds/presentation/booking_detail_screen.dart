import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class BookingDetailScreen extends ConsumerStatefulWidget {
  final String bookingId;

  const BookingDetailScreen({
    super.key,
    required this.bookingId,
  });

  @override
  ConsumerState<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  Future<void> _openDirections(String groundName) async {
    final query = Uri.encodeComponent(groundName);
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  void _shareBooking(Booking booking) {
    final text = '🏏 Cricket Slot Booking Confirmation!\n'
        'Ground: ${booking.groundName}\n'
        'Date: ${booking.date}\n'
        'Time: ${booking.startTime} - ${booking.endTime}\n'
        'Amount: ₹${booking.amount} (${booking.paymentMode == 'pay_at_venue' ? 'Pay at Ground' : 'Online'})\n'
        'Booking ID: ${booking.id}\n'
        'Status: ${booking.status.toUpperCase()}\n\n'
        'Booked via CricScore App';
    Share.share(text, subject: 'Cricket Slot Booking - ${booking.groundName}');
  }

  Future<void> _cancelBooking(Booking booking) async {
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
    final bookingAsync = ref.watch(bookingDetailProvider(widget.bookingId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: Text(l10n.bookingDetailTitle),
      ),
      body: bookingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            l10n.errorGeneric,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (booking) {
          if (booking == null) {
            return const Center(child: Text('Booking not found'));
          }

          final canCancel = booking.canCancel();
          final parsedDate = DateTime.tryParse(booking.date);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ticket Card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Ground Name & Status Badge
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                booking.groundName,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildStatusBadge(booking.status, l10n),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 16),

                        // Booking ID
                        _buildRow(
                          context,
                          label: l10n.bookingIdLabel,
                          value: booking.id,
                          isMono: true,
                        ),
                        const SizedBox(height: 12),

                        // Date
                        _buildRow(
                          context,
                          label: l10n.bookingConfirmDate,
                          value: parsedDate != null
                              ? DateFormat('EEEE, d MMM yyyy').format(parsedDate)
                              : booking.date,
                        ),
                        const SizedBox(height: 12),

                        // Time
                        _buildRow(
                          context,
                          label: l10n.bookingConfirmTime,
                          value: '${booking.startTime} - ${booking.endTime}',
                        ),
                        const SizedBox(height: 12),

                        // Amount
                        _buildRow(
                          context,
                          label: l10n.bookingConfirmTotal,
                          value: '₹${booking.amount}',
                          isBold: true,
                          valueColor: AppColors.primary,
                        ),
                        const SizedBox(height: 12),

                        // Payment Mode & Status
                        _buildRow(
                          context,
                          label: l10n.bookingConfirmPaymentMode,
                          value:
                              '${l10n.bookingPayAtVenue} (${booking.paymentStatus.toUpperCase()})',
                        ),

                        if (booking.note != null && booking.note!.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildRow(
                            context,
                            label: 'Note',
                            value: booking.note!,
                          ),
                        ],

                        if (booking.cancelReason != null) ...[
                          const SizedBox(height: 12),
                          _buildRow(
                            context,
                            label: l10n.bookingCancellationReason,
                            value: booking.cancelReason!,
                            valueColor: AppColors.error,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openDirections(booking.groundName),
                        icon: const Icon(Icons.directions_outlined),
                        label: Text(l10n.bookingDirections),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _shareBooking(booking),
                        icon: const Icon(Icons.share_outlined),
                        label: Text(l10n.bookingShare),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Cancel Button if allowed
                if (canCancel) ...[
                  OutlinedButton.icon(
                    onPressed: () => _cancelBooking(booking),
                    icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
                    label: Text(
                      l10n.bookingCancelBtn,
                      style: const TextStyle(color: AppColors.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.error),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildRow(
    BuildContext context, {
    required String label,
    required String value,
    bool isBold = false,
    bool isMono = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).textTheme.bodySmall?.color,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isBold ? 16 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              fontFamily: isMono ? 'monospace' : null,
              color: valueColor ?? Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status, AppLocalizations l10n) {
    Color bg;
    Color fg;
    String text;

    switch (status) {
      case 'confirmed':
        bg = AppColors.success.withValues(alpha: 0.12);
        fg = AppColors.success;
        text = l10n.bookingConfirmed;
        break;
      case 'pending':
        bg = Colors.amber.withValues(alpha: 0.12);
        fg = Colors.amber.shade800;
        text = l10n.bookingPending;
        break;
      case 'cancelled':
        bg = AppColors.error.withValues(alpha: 0.12);
        fg = AppColors.error;
        text = l10n.bookingCancelled;
        break;
      case 'completed':
        bg = AppColors.primary.withValues(alpha: 0.12);
        fg = AppColors.primary;
        text = 'Completed';
        break;
      case 'rejected':
        bg = AppColors.error.withValues(alpha: 0.12);
        fg = AppColors.error;
        text = 'Rejected';
        break;
      default:
        bg = Colors.grey.withValues(alpha: 0.12);
        fg = Colors.grey.shade700;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: fg,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
