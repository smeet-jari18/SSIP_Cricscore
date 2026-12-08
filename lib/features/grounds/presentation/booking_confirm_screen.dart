import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class BookingConfirmScreen extends ConsumerStatefulWidget {
  final String groundId;
  final String date;
  final String startTime;
  final String endTime;

  const BookingConfirmScreen({
    super.key,
    required this.groundId,
    required this.date,
    required this.startTime,
    required this.endTime,
  });

  @override
  ConsumerState<BookingConfirmScreen> createState() => _BookingConfirmScreenState();
}

class _BookingConfirmScreenState extends ConsumerState<BookingConfirmScreen> {
  final _noteController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  int _calculateHours() {
    try {
      final startParts = widget.startTime.split(':');
      final endParts = widget.endTime.split(':');
      final startMin = int.parse(startParts[0]) * 60 + int.parse(startParts[1]);
      final endMin = int.parse(endParts[0]) * 60 + int.parse(endParts[1]);
      final diffMin = endMin - startMin;
      if (diffMin <= 0) return 1;
      return (diffMin / 60).ceil();
    } catch (_) {
      return 1;
    }
  }

  Future<void> _handleConfirm(Ground ground) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in to book a slot.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final hours = _calculateHours();
      final totalAmount = hours * ground.pricePerHour;
      final bookingId = Booking.buildId(
        groundId: ground.id,
        dateIso: widget.date,
        startTime: widget.startTime,
      );

      final booking = Booking(
        id: bookingId,
        groundId: ground.id,
        groundName: ground.name,
        ownerUid: ground.ownerUid,
        userId: user.uid,
        userName: user.displayName?.isNotEmpty == true
            ? user.displayName!
            : 'Player ${user.uid.substring(0, 4)}',
        date: widget.date,
        startTime: widget.startTime,
        endTime: widget.endTime,
        amount: totalAmount,
        paymentMode: 'pay_at_venue',
        paymentStatus: 'unpaid',
        status: 'pending',
        note: _noteController.text.trim().isNotEmpty
            ? _noteController.text.trim()
            : null,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      await ref.read(groundRepositoryProvider).createBooking(booking);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.bookingSuccessMessage),
          backgroundColor: AppColors.success,
        ),
      );
      context.go('/bookings');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().contains('already-exists') || e.toString().contains('permission-denied')
                ? 'This slot was already booked by someone else. Please choose another.'
                : 'Could not complete booking: ${e.toString()}',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final groundAsync = ref.watch(groundDetailProvider(widget.groundId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: Text(l10n.bookingConfirmTitle),
      ),
      body: groundAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            l10n.errorGeneric,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (ground) {
          if (ground == null) {
            return Center(child: Text(l10n.groundsEmpty));
          }

          final hours = _calculateHours();
          final totalAmount = hours * ground.pricePerHour;
          final parsedDate = DateTime.tryParse(widget.date);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Ground Card Summary
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ground.name,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                '${ground.address}, ${ground.city}',
                                style: Theme.of(context).textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Slot Details Card
                Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _buildDetailRow(
                          context,
                          label: l10n.bookingConfirmDate,
                          value: parsedDate != null
                              ? DateFormat('EEEE, d MMM yyyy').format(parsedDate)
                              : widget.date,
                        ),
                        const Divider(height: 20),
                        _buildDetailRow(
                          context,
                          label: l10n.bookingConfirmTime,
                          value: '${widget.startTime} - ${widget.endTime}',
                        ),
                        const Divider(height: 20),
                        _buildDetailRow(
                          context,
                          label: l10n.bookingConfirmDuration,
                          value: '$hours hr(s)',
                        ),
                        const Divider(height: 20),
                        _buildDetailRow(
                          context,
                          label: l10n.bookingConfirmRate,
                          value: '₹${ground.pricePerHour}/hr',
                        ),
                        const Divider(height: 20),
                        _buildDetailRow(
                          context,
                          label: l10n.bookingConfirmTotal,
                          value: '₹$totalAmount',
                          isBold: true,
                          valueColor: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Payment Mode Selection
                Text(
                  l10n.bookingConfirmPaymentMode,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),

                // Pay at Venue Option (Active)
                Card(
                  elevation: 0,
                  color: AppColors.primary.withValues(alpha: 0.06),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.payments_outlined, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.bookingPayAtVenue,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.bookingConfirmPayAtVenueDesc,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.check_circle, color: AppColors.primary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Pay Online Option (Disabled / Coming Soon)
                Card(
                  elevation: 0,
                  color: Theme.of(context).disabledColor.withValues(alpha: 0.04),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(Icons.credit_card_outlined,
                            color: Theme.of(context).disabledColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.bookingPayOnlineSoon,
                            style: TextStyle(
                              color: Theme.of(context).disabledColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Notes Field
                TextField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: l10n.bookingConfirmNotesHint,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Confirm Button
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : () => _handleConfirm(ground),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.bookingConfirmBtn,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    required String value,
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).textTheme.bodySmall?.color,
            fontSize: 14,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontSize: isBold ? 16 : 14,
            color: valueColor ?? Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }
}
