import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class EditGroundScreen extends ConsumerStatefulWidget {
  final String groundId;

  const EditGroundScreen({
    super.key,
    required this.groundId,
  });

  @override
  ConsumerState<EditGroundScreen> createState() => _EditGroundScreenState();
}

class _EditGroundScreenState extends ConsumerState<EditGroundScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();

  String _pitchType = 'turf';
  final List<String> _facilities = [];
  bool _isInitialized = false;
  bool _isSaving = false;

  final List<String> _allFacilities = const [
    'Floodlights',
    'Pavilion',
    'Parking',
    'Drinking Water',
    'Restrooms',
    'Turf Nets',
    'Practice Pitch',
    'Scoreboard',
    'Cafeteria',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _initFromGround(Ground ground) {
    if (_isInitialized) return;
    _nameController.text = ground.name;
    _cityController.text = ground.city;
    _addressController.text = ground.address;
    _pitchType = ground.pitchType;
    _facilities.addAll(ground.facilities);
    _isInitialized = true;
  }

  Future<void> _saveChanges(Ground ground) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(groundRepositoryProvider).updateGroundDetails(
            groundId: ground.id,
            name: _nameController.text.trim(),
            city: _cityController.text.trim(),
            address: _addressController.text.trim(),
            pitchType: _pitchType,
            facilities: _facilities,
            pricePerHour: ground.pricePerHour,
            openingHour: ground.openingHour,
            closingHour: ground.closingHour,
            blockedDates: ground.blockedDates,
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
          content: Text('Failed to update ground: $e'),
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
        title: Text(l10n.ownerEditGround),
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
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Ground Name
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: l10n.groundApplyGroundName,
                      prefixIcon: const Icon(Icons.stadium_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 14),

                  // City
                  TextFormField(
                    controller: _cityController,
                    decoration: InputDecoration(
                      labelText: l10n.groundApplyCity,
                      prefixIcon: const Icon(Icons.location_city_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 14),

                  // Address
                  TextFormField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: l10n.groundApplyAddress,
                      prefixIcon: const Icon(Icons.pin_drop_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 14),

                  // Pitch Type
                  DropdownButtonFormField<String>(
                    initialValue: _pitchType,
                    decoration: InputDecoration(
                      labelText: l10n.groundApplyPitchType,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'turf', child: Text('Natural Turf')),
                      DropdownMenuItem(value: 'matting', child: Text('Matting')),
                      DropdownMenuItem(value: 'concrete', child: Text('Concrete / Cement')),
                      DropdownMenuItem(value: 'astro_turf', child: Text('Astro Turf')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _pitchType = v);
                    },
                  ),
                  const SizedBox(height: 16),

                  // Facilities
                  Text(
                    l10n.groundApplyFacilities,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allFacilities.map((f) {
                      final isSelected = _facilities.contains(f);
                      return FilterChip(
                        label: Text(f),
                        selected: isSelected,
                        selectedColor: AppColors.primary.withValues(alpha: 0.2),
                        checkmarkColor: AppColors.primary,
                        onSelected: (val) {
                          setState(() {
                            if (val) {
                              _facilities.add(f);
                            } else {
                              _facilities.remove(f);
                            }
                          });
                        },
                      );
                    }).toList(),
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
                          : const Text(
                              'Save Details',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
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
}
