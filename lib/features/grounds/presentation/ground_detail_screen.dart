import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class GroundDetailScreen extends ConsumerStatefulWidget {
  final String groundId;

  const GroundDetailScreen({super.key, required this.groundId});

  @override
  ConsumerState<GroundDetailScreen> createState() => _GroundDetailScreenState();
}

class _GroundDetailScreenState extends ConsumerState<GroundDetailScreen> {
  Future<void> _openMap(Ground ground) async {
    final query = Uri.encodeComponent('${ground.name}, ${ground.address}, ${ground.city}');
    final url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$query');
    try {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open map application.')),
        );
      }
    }
  }

  void _showReportDialog(BuildContext context, Ground ground) {
    String selectedReason = 'fake_ground';
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Report Ground'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Help protect the cricket community by reporting suspicious listings.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedReason,
                decoration: const InputDecoration(labelText: 'Reason'),
                items: const [
                  DropdownMenuItem(value: 'fake_ground', child: Text('Fake ground listing')),
                  DropdownMenuItem(value: 'wrong_location', child: Text('Incorrect location / address')),
                  DropdownMenuItem(value: 'owner_not_available', child: Text('Owner unresponsive / unreachable')),
                  DropdownMenuItem(value: 'unsafe', child: Text('Unsafe pitch or facilities')),
                  DropdownMenuItem(value: 'other', child: Text('Other issue')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => selectedReason = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Details (optional)',
                  hintText: 'Provide details about what was wrong...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.destructive),
              onPressed: () async {
                final user = ref.read(authStateProvider).value;
                if (user == null) return;
                final report = GroundReport(
                  uid: user.uid,
                  reason: selectedReason,
                  text: textController.text.trim(),
                  createdAt: DateTime.now(),
                );
                await ref.read(groundRepositoryProvider).submitReport(
                      groundId: ground.id,
                      report: report,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Report submitted. Thank you for your feedback.')),
                  );
                }
              },
              child: const Text('Submit Report'),
            ),
          ],
        ),
      ),
    );
  }

  void _showReviewDialog(BuildContext context, Ground ground) {
    int rating = 5;
    final textController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Write a Review'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starVal = index + 1;
                  return IconButton(
                    icon: Icon(
                      starVal <= rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                    onPressed: () => setState(() => rating = starVal),
                  );
                }),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: textController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Your Experience',
                  hintText: 'Turf quality, lighting, amenities...',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final user = ref.read(authStateProvider).value;
                if (user == null) return;
                final review = GroundReview(
                  uid: user.uid,
                  rating: rating,
                  text: textController.text.trim(),
                  userName: user.displayName ?? 'Cricketer',
                  createdAt: DateTime.now(),
                );
                await ref.read(groundRepositoryProvider).submitReview(
                      groundId: ground.id,
                      review: review,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Review posted successfully!')),
                  );
                }
              },
              child: const Text('Post Review'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final groundAsync = ref.watch(groundDetailProvider(widget.groundId));
    final reviewsAsync = ref.watch(groundReviewsProvider(widget.groundId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: const Text('Ground Details'),
        actions: [
          if (groundAsync.value != null)
            IconButton(
              icon: const Icon(Icons.flag_outlined, color: Colors.grey),
              tooltip: 'Report listing',
              onPressed: () => _showReportDialog(context, groundAsync.value!),
            ),
        ],
      ),
      body: groundAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text(err.toString())),
        data: (ground) {
          if (ground == null) {
            return const Center(child: Text('Ground not found'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Banner / Photo Placeholder
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [
                        AppColors.lightPrimary.withValues(alpha: 0.8),
                        AppColors.lightPrimary,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Icon(Icons.stadium_outlined, size: 72, color: Colors.white38),
                      Positioned(
                        bottom: 12,
                        left: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${ground.pitchType.toUpperCase()} PITCH',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Name & Verified Badge
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        ground.name,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ),
                    if (ground.isVerifiedBadge)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.verified, size: 14, color: AppColors.success),
                            const SizedBox(width: 4),
                            Text(
                              l10n?.groundsVerifiedBadge ?? 'Verified',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 8),

                // Address & Open in Maps Intent
                InkWell(
                  onTap: () => _openMap(ground),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.map_outlined, size: 18, color: AppColors.lightPrimary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${ground.address}, ${ground.city}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.lightPrimary,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                        const Icon(Icons.open_in_new, size: 16, color: AppColors.lightPrimary),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Anti-fraud trust warning for "new" grounds
                if (ground.isNewlyListed)
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade300),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.blue, size: 20),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Newly Listed Ground: Operating under initial community verification. Pay at venue is guaranteed.',
                            style: TextStyle(fontSize: 12, color: Colors.blue),
                          ),
                        ),
                      ],
                    ),
                  ),

                const Divider(height: 24),

                // Facilities List
                const Text('Facilities & Amenities', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: ground.facilities.map((f) {
                    return Chip(
                      label: Text(f, style: const TextStyle(fontSize: 12)),
                      avatar: const Icon(Icons.check_circle_outline, size: 16, color: AppColors.success),
                    );
                  }).toList(),
                ),

                const Divider(height: 24),

                // Operating Hours
                const Text('Operating Hours', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 6),
                Text(
                  'Open daily from ${ground.openingHour}:00 AM to ${ground.closingHour}:00 PM',
                  style: const TextStyle(fontSize: 14, color: Colors.grey),
                ),

                const Divider(height: 24),

                // Reviews Header & List
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Player Reviews', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    TextButton.icon(
                      onPressed: () => _showReviewDialog(context, ground),
                      icon: const Icon(Icons.rate_review_outlined, size: 16),
                      label: const Text('Add Review'),
                    ),
                  ],
                ),
                reviewsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, _) => Text(err.toString()),
                  data: (reviews) {
                    if (reviews.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'No reviews yet. Be the first to review after your match!',
                          style: TextStyle(fontSize: 13, color: Colors.grey),
                        ),
                      );
                    }
                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: reviews.length,
                      separatorBuilder: (ctx, idx) => const Divider(height: 16),
                      itemBuilder: (context, i) {
                        final r = reviews[i];
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(r.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                const Spacer(),
                                Row(
                                  children: List.generate(
                                    5,
                                    (idx) => Icon(
                                      idx < r.rating ? Icons.star : Icons.star_border,
                                      size: 14,
                                      color: Colors.amber,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (r.text.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(r.text, style: const TextStyle(fontSize: 13)),
                            ],
                          ],
                        );
                      },
                    );
                  },
                ),

                const SizedBox(height: 80), // padding for sticky bottom bar
              ],
            ),
          );
        },
      ),
      bottomSheet: groundAsync.value != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : Colors.white,
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, -2))],
              ),
              child: SafeArea(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '₹${groundAsync.value!.pricePerHour}/hr',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.lightPrimary),
                        ),
                        const Text('Pay at Venue', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      ],
                    ),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                      onPressed: () => context.push('/grounds/${widget.groundId}/book'),
                      icon: const Icon(Icons.calendar_month),
                      label: const Text('Book Slot'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
