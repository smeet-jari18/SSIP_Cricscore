import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class AdminGroundReviewScreen extends ConsumerStatefulWidget {
  const AdminGroundReviewScreen({super.key});

  @override
  ConsumerState<AdminGroundReviewScreen> createState() =>
      _AdminGroundReviewScreenState();
}

class _AdminGroundReviewScreenState
    extends ConsumerState<AdminGroundReviewScreen> {
  final Map<String, Map<String, bool>> _checklists = {};

  bool _getChecklistVal(String appId, String key) {
    return _checklists[appId]?[key] ?? false;
  }

  void _setChecklistVal(String appId, String key, bool val) {
    setState(() {
      _checklists.putIfAbsent(appId, () => {});
      _checklists[appId]![key] = val;
    });
  }

  Future<void> _approveApplication(
    GroundApplication app,
    String adminUid,
  ) async {
    final checklist = _checklists[app.uid] ?? {
      'phone_call_done': true,
      'photos_verified': true,
      'location_validated': true,
      'proof_seen': true,
    };

    try {
      await ref.read(groundRepositoryProvider).adminApproveApplication(
            app: app,
            checklist: checklist,
            adminUid: adminUid,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ground approved and listed with level "new"'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error approving: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _rejectApplication(String uid, String adminUid) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Ground Application'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            labelText: 'Reason for rejection',
            hintText: 'e.g. Phone unreachable or invalid address',
            border: OutlineInputBorder(),
          ),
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
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final reason = reasonController.text.trim().isNotEmpty
          ? reasonController.text.trim()
          : 'Application rejected by admin';
      await ref.read(groundRepositoryProvider).adminRejectApplication(
            uid: uid,
            reason: reason,
            adminUid: adminUid,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Application rejected')),
      );
    }
  }

  Future<void> _upgradeToVerified(String groundId, String adminUid) async {
    try {
      await ref.read(groundRepositoryProvider).adminVerifyGround(
            groundId: groundId,
            adminUid: adminUid,
            checklist: {'upgraded_by': adminUid, 'upgraded_at': DateTime.now().toIso8601String()},
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ground successfully verified!'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error upgrading: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _suspendGround(String groundId, String adminUid) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Suspend Ground'),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(
            labelText: 'Reason for suspension',
            hintText: 'e.g. Excessive user reports or fraud',
            border: OutlineInputBorder(),
          ),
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
            child: const Text('Suspend'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(groundRepositoryProvider).adminSuspendGround(
            groundId: groundId,
            reason: reasonController.text.trim().isNotEmpty
                ? reasonController.text.trim()
                : 'Suspended by admin',
            adminUid: adminUid,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ground suspended')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authStateProvider).value;
    final adminAsync = ref.watch(isAdminProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.adminReviewTitle),
      ),
      body: adminAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (isAdmin) {
          if (!isAdmin) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24.0),
                child: Text(
                  'Access Denied.\nOnly administrator accounts registered in admins/{uid} can access this dashboard.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.error, fontSize: 16),
                ),
              ),
            );
          }

          final adminUid = user?.uid ?? 'admin';
          final appsAsync = ref.watch(allGroundApplicationsProvider);
          final groundsAsync = ref.watch(groundsStreamProvider);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pending Applications Section
                Text(
                  l10n.adminPendingApplications,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                appsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e'),
                  data: (apps) {
                    final pending =
                        apps.where((a) => a.status == 'pending').toList();
                    if (pending.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text('No pending applications to review'),
                        ),
                      );
                    }

                    return Column(
                      children: pending
                          .map((app) => _buildApplicationCard(
                                app: app,
                                adminUid: adminUid,
                                l10n: l10n,
                                allApps: apps,
                              ))
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),

                // Active Grounds Management Section
                Text(
                  'Listed Grounds & Moderation',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                groundsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e'),
                  data: (grounds) {
                    if (grounds.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text('No active grounds found'),
                        ),
                      );
                    }

                    return Column(
                      children: grounds
                          .map((ground) => _buildGroundModerationCard(
                                ground: ground,
                                adminUid: adminUid,
                                l10n: l10n,
                              ))
                          .toList(),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildApplicationCard({
    required GroundApplication app,
    required String adminUid,
    required AppLocalizations l10n,
    required List<GroundApplication> allApps,
  }) {
    // Duplicate protection check
    final duplicateMatches = allApps.where((a) {
      return a.uid != app.uid &&
          (a.phone == app.phone ||
              (a.groundName.toLowerCase() == app.groundName.toLowerCase() &&
                  a.city.toLowerCase() == app.city.toLowerCase()));
    }).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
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
                Expanded(
                  child: Text(
                    app.groundName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'PENDING',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text('Owner: ${app.ownerName} (${app.phone})'),
            Text('Location: ${app.address}, ${app.city}'),
            Text('Price: ₹${app.pricePerHour}/hr • Pitch: ${app.pitchType}'),
            Text('Facilities: ${app.facilities.join(', ')}'),

            if (duplicateMatches.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: AppColors.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Warning: ${duplicateMatches.length} existing record(s) share phone or ground name!',
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const Divider(height: 20),
            Text(
              'Verification Checklist',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Theme.of(context).textTheme.bodySmall?.color,
              ),
            ),
            CheckboxListTile(
              dense: true,
              value: _getChecklistVal(app.uid, 'phone_call_done'),
              onChanged: (v) =>
                  _setChecklistVal(app.uid, 'phone_call_done', v ?? false),
              title: Text(l10n.adminChecklistPhone,
                  style: const TextStyle(fontSize: 12)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              dense: true,
              value: _getChecklistVal(app.uid, 'photos_verified'),
              onChanged: (v) =>
                  _setChecklistVal(app.uid, 'photos_verified', v ?? false),
              title: Text(l10n.adminChecklistPhoto,
                  style: const TextStyle(fontSize: 12)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              dense: true,
              value: _getChecklistVal(app.uid, 'location_validated'),
              onChanged: (v) =>
                  _setChecklistVal(app.uid, 'location_validated', v ?? false),
              title: Text(l10n.adminChecklistLocation,
                  style: const TextStyle(fontSize: 12)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
            CheckboxListTile(
              dense: true,
              value: _getChecklistVal(app.uid, 'proof_seen'),
              onChanged: (v) =>
                  _setChecklistVal(app.uid, 'proof_seen', v ?? false),
              title: Text(l10n.adminChecklistProof,
                  style: const TextStyle(fontSize: 12)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),

            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _rejectApplication(app.uid, adminUid),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    child: Text(l10n.adminReject),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _approveApplication(app, adminUid),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(l10n.adminApproveAsNew),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroundModerationCard({
    required Ground ground,
    required String adminUid,
    required AppLocalizations l10n,
  }) {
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
                Expanded(
                  child: Text(
                    ground.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
            const SizedBox(height: 4),
            Text(
              '${ground.city} • Completed: ${ground.totalCompletedBookings} • Reports: ${ground.reportCount}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (ground.reportCount >= 3) ...[
              const SizedBox(height: 6),
              const Text(
                '⚠️ Flagged: Ground has 3+ reports and is hidden from public discovery!',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                if (ground.isNewlyListed) ...[
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () =>
                          _upgradeToVerified(ground.id, adminUid),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(l10n.adminMarkVerified),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _suspendGround(ground.id, adminUid),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                    ),
                    child: Text(l10n.adminSuspend),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
