import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/theme/app_typography.dart';
import 'package:cricscore_flutter/core/theme/theme_provider.dart';
import 'package:cricscore_flutter/core/localization/locale_provider.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';
import 'package:cricscore_flutter/features/profile/presentation/delete_account_dialog.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/profile/presentation/profile_stats_provider.dart';
import 'package:cricscore_flutter/features/scoring/data/career_stats_service.dart';
import 'package:cricscore_flutter/features/scoring/presentation/widgets/career_stats_card.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Timer? _timeoutTimer;
  bool _timedOut = false;
  bool _isGenerating = false;
  String? _generateError;

  @override
  void initState() {
    super.initState();
    _startTimerIfNeeded();
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    super.dispose();
  }

  void _startTimerIfNeeded() {
    _timeoutTimer?.cancel();
    _timedOut = false;
    _timeoutTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        final profile = ref.read(userProfileProvider).value;
        if (profile?.playerCode == null || profile!.playerCode!.isEmpty) {
          setState(() {
            _timedOut = true;
          });
        }
      }
    });
  }

  Future<void> _retryGeneration() async {
    final authUser = ref.read(authStateProvider).value;
    if (authUser == null) return;

    setState(() {
      _isGenerating = true;
      _generateError = null;
      _timedOut = false;
    });
    _startTimerIfNeeded();

    try {
      await ref.read(authRepositoryProvider).ensurePlayerCode(authUser.uid);
      ref.invalidate(userProfileProvider);
    } catch (e) {
      if (mounted) {
        setState(() {
          _generateError = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out of CricScore?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.destructive,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).signOut();
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final deleted = await DeleteAccountDialog.show(context);
    if (deleted == true && context.mounted) {
      context.go('/auth');
    }
  }

  void _showPlayerQr(BuildContext context, String playerCode, String name) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final qrData = 'cricscore://player/$playerCode';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'My CricScore Player ID QR',
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.darkMutedForeground
                    : AppColors.lightMutedForeground,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 210,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF0F1A14),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF0F1A14),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              playerCode,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.5,
                fontFamily: 'monospace',
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Show this QR to team captain or scorer to add you',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.darkMutedForeground
                    : AppColors.lightMutedForeground,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: playerCode));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Copied $playerCode to clipboard'),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy, size: 18),
                    label: const Text('Copy ID'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.darkPrimary
                          : AppColors.lightPrimary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Share.share(
                        'My CricScore Player ID is $playerCode. Add me to your team!',
                        subject: 'My CricScore Player ID',
                      );
                    },
                    icon: const Icon(Icons.share, size: 18),
                    label: const Text('Share ID'),
                  ),
                ),
              ],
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
    final currentTheme = ref.watch(themeModeProvider);
    final userProfileAsync = ref.watch(userProfileProvider);
    final statsAsync = ref.watch(profileStatsProvider);
    final authUser = ref.watch(authStateProvider).value;

    final profile = userProfileAsync.value;
    final name = profile?.name.isNotEmpty == true
        ? profile!.name
        : (authUser?.displayName ?? 'Cricketer');
    final email = authUser?.email ?? 'No email';
    final role = profile?.role ?? 'All-rounder';
    final playerCode = profile?.playerCode ?? '';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'C';

    if (playerCode.isNotEmpty && _timeoutTimer != null) {
      _timeoutTimer?.cancel();
      _timeoutTimer = null;
    }

    if (userProfileAsync.hasValue &&
        profile != null &&
        playerCode.isEmpty &&
        !_isGenerating &&
        !_timedOut &&
        _generateError == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_isGenerating) {
          _retryGeneration();
        }
      });
    }

    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
        child: Column(
          children: [
            // Pinned Hero Header (Avatar, name, email, role chip, edit icon stay pinned)
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20, topInset + 8, 20, 20),
              decoration: const BoxDecoration(
                gradient: AppGradients.hero,
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Profile',
                        style: AppTypography.textTheme(Colors.white, Colors.white70).headlineMedium?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit_outlined, color: Colors.white),
                        onPressed: () => context.push('/profile-setup'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.4),
                            width: 2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              email,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                role,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(userProfileProvider);
                  ref.invalidate(profileStatsProvider);
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      // Player ID Card
                      Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'MY UNIQUE PLAYER ID',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                            color: isDark
                                ? AppColors.darkMutedForeground
                                : AppColors.lightMutedForeground,
                          ),
                        ),
                        if (playerCode.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.qr_code, size: 22),
                            tooltip: 'Show QR Code',
                            onPressed: () => _showPlayerQr(context, playerCode, name),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (playerCode.isNotEmpty)
                      Row(
                        children: [
                          Text(
                            playerCode,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2,
                              color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.copy, size: 18),
                            tooltip: 'Copy Player ID',
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: playerCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Copied Player ID: $playerCode'),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.share_outlined, size: 18),
                            tooltip: 'Share Player ID',
                            onPressed: () {
                              Share.share(
                                'Here is my CricScore Player ID: $playerCode\nAdd me to your team!',
                                subject: 'My CricScore Player ID',
                              );
                            },
                          ),
                        ],
                      )
                    else if (_timedOut || _generateError != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _generateError ?? 'Generation timed out (10s)',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.destructive,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Could not assign unique ID',
                                    style: TextStyle(fontSize: 11, color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _isGenerating ? null : _retryGeneration,
                              icon: _isGenerating
                                  ? const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.refresh, size: 16),
                              label: Text(_isGenerating ? 'Retrying…' : 'Retry'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                side: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Generating ID…',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                fontStyle: FontStyle.italic,
                                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: _retryGeneration,
                              icon: const Icon(Icons.refresh, size: 14),
                              label: const Text('Retry', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    Text(
                      'Give this ID to captains to add you to their squad without duplicates.',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.darkMutedForeground
                            : AppColors.lightMutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Stat Cards Row
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _StatCard(
                    label: 'Teams',
                    value: statsAsync.value?.teams.toString(),
                    icon: Icons.groups_outlined,
                    isLoading: statsAsync.isLoading,
                    hasError: statsAsync.hasError,
                    onRetry: () => ref.invalidate(profileStatsProvider),
                    onTap: () => context.go('/teams'),
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    label: 'Matches',
                    value: statsAsync.value?.matches.toString(),
                    icon: Icons.sports_cricket_outlined,
                    isLoading: statsAsync.isLoading,
                    hasError: statsAsync.hasError,
                    onRetry: () => ref.invalidate(profileStatsProvider),
                    onTap: () => context.go('/matches'),
                  ),
                  const SizedBox(width: 12),
                  _StatCard(
                    label: 'Bookings',
                    value: statsAsync.value?.bookings.toString(),
                    icon: Icons.calendar_today_outlined,
                    isLoading: statsAsync.isLoading,
                    hasError: statsAsync.hasError,
                    onRetry: () => ref.invalidate(profileStatsProvider),
                    onTap: () => context.push('/bookings'),
                  ),
                ],
              ),
            ),

            // My Career Stats
            Consumer(
              builder: (context, ref, _) {
                final user = ref.watch(authStateProvider).value;
                if (user == null) return const SizedBox.shrink();
                final careerAsync =
                    ref.watch(userCareerStatsProvider(user.uid));
                return CareerStatsCard(
                  title: 'My Career Statistics',
                  statsAsync: careerAsync,
                  onRetry: () =>
                      ref.invalidate(userCareerStatsProvider(user.uid)),
                );
              },
            ),

            // Options List
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.person_outline),
                      title: const Text('Edit Cricketer Profile'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/profile-setup'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        currentTheme == ThemeMode.dark
                            ? Icons.dark_mode_outlined
                            : currentTheme == ThemeMode.light
                                ? Icons.light_mode_outlined
                                : Icons.brightness_auto_outlined,
                      ),
                      title: const Text('Theme'),
                      subtitle: Text(
                        currentTheme == ThemeMode.light
                            ? 'Light'
                            : currentTheme == ThemeMode.dark
                                ? 'Dark'
                                : 'System default',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                      trailing: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode, size: 16),
                            tooltip: 'Light',
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode, size: 16),
                            tooltip: 'Dark',
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto, size: 16),
                            tooltip: 'System',
                          ),
                        ],
                        selected: {currentTheme},
                        showSelectedIcon: false,
                        style: const ButtonStyle(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onSelectionChanged: (Set<ThemeMode> newSelection) {
                          ref
                              .read(themeModeProvider.notifier)
                              .setTheme(newSelection.first);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    Consumer(
                      builder: (context, ref, _) {
                        final authRepo = ref.watch(authRepositoryProvider);
                        final isGoogleLinked = authRepo.isGoogleLinked;
                        return ListTile(
                          leading: Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                            ),
                            child: const Text(
                              'G',
                              style: TextStyle(
                                fontFamily: 'serif',
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4285F4),
                              ),
                            ),
                          ),
                          title: const Text('Google Account'),
                          subtitle: Text(
                            isGoogleLinked ? 'Connected' : 'Not linked',
                            style: TextStyle(
                              fontSize: 12,
                              color: isGoogleLinked
                                  ? AppColors.success
                                  : (isDark
                                      ? AppColors.darkMutedForeground
                                      : AppColors.lightMutedForeground),
                            ),
                          ),
                          trailing: isGoogleLinked
                              ? const Icon(Icons.check_circle,
                                  color: AppColors.success, size: 20)
                              : TextButton(
                                  onPressed: () async {
                                    final success = await ref
                                        .read(authControllerProvider.notifier)
                                        .linkWithGoogle();
                                    if (context.mounted) {
                                      if (success) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                                'Google account linked successfully!'),
                                            backgroundColor: AppColors.success,
                                          ),
                                        );
                                      } else {
                                        final error = ref
                                                .read(authControllerProvider)
                                                .errorMessage ??
                                            'Failed to link Google account.';
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content: Text(error),
                                            backgroundColor:
                                                AppColors.destructive,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  child: const Text('Link Google'),
                                ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    Consumer(
                      builder: (context, ref, _) {
                        final currentLocale = ref.watch(localeProvider);
                        final currentLangCode = currentLocale?.languageCode ?? 'system';
                        return ListTile(
                          leading: const Icon(Icons.language_outlined),
                          title: Text(l10n?.profileLanguage ?? 'Language'),
                          subtitle: Text(
                            currentLocale == null
                                ? (l10n?.profileLanguageSystem ?? 'System default')
                                : (currentLocale.languageCode == 'hi' ? 'हिंदी (Hindi)' : 'English'),
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                            ),
                          ),
                          trailing: SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value: 'en',
                                label: Text('EN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                tooltip: 'English',
                              ),
                              ButtonSegment(
                                value: 'hi',
                                label: Text('HI', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                                tooltip: 'हिंदी',
                              ),
                              ButtonSegment(
                                value: 'system',
                                icon: Icon(Icons.brightness_auto, size: 14),
                                tooltip: 'System default',
                              ),
                            ],
                            selected: {currentLangCode},
                            showSelectedIcon: false,
                            style: const ButtonStyle(
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onSelectionChanged: (Set<String> sel) {
                              final code = sel.first;
                              ref.read(localeProvider.notifier).setLocale(code == 'system' ? null : code);
                            },
                          ),
                        );
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.help_outline),
                      title: Text(l10n?.profileHelpRules ?? 'Help & Cricket Rules'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/help-rules'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.privacy_tip_outlined),
                      title: Text(l10n?.profilePrivacyPolicy ?? 'Privacy Policy'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/privacy-policy'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.gavel_outlined),
                      title: Text(l10n?.profileTerms ?? 'Terms of Service'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/terms'),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text(l10n?.profileAbout ?? 'About CricScore'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/about'),
                    ),
                    const Divider(height: 1),
                    Consumer(
                      builder: (context, ref, _) {
                        final prefs = ref.watch(sharedPreferencesProvider);
                        final isTelemetryEnabled = prefs.getBool('share_usage_data') ?? false;
                        return SwitchListTile(
                          secondary: const Icon(Icons.analytics_outlined),
                          title: Text(
                            l10n?.profileShareUsageData ?? 'Share anonymous usage data',
                            style: const TextStyle(fontSize: 14),
                          ),
                          subtitle: Text(
                            l10n?.profileShareUsageSubtitle ?? 'Helps improve stability and scoring features',
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                            ),
                          ),
                          value: isTelemetryEnabled,
                          onChanged: (val) async {
                            await prefs.setBool('share_usage_data', val);
                            ref.invalidate(sharedPreferencesProvider);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Danger Zone
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.logout, color: AppColors.destructive),
                      title: const Text(
                        'Sign Out',
                        style: TextStyle(color: AppColors.destructive, fontWeight: FontWeight.w600),
                      ),
                      onTap: () => _confirmSignOut(context),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.delete_forever_outlined, color: AppColors.destructive),
                      title: const Text(
                        'Delete Account',
                        style: TextStyle(color: AppColors.destructive),
                      ),
                      onTap: () => _confirmDeleteAccount(context),
                    ),
                  ],
                ),
              ),
            ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool hasError;
  final VoidCallback? onRetry;

  const _StatCard({
    required this.label,
    this.value,
    required this.icon,
    this.onTap,
    this.isLoading = false,
    this.hasError = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              children: [
                Icon(icon, size: 22, color: AppColors.lightPrimary),
                const SizedBox(height: 6),
                if (isLoading)
                  Container(
                    width: 28,
                    height: 20,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  )
                else if (hasError)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '—',
                        style: AppTypography.scoreNumber(
                          fontSize: 18,
                          color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                        ),
                      ),
                      if (onRetry != null)
                        InkWell(
                          onTap: onRetry,
                          child: const Padding(
                            padding: EdgeInsets.only(left: 4),
                            child: Icon(Icons.refresh, size: 14, color: AppColors.lightPrimary),
                          ),
                        ),
                    ],
                  )
                else
                  Text(
                    value ?? '0',
                    style: AppTypography.scoreNumber(
                      fontSize: 20,
                      color: isDark ? Colors.white : AppColors.lightForeground,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.darkMutedForeground : AppColors.lightMutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
