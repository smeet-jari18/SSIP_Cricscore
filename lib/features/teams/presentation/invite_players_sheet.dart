import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_invite.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';

class InvitePlayersSheet extends ConsumerStatefulWidget {
  final Team team;
  const InvitePlayersSheet({super.key, required this.team});

  static Future<void> show(BuildContext context, Team team) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => InvitePlayersSheet(team: team),
    );
  }

  @override
  ConsumerState<InvitePlayersSheet> createState() => _InvitePlayersSheetState();
}

class _InvitePlayersSheetState extends ConsumerState<InvitePlayersSheet> {
  bool _loading = true;
  String? _errorMessage;
  TeamInvite? _invite;

  @override
  void initState() {
    super.initState();
    _loadInvite();
  }

  Future<void> _loadInvite() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final currentUser = ref.read(authStateProvider).value;
    if (currentUser == null) {
      setState(() {
        _loading = false;
        _errorMessage = 'Must be signed in to manage invites';
      });
      return;
    }

    try {
      final repo = ref.read(teamRepositoryProvider);
      final invite = await repo.getOrCreateTeamInvite(widget.team.id, currentUser.uid);
      if (mounted) {
        setState(() {
          _invite = invite;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load invite: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Copied invite code: $code'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _shareInvite(String code) async {
    final link = 'cricscore://join/$code';
    final text =
        'Join my cricket team "${widget.team.name}" on CricScore! Code: $code\n$link';
    await Share.share(text, subject: 'Join ${widget.team.name}');
  }

  Future<void> _regenerateCode() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Regenerate invite code?'),
        content: const Text(
          'The existing invite link and QR code will immediately stop working. Any pending players must use the new code.',
        ),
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
            child: const Text('Regenerate'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _loading = true);
    final currentUser = ref.read(authStateProvider).value;
    if (currentUser == null) return;

    try {
      final repo = ref.read(teamRepositoryProvider);
      final newInvite =
          await repo.regenerateInviteCode(widget.team.id, currentUser.uid);
      if (mounted) {
        setState(() {
          _invite = newInvite;
          _loading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('New invite code generated'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.destructive,
          ),
        );
      }
    }
  }

  Future<void> _togglePause(bool active) async {
    if (_invite == null) return;
    try {
      final repo = ref.read(teamRepositoryProvider);
      await repo.setInviteActive(_invite!.code, active);
      setState(() {
        _invite = _invite!.copyWith(active: active);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e')),
        );
      }
    }
  }

  Future<void> _showExpiryPicker() async {
    if (_invite == null) return;

    final selected = await showModalBottomSheet<Duration?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Set invite code expiry',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.timer_outlined),
              title: const Text('24 hours'),
              onTap: () => Navigator.pop(ctx, const Duration(hours: 24)),
            ),
            ListTile(
              leading: const Icon(Icons.date_range_outlined),
              title: const Text('7 days'),
              onTap: () => Navigator.pop(ctx, const Duration(days: 7)),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_month_outlined),
              title: const Text('30 days'),
              onTap: () => Navigator.pop(ctx, const Duration(days: 30)),
            ),
            ListTile(
              leading: const Icon(Icons.all_inclusive),
              title: const Text('Never expires'),
              onTap: () => Navigator.pop(ctx, Duration.zero),
            ),
          ],
        ),
      ),
    );

    if (selected == null) return;

    DateTime? newExpiry;
    if (selected != Duration.zero) {
      newExpiry = DateTime.now().add(selected);
    }

    try {
      final repo = ref.read(teamRepositoryProvider);
      await repo.setInviteExpiry(_invite!.code, newExpiry);
      setState(() {
        _invite = _invite!.copyWith(expiresAt: newExpiry);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newExpiry != null
                ? 'Invite expires on ${DateFormat.yMMMd().format(newExpiry)}'
                : 'Invite set to never expire'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update expiry: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final invite = _invite;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),

            // Title
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Invite Players',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.team.name,
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark
                            ? AppColors.darkMutedForeground
                            : AppColors.lightMutedForeground,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: CircularProgressIndicator(),
              )
            else if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline,
                        color: AppColors.destructive, size: 40),
                    const SizedBox(height: 8),
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadInvite,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            else if (invite != null) ...[
              // QR Code Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    QrImageView(
                      data: 'cricscore://join/${invite.code}',
                      version: QrVersions.auto,
                      size: 180,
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
                    const SizedBox(height: 8),
                    const Text(
                      'Scan with CricScore app',
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF5B6B62),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // 6-Character Code Display with Copy Button
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TEAM INVITE CODE',
                          style: TextStyle(
                            fontSize: 10,
                            letterSpacing: 1.2,
                            fontWeight: FontWeight.bold,
                            color: isDark
                                ? AppColors.darkMutedForeground
                                : AppColors.lightMutedForeground,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          invite.code,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 4,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _copyCode(invite.code),
                      icon: const Icon(Icons.copy, size: 16),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Share Link Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _shareInvite(invite.code),
                  icon: const Icon(Icons.share_outlined),
                  label: const Text(
                    'Share Invite Link',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Controls Card (Pause, Expiry, Regenerate)
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: Column(
                  children: [
                    // Pause toggle
                    SwitchListTile(
                      title: const Text('Allow new joins',
                          style: TextStyle(fontSize: 14)),
                      subtitle: Text(
                        invite.active
                            ? 'Anyone with code can request'
                            : 'Invites currently paused',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                      value: invite.active,
                      activeThumbColor: isDark
                          ? AppColors.darkPrimary
                          : AppColors.lightPrimary,
                      onChanged: _togglePause,
                    ),
                    const Divider(height: 1),

                    // Expiry tile
                    ListTile(
                      title: const Text('Invite Expiry',
                          style: TextStyle(fontSize: 14)),
                      subtitle: Text(
                        invite.expiresAt != null
                            ? 'Expires on ${DateFormat.yMMMd().add_jm().format(invite.expiresAt!)}'
                            : 'Does not expire',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right, size: 18),
                      onTap: _showExpiryPicker,
                    ),
                    const Divider(height: 1),

                    // Regenerate Code
                    ListTile(
                      leading: const Icon(Icons.refresh,
                          color: AppColors.destructive, size: 20),
                      title: const Text(
                        'Regenerate Code',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.destructive,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: _regenerateCode,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
