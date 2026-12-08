import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/utils/app_settings.dart';
import 'package:cricscore_flutter/core/utils/code_utils.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/features/teams/repositories/team_repository.dart';

class AddPlayerScreen extends ConsumerStatefulWidget {
  final Team team;
  const AddPlayerScreen({super.key, required this.team});

  @override
  ConsumerState<AddPlayerScreen> createState() => _AddPlayerScreenState();
}

class _AddPlayerScreenState extends ConsumerState<AddPlayerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final TextEditingController _playerIdController = TextEditingController();
  final TextEditingController _nameSearchController = TextEditingController();

  MobileScannerController? _scannerController;
  bool _isCameraDenied = false;
  bool _isCameraPermanentlyDenied = false;
  bool _isProcessingScan = false;

  bool _isLookingUp = false;
  String? _lookupError;
  Map<String, dynamic>? _selectedPlayer; // {uid, name, role, avatarUrl, playerCode, city}
  String _selectedRole = 'All-rounder';

  bool _isAdding = false;
  String? _addError;
  bool _isAlreadyOnRoster = false;

  List<Map<String, dynamic>> _nameSearchResults = [];
  bool _isSearchingName = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tabController = TabController(length: 3, vsync: this);
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
    );

    _tabController.addListener(() {
      if (_tabController.index != 1) {
        debugPrint('[Admin Scanner] Tab changed, stopping scanner');
        _scannerController?.stop();
      } else {
        debugPrint('[Admin Scanner] Tab changed to scan, starting scanner');
        _isProcessingScan = false;
        _scannerController?.start();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[Admin Scanner] App lifecycle changed: $state, tabIndex: ${_tabController.index}');
    if (state == AppLifecycleState.resumed && _tabController.index == 1) {
      _isProcessingScan = false;
      _scannerController?.start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      debugPrint('[Admin Scanner] Pausing scanner');
      _scannerController?.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _playerIdController.dispose();
    _nameSearchController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _lookupPlayerByCode(String raw) async {
    final normalized = CodeUtils.normalizePlayerCode(raw);
    if (normalized == CodeUtils.playerCodePrefix) return;

    setState(() {
      _isLookingUp = true;
      _lookupError = null;
      _selectedPlayer = null;
      _isAlreadyOnRoster = false;
    });

    try {
      final authRepo = ref.read(authRepositoryProvider);
      final playerInfo = await authRepo.lookupPlayerByCode(normalized);

      if (playerInfo == null) {
        setState(() {
          _isLookingUp = false;
          _lookupError = 'No player found with Player ID: $normalized';
        });
        return;
      }

      await _selectCandidatePlayer(playerInfo);
    } catch (e) {
      setState(() {
        _isLookingUp = false;
        _lookupError = 'Error finding player: $e';
      });
    }
  }

  Future<void> _selectCandidatePlayer(Map<String, dynamic> player) async {
    final uid = player['uid'] ?? player['id'] as String;
    final repo = ref.read(teamRepositoryProvider);
    final inTeam = await repo.isPlayerInTeam(widget.team.id, uid);

    setState(() {
      _isLookingUp = false;
      _selectedPlayer = {
        'uid': uid,
        'name': player['name'] ?? 'Player',
        'role': player['role'] ?? 'All-rounder',
        'avatarUrl': player['avatarUrl'],
        'playerCode': player['playerCode'] ?? '',
        'city': player['city'] ?? '',
      };
      _selectedRole = player['role'] ?? 'All-rounder';
      _isAlreadyOnRoster = inTeam;
      _lookupError = null;
    });
  }

  Future<void> _onSearchName(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _nameSearchResults = []);
      return;
    }

    setState(() => _isSearchingName = true);
    try {
      final repo = ref.read(teamRepositoryProvider);
      final results = await repo.searchUsers(query.trim());
      if (mounted) {
        setState(() {
          _nameSearchResults = results;
          _isSearchingName = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isSearchingName = false);
    }
  }

  Future<void> _confirmAddPlayer() async {
    final player = _selectedPlayer;
    if (player == null || _isAlreadyOnRoster) return;

    setState(() {
      _isAdding = true;
      _addError = null;
    });

    try {
      final repo = ref.read(teamRepositoryProvider);
      await repo.addPlayerByAdmin(
        widget.team.id,
        uid: player['uid'] as String,
        name: player['name'] as String,
        avatarUrl: player['avatarUrl'] as String?,
        playerCode: player['playerCode'] as String?,
        role: _selectedRole,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${player['name']} added to squad!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isAdding = false;
          _addError = e.toString().replaceAll('Exception: ', '');
        });
      }
    }
  }

  Future<void> _pastePlayerId() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      final raw = data.text!.trim();
      final normalized = CodeUtils.normalizePlayerCode(raw);
      _playerIdController.text = normalized;
      _lookupPlayerByCode(normalized);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Player to Squad'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          indicatorColor:
              isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          tabs: const [
            Tab(icon: Icon(Icons.badge_outlined), text: 'Player ID'),
            Tab(icon: Icon(Icons.qr_code_scanner), text: 'Scan QR'),
            Tab(icon: Icon(Icons.search), text: 'Search Name'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Confirmation Card if player picked
          if (_selectedPlayer != null)
            _buildConfirmationCard(isDark)
          else if (_isLookingUp)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_lookupError != null)
            _buildLookupError(isDark),

          // Main Tabs
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildPlayerIdTab(isDark),
                _buildQrScannerTab(isDark),
                _buildNameSearchTab(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 1: Player ID ──────────────────────────────────────────────

  Widget _buildPlayerIdTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : AppColors.lightCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter Player ID',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Every player has a unique ID like "CS-7K3M9Q"',
              style: TextStyle(
                fontSize: 12,
                color: isDark
                    ? AppColors.darkMutedForeground
                    : AppColors.lightMutedForeground,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _playerIdController,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(
                fontSize: 20,
                letterSpacing: 2,
                fontWeight: FontWeight.bold,
              ),
              decoration: InputDecoration(
                hintText: 'E.g. CS-7K3M9Q',
                prefixIcon: const Icon(Icons.badge),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.paste_outlined),
                  tooltip: 'Paste',
                  onPressed: _pastePlayerId,
                ),
              ),
              onSubmitted: (val) => _lookupPlayerByCode(val),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  if (_playerIdController.text.trim().isNotEmpty) {
                    _lookupPlayerByCode(_playerIdController.text.trim());
                  }
                },
                icon: const Icon(Icons.search),
                label: const Text(
                  'Find Player',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Tab 2: Scan QR ────────────────────────────────────────────────

  Widget _buildQrScannerTab(bool isDark) {
    if (_isCameraDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography_outlined,
                  size: 64, color: AppColors.destructive),
              const SizedBox(height: 16),
              Text(
                _isCameraPermanentlyDenied
                    ? 'Camera Access Permanently Denied'
                    : 'Camera Access Denied',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _isCameraPermanentlyDenied
                    ? 'Camera access is required to scan player QR cards. Please open app settings to grant permission, or enter Player ID manually.'
                    : 'Please grant camera permission to scan player QR cards, or type the Player ID manually.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (_isCameraPermanentlyDenied)
                ElevatedButton.icon(
                  onPressed: () => AppSettings.openAppSettings(),
                  icon: const Icon(Icons.settings),
                  label: const Text('Open App Settings'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                    foregroundColor: Colors.white,
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await _scannerController?.start();
                    } catch (_) {}
                    final status = await AppSettings.checkCameraPermission();
                    if (mounted) {
                      setState(() {
                        _isCameraDenied = status != 'granted';
                        _isCameraPermanentlyDenied = status == 'permanently_denied';
                      });
                    }
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: const Text('Grant Camera Permission'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                    foregroundColor: Colors.white,
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _tabController.animateTo(0),
                icon: const Icon(Icons.keyboard),
                label: const Text('Enter Player ID'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth > 0 ? constraints.maxWidth : 300.0;
        final height = constraints.maxHeight > 0 ? constraints.maxHeight : 300.0;

        return Stack(
          fit: StackFit.expand,
          children: [
            SizedBox(
              width: width,
              height: height,
              child: MobileScanner(
                fit: BoxFit.cover,
                controller: _scannerController,
                onDetect: (capture) {
                  if (_isProcessingScan) return;
                  final barcodes = capture.barcodes;
                  for (final barcode in barcodes) {
                    final raw = barcode.rawValue;
                    if (raw != null && raw.isNotEmpty) {
                      debugPrint('[Admin Scanner] Barcode detected: $raw');
                      final normalized = CodeUtils.normalizePlayerCode(raw);
                      if (CodeUtils.isValidPlayerCode(normalized)) {
                        _isProcessingScan = true;
                        HapticFeedback.mediumImpact();
                        _scannerController?.stop();
                        _lookupPlayerByCode(normalized);
                        break;
                      }
                    }
                  }
                },
                errorBuilder: (context, error, child) {
                  debugPrint('[Admin Scanner] errorBuilder: ${error.errorCode}');
                  final isPermission =
                      error.errorCode == MobileScannerErrorCode.permissionDenied;
                  if (isPermission) {
                    AppSettings.markCameraPermissionRequested();
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) async {
                    if (mounted) {
                      final status = await AppSettings.checkCameraPermission();
                      setState(() {
                        _isCameraDenied = true;
                        _isCameraPermanentlyDenied = status == 'permanently_denied';
                      });
                    }
                  });
                  return Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                },
              ),
            ),

            // Scanning Target Box (IgnorePointer so touches pass through)
            IgnorePointer(
              child: Align(
                alignment: Alignment.center,
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    color: Colors.black.withValues(alpha: 0.15),
                  ),
                ),
              ),
            ),

            Positioned(
              bottom: 24,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.qr_code, color: Colors.white, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Scan player’s CricScore ID QR code',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ── Tab 3: Name Search ────────────────────────────────────────────

  Widget _buildNameSearchTab(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _nameSearchController,
            decoration: InputDecoration(
              hintText: 'Search player by name…',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _isSearchingName
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : null,
            ),
            onChanged: _onSearchName,
          ),
        ),
        Expanded(
          child: _nameSearchResults.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      _nameSearchController.text.trim().isEmpty
                          ? 'Type a player’s name to search'
                          : 'No registered players found matching "${_nameSearchController.text.trim()}"',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkMutedForeground
                            : AppColors.lightMutedForeground,
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _nameSearchResults.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final item = _nameSearchResults[idx];
                    final name = item['name'] as String? ?? 'Player';
                    final city = item['city'] as String? ?? '';
                    final playerCode = item['playerCode'] as String? ?? '';
                    final role = item['role'] as String? ?? 'All-rounder';
                    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';

                    return ListTile(
                      tileColor:
                          isDark ? AppColors.darkCard : AppColors.lightCard,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightBorder,
                        ),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: isDark
                            ? AppColors.darkPitch
                            : AppColors.lightPrimary,
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (playerCode.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? Colors.white12
                                    : Colors.black.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                playerCode,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(
                        city.isNotEmpty ? '$role · $city' : role,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                      trailing: const Icon(Icons.add_circle_outline),
                      onTap: () => _selectCandidatePlayer(item),
                    );
                  },
                ),
        ),
      ],
    );
  }

  // ── Error Widget ──────────────────────────────────────────────────

  Widget _buildLookupError(bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.destructive.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.destructive, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _lookupError!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: AppColors.destructive),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() => _lookupError = null),
          ),
        ],
      ),
    );
  }

  // ── Confirmation Card ─────────────────────────────────────────────

  Widget _buildConfirmationCard(bool isDark) {
    final player = _selectedPlayer!;
    final name = player['name'] as String;
    final playerCode = player['playerCode'] as String;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'P';
    final isFull = widget.team.memberCount >= TeamRepository.maxRosterSize;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: isDark
                    ? AppColors.darkPrimary
                    : AppColors.lightPrimary,
                child: Text(
                  initial,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (playerCode.isNotEmpty)
                      Text(
                        'Player ID: $playerCode',
                        style: TextStyle(
                          fontSize: 12,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => setState(() => _selectedPlayer = null),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Role dropdown
          DropdownButtonFormField<String>(
            initialValue: _selectedRole,
            decoration: const InputDecoration(
              labelText: 'Squad Role',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            items: const [
              DropdownMenuItem(
                  value: 'All-rounder', child: Text('All-rounder')),
              DropdownMenuItem(value: 'Batter', child: Text('Batter')),
              DropdownMenuItem(value: 'Bowler', child: Text('Bowler')),
              DropdownMenuItem(
                  value: 'Wicketkeeper', child: Text('Wicketkeeper')),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _selectedRole = val);
            },
          ),
          const SizedBox(height: 16),

          if (_isAlreadyOnRoster)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      color: AppColors.warning, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This player is already on the team roster.',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (isFull)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.destructive.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.error_outline,
                      color: AppColors.destructive, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Team roster is full (max 25 players). Remove a player first.',
                      style: TextStyle(
                        color: AppColors.destructive,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isDark
                      ? AppColors.darkPrimary
                      : AppColors.lightPrimary,
                  foregroundColor: isDark ? Colors.black : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isAdding ? null : _confirmAddPlayer,
                icon: _isAdding
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.person_add),
                label: const Text(
                  'Confirm & Add to Squad',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),

          if (_addError != null) ...[
            const SizedBox(height: 8),
            Text(
              _addError!,
              style: const TextStyle(
                color: AppColors.destructive,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
