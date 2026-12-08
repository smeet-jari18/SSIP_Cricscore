import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class SlotPickerScreen extends ConsumerStatefulWidget {
  final String groundId;

  const SlotPickerScreen({
    super.key,
    required this.groundId,
  });

  @override
  ConsumerState<SlotPickerScreen> createState() => _SlotPickerScreenState();
}

class _SlotPickerScreenState extends ConsumerState<SlotPickerScreen> {
  late DateTime _selectedDate;
  String? _selectedStartTime;
  String? _selectedEndTime;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
  }

  String _formatDateIso(DateTime dt) {
    return DateFormat('yyyy-MM-dd').format(dt);
  }

  List<({String start, String end})> _generateSlots(Ground ground) {
    final slots = <({String start, String end})>[];
    final slotMinutes = ground.slotMinutes > 0 ? ground.slotMinutes : 60;
    final totalStartMinutes = ground.openingHour * 60;
    final totalEndMinutes = ground.closingHour * 60;

    int current = totalStartMinutes;
    while (current + slotMinutes <= totalEndMinutes) {
      final startH = current ~/ 60;
      final startM = current % 60;
      final endTotal = current + slotMinutes;
      final endH = endTotal ~/ 60;
      final endM = endTotal % 60;

      final startStr =
          '${startH.toString().padLeft(2, '0')}:${startM.toString().padLeft(2, '0')}';
      final endStr =
          '${endH.toString().padLeft(2, '0')}:${endM.toString().padLeft(2, '0')}';

      slots.add((start: startStr, end: endStr));
      current += slotMinutes;
    }
    return slots;
  }

  bool _isPastSlot(DateTime date, String startTime) {
    final now = DateTime.now();
    final isToday = date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
    if (!isToday) return false;

    final parts = startTime.split(':');
    final slotH = int.parse(parts[0]);
    final slotM = int.parse(parts[1]);
    final slotDt = DateTime(now.year, now.month, now.day, slotH, slotM);

    return now.isAfter(slotDt);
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
        title: Text(l10n.slotPickerTitle),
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

          final dateIso = _formatDateIso(_selectedDate);
          final isBlockedDate = ground.blockedDates.contains(dateIso);
          final bookedSlotsAsync = ref.watch(
            bookedSlotsStreamProvider(
              (groundId: ground.id, dateIso: dateIso),
            ),
          );

          final bookedKeys = bookedSlotsAsync.value?.map((b) => b.id).toSet() ?? {};
          final allSlots = _generateSlots(ground);

          return Column(
            children: [
              // 14-Day Calendar Strip
              _buildDateStrip(),
              const Divider(height: 1),

              // Slots Area
              Expanded(
                child: isBlockedDate
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.block, size: 48, color: AppColors.error),
                              const SizedBox(height: 12),
                              Text(
                                l10n.slotPickerNoSlots,
                                style: Theme.of(context).textTheme.titleMedium,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildSlotList(
                        context: context,
                        l10n: l10n,
                        ground: ground,
                        dateIso: dateIso,
                        slots: allSlots,
                        bookedKeys: bookedKeys,
                      ),
              ),

              // Bottom Bar
              _buildBottomBar(context, l10n, ground, dateIso),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateStrip() {
    final now = DateTime.now();
    return Container(
      height: 90,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 14,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemBuilder: (context, index) {
          final day = now.add(Duration(days: index));
          final isSelected = day.year == _selectedDate.year &&
              day.month == _selectedDate.month &&
              day.day == _selectedDate.day;

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedDate = day;
                _selectedStartTime = null;
                _selectedEndTime = null;
              });
            },
            child: Container(
              width: 60,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : Theme.of(context).dividerColor,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    DateFormat('E').format(day),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    day.day.toString(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('MMM').format(day),
                    style: TextStyle(
                      fontSize: 10,
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.9)
                          : Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSlotList({
    required BuildContext context,
    required AppLocalizations l10n,
    required Ground ground,
    required String dateIso,
    required List<({String start, String end})> slots,
    required Set<String> bookedKeys,
  }) {
    if (slots.isEmpty) {
      return Center(child: Text(l10n.slotPickerNoSlots));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.slotPickerAvailableSlots,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: slots.map((slot) {
            final slotKey = Booking.buildSlotKey(
              dateIso: dateIso,
              startTime: slot.start,
            );
            final isBooked = bookedKeys.contains(slotKey);
            final isPast = _isPastSlot(_selectedDate, slot.start);
            final isUnavailable = isBooked || isPast;
            final isSelected = _selectedStartTime == slot.start;

            return SizedBox(
              width: (MediaQuery.of(context).size.width - 44) / 2,
              child: Material(
                color: isUnavailable
                    ? Theme.of(context).disabledColor.withValues(alpha: 0.08)
                    : isSelected
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : Theme.of(context).cardColor,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primary
                        : Theme.of(context).dividerColor,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  onTap: isUnavailable
                      ? null
                      : () {
                          setState(() {
                            _selectedStartTime = slot.start;
                            _selectedEndTime = slot.end;
                          });
                        },
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 10,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '${slot.start} - ${slot.end}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isUnavailable
                                ? Theme.of(context).disabledColor
                                : isSelected
                                    ? AppColors.primary
                                    : Theme.of(context).textTheme.bodyLarge?.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (isBooked)
                          Text(
                            l10n.slotPickerSlotTaken,
                            style: const TextStyle(
                              color: AppColors.error,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        else if (isPast)
                          Text(
                            'Past',
                            style: TextStyle(
                              color: Theme.of(context).disabledColor,
                              fontSize: 12,
                            ),
                          )
                        else
                          Text(
                            '₹${ground.pricePerHour}',
                            style: const TextStyle(
                              color: AppColors.success,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppLocalizations l10n,
    Ground ground,
    String dateIso,
  ) {
    final canContinue =
        _selectedStartTime != null && _selectedEndTime != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: canContinue
                ? () {
                    final query = Uri(queryParameters: {
                      'date': dateIso,
                      'startTime': _selectedStartTime!,
                      'endTime': _selectedEndTime!,
                    }).query;
                    context.push('/grounds/${ground.id}/confirm?$query');
                  }
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              l10n.slotPickerContinue,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
