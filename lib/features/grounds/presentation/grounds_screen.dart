import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/grounds/data/ground_repository.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class GroundsScreen extends ConsumerStatefulWidget {
  const GroundsScreen({super.key});

  @override
  ConsumerState<GroundsScreen> createState() => _GroundsScreenState();
}

class _GroundsScreenState extends ConsumerState<GroundsScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  static const _facilitiesList = [
    'All',
    'Turf Pitch',
    'Practice Nets',
    'Floodlights',
    'Pavilion',
    'Parking',
    'Drinking Water',
    'Washrooms',
  ];

  static const _citiesList = [
    'All',
    'Surat',
    'Ahmedabad',
    'Mumbai',
    'Pune',
    'Delhi',
    'Bengaluru',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final groundsAsync = ref.watch(groundsStreamProvider);
    final isAdminAsync = ref.watch(isAdminProvider);
    final myAppAsync = ref.watch(myGroundApplicationProvider);

    final selectedCity = ref.watch(groundsFilterCityProvider);
    final selectedFacility = ref.watch(groundsFilterFacilityProvider);
    final ownerGrounds = ref.watch(ownerGroundsProvider).value ?? const [];

    final isAdmin = isAdminAsync.value ?? false;
    final hasApplication = myAppAsync.value != null;
    final isApprovedOwner = myAppAsync.value?.status == 'approved';

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.groundsTitle ?? 'Grounds'),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_today_outlined),
            tooltip: l10n?.myBookingsTitle ?? 'My Bookings',
            onPressed: () => context.push('/bookings'),
          ),
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.warning),
              tooltip: l10n?.groundsAdminReview ?? 'Admin Review',
              onPressed: () => context.push('/admin/grounds'),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search & Quick Action Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: l10n?.groundsSearchHint ?? 'Search grounds...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(
                          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                        ),
                      ),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                  ),
                ),
                const SizedBox(width: 8),
                if (isApprovedOwner)
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/owner/dashboard'),
                    icon: const Icon(Icons.dashboard_outlined, size: 18),
                    label: Text(l10n?.groundsOwnerDashboard ?? 'Dashboard'),
                  )
                else
                  OutlinedButton.icon(
                    onPressed: () => context.push('/grounds/apply'),
                    icon: const Icon(Icons.add_business_outlined, size: 18),
                    label: Text(
                      hasApplication ? 'Application' : (l10n?.groundsBecomeOwner ?? 'List Ground'),
                    ),
                  ),
              ],
            ),
          ),

          // Filters: City and Facility Horizontal Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                // City Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedCity,
                      isDense: true,
                      icon: const Icon(Icons.arrow_drop_down, size: 20),
                      items: _citiesList.map((city) {
                        return DropdownMenuItem(
                          value: city,
                          child: Text(
                            city == 'All' ? (l10n?.groundsFilterAll ?? 'All Cities') : city,
                            style: const TextStyle(fontSize: 13),
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          ref.read(groundsFilterCityProvider.notifier).setCity(val);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),

                // Facility Chips
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _facilitiesList.map((fac) {
                        final isSelected = selectedFacility == fac;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: Text(
                              fac == 'All' ? (l10n?.groundsFilterAll ?? 'All') : fac,
                              style: TextStyle(
                                fontSize: 12,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark ? Colors.white70 : Colors.black87),
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.lightPrimary,
                            checkmarkColor: Colors.white,
                            onSelected: (selected) {
                              ref
                                  .read(groundsFilterFacilityProvider.notifier)
                                  .setFacility(selected ? fac : 'All');
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 12),

          if (ownerGrounds.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push('/owner/dashboard'),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.lightPrimary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.lightPrimary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.stadium_outlined, color: AppColors.lightPrimary, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Listed Grounds (${ownerGrounds.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ownerGrounds.map((g) => '${g.name} (${g.verified ? "Verified" : "Under Review"})').join(', '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
          ],

          // Grounds List Stream
          Expanded(
            child: groundsAsync.when(
              loading: () => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: 4,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) => Container(
                  height: 120,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : AppColors.lightCard,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.stadium_outlined, color: Colors.grey, size: 32),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 16,
                              width: 140,
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: 12,
                              width: 100,
                              decoration: BoxDecoration(
                                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              height: 18,
                              width: 70,
                              decoration: BoxDecoration(
                                color: AppColors.lightPrimary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              error: (err, stack) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline, size: 48, color: AppColors.destructive),
                      const SizedBox(height: 12),
                      const Text(
                        'Failed to load grounds',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        kDebugMode
                            ? err.toString()
                            : (l10n?.errorGeneric ?? 'Could not load grounds. Please check your connection.'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => ref.invalidate(groundsStreamProvider),
                        icon: const Icon(Icons.refresh, size: 18),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (grounds) {
                final filtered = grounds.where((g) {
                  if (_searchQuery.isEmpty) return true;
                  return g.name.toLowerCase().contains(_searchQuery) ||
                      g.city.toLowerCase().contains(_searchQuery) ||
                      g.address.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.stadium_outlined, size: 56, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(
                            l10n?.groundsEmpty ?? 'No grounds near you yet',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Be the first to list a cricket turf or ground in your area, or play with a custom location.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: Colors.grey),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.icon(
                                onPressed: () => context.push('/grounds/apply'),
                                icon: const Icon(Icons.add_business_outlined, size: 18),
                                label: const Text('Become a ground owner'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => context.push('/create'),
                                icon: const Icon(Icons.sports_cricket_outlined, size: 18),
                                label: const Text('Create match with free-text ground'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: filtered.length,
                  separatorBuilder: (ctx, i) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final ground = filtered[index];
                    return _GroundCard(ground: ground);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _GroundCard extends StatelessWidget {
  final Ground ground;

  const _GroundCard({required this.ground});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return Material(
      color: isDark ? AppColors.darkCard : AppColors.lightCard,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/grounds/${ground.id}'),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: Ground Icon / Name / Badges
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.lightPrimary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.stadium_outlined,
                      color: AppColors.lightPrimary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ground.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            if (ground.isVerifiedBadge)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.verified, size: 12, color: AppColors.success),
                                    const SizedBox(width: 3),
                                    Text(
                                      l10n?.groundsVerifiedBadge ?? 'Verified',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (ground.isNewlyListed)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  l10n?.groundsNewBadge ?? 'New',
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                '${ground.city} · ${ground.address}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Facilities & Pitch Type Chips
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _BadgeChip(label: '${ground.pitchType.toUpperCase()} PITCH'),
                  ...ground.facilities.take(3).map((f) => _BadgeChip(label: f)),
                ],
              ),

              const Divider(height: 20),

              // Bottom Price & Book Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n?.groundsPerHour(ground.pricePerHour) ?? '₹${ground.pricePerHour}/hr',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.lightPrimary,
                        ),
                      ),
                      Text(
                        '${ground.openingHour}:00 - ${ground.closingHour}:00',
                        style: const TextStyle(fontSize: 11, color: Colors.grey),
                      ),
                    ],
                  ),
                  FilledButton.icon(
                    onPressed: () => context.push('/grounds/${ground.id}/book'),
                    icon: const Icon(Icons.event_available, size: 16),
                    label: Text(l10n?.groundsBookSlot ?? 'Book Slot'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeChip extends StatelessWidget {
  final String label;

  const _BadgeChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
      ),
    );
  }
}
