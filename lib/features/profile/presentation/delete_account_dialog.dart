import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/scoring/presentation/scoring_controller.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const DeleteAccountDialog(),
    );
  }

  @override
  ConsumerState<DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isDeleting = false;
  String? _errorMessage;
  int _unsyncedCount = 0;

  @override
  void initState() {
    super.initState();
    _checkUnsynced();
  }

  Future<void> _checkUnsynced() async {
    try {
      final count = await ref.read(scoringLocalDbProvider).getTotalPendingCount();
      if (mounted) setState(() => _unsyncedCount = count);
    } catch (_) {}
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleDelete() async {
    final authUser = ref.read(authStateProvider).value;
    if (authUser == null) return;
    final l10n = AppLocalizations.of(context);

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    final pass = _passwordController.text.trim();
    final success = await ref.read(authControllerProvider.notifier).deleteAccount(
          password: pass.isNotEmpty ? pass : null,
        );

    if (mounted) {
      if (success) {
        // Clear local database
        try {
          await ref.read(scoringLocalDbProvider).clearAll();
        } catch (_) {}

        // Clear user shared preferences
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove('cached_player_code_${authUser.uid}');
        } catch (_) {}

        ref.invalidate(authStateProvider);
        ref.invalidate(userProfileProvider);
        ref.invalidate(myTeamsProvider);

        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context, rootNavigator: true).pop(true);
        context.go('/auth');
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n?.accountDeletedSuccess ?? 'Account deleted successfully'),
            backgroundColor: AppColors.success,
          ),
        );
      } else {
        final err = ref.read(authControllerProvider).errorMessage;
        setState(() {
          _isDeleting = false;
          _errorMessage = err ?? 'Failed to delete account. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);
    final authUser = ref.watch(authStateProvider).value;
    final isGoogleUser = authUser?.providerData.any((p) => p.providerId == 'google.com') ?? false;
    final isPasswordUser = authUser?.providerData.any((p) => p.providerId == 'password') ?? false;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppColors.destructive, size: 28),
          const SizedBox(width: 8),
          Text(l10n?.profileDeleteAccount ?? 'Delete Account'),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.profileDeleteWarning ??
                  'This action is permanent and cannot be undone. All your personal cricket data will be removed.',
              style: const TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            if (_unsyncedCount > 0) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.shade700),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.sync_problem, color: Colors.amber, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You have $_unsyncedCount unsynced match events that will be lost.',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: (isDark ? Colors.white : Colors.black).withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('What will be permanently deleted:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                  SizedBox(height: 6),
                  Text('• Your Cricketer Profile and Unique Player ID', style: TextStyle(fontSize: 12)),
                  Text('• Team memberships and pending join requests', style: TextStyle(fontSize: 12)),
                  Text('• Followed matches and in-app notifications', style: TextStyle(fontSize: 12)),
                  Text('• Firebase account and login credentials', style: TextStyle(fontSize: 12)),
                  SizedBox(height: 8),
                  Text(
                    'Note: Completed match scorecards with other teams will be preserved with your name shown as "Deleted user" to protect historical match records.',
                    style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (isGoogleUser) ...[
              const Text(
                'Security Check: Confirming will prompt you to verify with your Google account.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ] else if (isPasswordUser) ...[
              Text(
                '${l10n?.authPassword ?? 'Password'}:',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: l10n?.authPassword ?? 'Password',
                  prefixIcon: const Icon(Icons.lock_outline, size: 20),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
            ] else ...[
              const Text(
                'Security Check: Your account will be permanently deleted.',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.destructive.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppColors.destructive, fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isDeleting ? null : () => Navigator.pop(context, false),
          child: Text(l10n?.btnCancel ?? 'Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.destructive,
            foregroundColor: Colors.white,
          ),
          onPressed: _isDeleting ? null : _handleDelete,
          child: _isDeleting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(l10n?.profileConfirmDelete ?? 'Permanently Delete'),
        ),
      ],
    );
  }
}

