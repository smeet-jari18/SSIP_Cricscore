import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class GroundApplicationScreen extends ConsumerStatefulWidget {
  const GroundApplicationScreen({super.key});

  @override
  ConsumerState<GroundApplicationScreen> createState() =>
      _GroundApplicationScreenState();
}

class _GroundApplicationScreenState
    extends ConsumerState<GroundApplicationScreen> {
  final _formKey = GlobalKey<FormState>();

  final _ownerNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _groundNameController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController(text: '500');

  String _pitchType = 'turf';
  final List<String> _selectedFacilities = ['Parking', 'Drinking Water'];
  bool _termsAccepted = false;
  bool _isSubmitting = false;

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
    _ownerNameController.dispose();
    _phoneController.dispose();
    _groundNameController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _descController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_termsAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please accept the owner authorization declaration.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in first.')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final app = GroundApplication(
        uid: user.uid,
        ownerName: _ownerNameController.text.trim(),
        phone: _phoneController.text.trim(),
        groundName: _groundNameController.text.trim(),
        city: _cityController.text.trim(),
        address: _addressController.text.trim(),
        description: _descController.text.trim(),
        pricePerHour: int.tryParse(_priceController.text.trim()) ?? 500,
        pitchType: _pitchType,
        facilities: _selectedFacilities,
        photos: const [],
        status: 'pending',
        termsAccepted: true,
        termsAcceptedAt: DateTime.now(),
        createdAt: DateTime.now(),
      );

      await ref.read(groundRepositoryProvider).submitApplication(app);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.groundApplyPendingTitle),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error submitting application: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final applicationAsync = ref.watch(myGroundApplicationProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.groundApplyTitle),
      ),
      body: applicationAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(
          child: Text(
            l10n.errorGeneric,
            style: const TextStyle(color: AppColors.error),
          ),
        ),
        data: (existingApp) {
          if (existingApp != null) {
            return _buildExistingStatus(context, l10n, existingApp);
          }
          return _buildApplicationForm(context, l10n);
        },
      ),
    );
  }

  Widget _buildExistingStatus(
    BuildContext context,
    AppLocalizations l10n,
    GroundApplication app,
  ) {
    if (app.status == 'approved') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle_outline,
                  size: 64, color: AppColors.success),
              const SizedBox(height: 16),
              Text(
                l10n.groundApplyApprovedTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.groundApplyApprovedDesc,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => context.go('/owner/dashboard'),
                icon: const Icon(Icons.dashboard_outlined),
                label: Text(l10n.groundsOwnerDashboard),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (app.status == 'rejected') {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64, color: AppColors.error),
              const SizedBox(height: 16),
              Text(
                l10n.groundApplyRejectedTitle,
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              if (app.rejectReason != null)
                Text(
                  'Reason: ${app.rejectReason}',
                  style: const TextStyle(color: AppColors.error),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  // Pre-fill form from existing data for re-submission
                  _ownerNameController.text = app.ownerName;
                  _phoneController.text = app.phone;
                  _groundNameController.text = app.groundName;
                  _cityController.text = app.city;
                  _addressController.text = app.address;
                  _descController.text = app.description;
                  _priceController.text = app.pricePerHour.toString();
                  _pitchType = app.pitchType;
                  _selectedFacilities.clear();
                  _selectedFacilities.addAll(app.facilities);
                  setState(() {});
                },
                child: const Text('Edit and Resubmit Application'),
              ),
            ],
          ),
        ),
      );
    }

    // Pending status
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.hourglass_top_outlined,
                size: 64, color: Colors.amber),
            const SizedBox(height: 16),
            Text(
              l10n.groundApplyPendingTitle,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.groundApplyPendingDesc,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).dividerColor),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ground: ${app.groundName}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text('City: ${app.city}'),
                    const SizedBox(height: 4),
                    Text('Price: ₹${app.pricePerHour}/hr'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApplicationForm(BuildContext context, AppLocalizations l10n) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.groundApplySubtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
            const SizedBox(height: 20),

            // Owner Name
            TextFormField(
              controller: _ownerNameController,
              decoration: InputDecoration(
                labelText: l10n.groundApplyOwnerName,
                prefixIcon: const Icon(Icons.person_outline),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 14),

            // Phone
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.groundApplyPhone,
                prefixIcon: const Icon(Icons.phone_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) =>
                  v == null || v.trim().length < 10 ? 'Enter valid phone' : null,
            ),
            const SizedBox(height: 14),

            // Ground Name
            TextFormField(
              controller: _groundNameController,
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

            // Description
            TextFormField(
              controller: _descController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.groundApplyDesc,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Price per hour
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.groundApplyPrice,
                prefixIcon: const Icon(Icons.currency_rupee_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              validator: (v) {
                final val = int.tryParse(v ?? '');
                if (val == null || val <= 0) return 'Enter valid amount';
                return null;
              },
            ),
            const SizedBox(height: 14),

            // Pitch Type Dropdown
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
            const SizedBox(height: 18),

            // Facilities Multi-select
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
              children: _allFacilities.map((facility) {
                final isSelected = _selectedFacilities.contains(facility);
                return FilterChip(
                  label: Text(facility),
                  selected: isSelected,
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  checkmarkColor: AppColors.primary,
                  onSelected: (val) {
                    setState(() {
                      if (val) {
                        _selectedFacilities.add(facility);
                      } else {
                        _selectedFacilities.remove(facility);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            // Legal Ownership Terms Checkbox
            CheckboxListTile(
              value: _termsAccepted,
              onChanged: (val) => setState(() => _termsAccepted = val ?? false),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(
                l10n.groundApplyTerms,
                style: const TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 20),

            // Submit Button
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        l10n.groundApplySubmit,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
