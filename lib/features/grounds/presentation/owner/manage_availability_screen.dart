import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class ManageAvailabilityScreen extends ConsumerStatefulWidget {
  final String groundId;

  const ManageAvailabilityScreen({
    super.key,
    required this.groundId,
  });

  @override
  ConsumerState<ManageAvailabilityScreen> createState() =>
      _ManageAvailabilityScreenState();
}

class _ManageAvailabilityScreenState
    extends ConsumerState<ManageAvailabilityScreen> {
  final _priceController = TextEditingController();
  int _openingHour = 6;
  int _closingHour = 22;
  List<String> _blockedDates = [];
  bool _isInitialized = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _priceController.dispose();
    super.dispose();
  }

  void _initFromGround(Ground ground) {
    if (_isInitialized) return;
    _priceController.text = ground.pricePerHour.toString();
    _openingHour = ground.openingHour;
    _closingHour = ground.closingHour;
    _blockedDates = List.from(ground.blockedDates);
    _isInitialized = true;
  }

  Future<void> _pickDateToBlock() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );

    if (picked != null) {
      final iso = DateFormat('yyyy-MM-dd').format(picked);
      if (!_blockedDates.contains(iso)) {
        setState(() => _blockedDates.add(iso));
      }
    }
  }

  Future<void> _saveChanges(Ground ground) async {
    final price = int.tryParse(_priceController.text.trim()) ?? ground.pricePerHour;
    if (_openingHour >= _closingHour) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Opening hour must be before closing hour.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ref.read(groundRepositoryProvider).updateGroundDetails(
            groundId: ground.id,
            name: ground.name,
            city: ground.city,
            address: ground.address,
            pitchType: ground.pitchType,
            facilities: ground.facilities,
            pricePerHour: price,
            openingHour: _openingHour,
            closingHour: _closingHour,
            blockedDates: _blockedDates,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.ownerSavedSuccess),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final groundAsync = ref.watch(groundDetailProvider(widget.groundId));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ownerManageAvailability),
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
            return const Center(child: Text('Ground not found'));
          }

          _initFromGround(ground);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hours of Operation
                Card(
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
                        Text(
                          'Operating Hours',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _openingHour,
                                decoration: InputDecoration(
                                  labelText: l10n.ownerOpeningHour,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                items: List.generate(24, (i) {
                                  return DropdownMenuItem(
                                    value: i,
                                    child: Text(
                                        '${i.toString().padLeft(2, '0')}:00'),
                                  );
                                }),
                                onChanged: (val) {
                                  if (val != null) setState(() => _openingHour = val);
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                initialValue: _closingHour,
                                decoration: InputDecoration(
                                  labelText: l10n.ownerClosingHour,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                items: List.generate(24, (i) {
                                  return DropdownMenuItem(
                                    value: i,
                                    child: Text(
                                        '${i.toString().padLeft(2, '0')}:00'),
                                  );
                                }),
                                onChanged: (val) {
                                  if (val != null) setState(() => _closingHour = val);
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Hourly Rate
                Card(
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
                        Text(
                          'Hourly Pricing',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _priceController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: 'Price per Hour (₹)',
                            prefixIcon:
                                const Icon(Icons.currency_rupee_outlined),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Blocked Dates
                Card(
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
                            Text(
                              l10n.ownerBlockedDates,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            TextButton.icon(
                              onPressed: _pickDateToBlock,
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(l10n.ownerBlockDate),
                            ),
                          ],
                        ),
                        if (_blockedDates.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'No dates blocked. All dates within operating hours are available.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _blockedDates.map((dateStr) {
                              return Chip(
                                label: Text(dateStr),
                                onDeleted: () {
                                  setState(() => _blockedDates.remove(dateStr));
                                },
                                deleteIcon: const Icon(Icons.close, size: 16),
                              );
                            }).toList(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Save Button
                SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : () => _saveChanges(ground),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            l10n.ownerSaveAvailability,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
