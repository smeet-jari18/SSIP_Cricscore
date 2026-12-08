import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/core/utils/app_settings.dart';
import 'package:cricscore_flutter/core/utils/code_utils.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/teams/models/join_request.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';
import 'package:cricscore_flutter/features/teams/models/team_invite.dart';
import 'package:cricscore_flutter/features/teams/presentation/team_providers.dart';
import 'package:cricscore_flutter/l10n/app_localizations.dart';

class JoinTeamScreen extends ConsumerStatefulWidget {
  final String? initialCode;
  const JoinTeamScreen({super.key, this.initialCode});

  @override
  ConsumerState<JoinTeamScreen> createState() => _JoinTeamScreenState();
}

class _JoinTeamScreenState extends ConsumerState<JoinTeamScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController;
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _browseSearchController = TextEditingController();

  MobileScannerController? _scannerController;
  bool _isCameraDenied = false;
  bool _isCameraPermanentlyDenied = false;
  bool _isTorchOn = false;
  bool _isProcessingScan = false;
  bool _isResolving = false;
  String? _resolveError;
  InviteResolutionResult? _resolvedResult;
  Team? _previewTeam;
  String _joinSource = 'code';

  bool _isSubmittingRequest = false;
  String? _submitMessage;
  bool _isAlreadyMember = false;
  bool _hasPendingRequest = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final hasInitialCode =
        widget.initialCode != null && widget.initialCode!.isNotEmpty;
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: hasInitialCode ? 1 : 0,
    );
    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );

    if (hasInitialCode) {
      _codeController.text = widget.initialCode!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resolveCode(widget.initialCode!, source: 'invite_link');
      });
    } else {
      _checkCameraPermission();
    }

    _tabController.addListener(() {
      if (_tabController.index != 0) {
        debugPrint('[QR Scanner] Tab changed to ${_tabController.index}, stopping scanner');
        _scannerController?.stop();
      } else {
        debugPrint('[QR Scanner] Tab changed to QR (0), starting scanner');
        _isProcessingScan = false;
        _scannerController?.start();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('[QR Scanner] App lifecycle changed: $state, tabIndex: ${_tabController.index}');
    if (state == AppLifecycleState.resumed && _tabController.index == 0) {
      _isProcessingScan = false;
      _checkCameraPermission();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      debugPrint('[QR Scanner] Pausing camera due to lifecycle: $state');
      _scannerController?.stop();
    }
  }

  Future<void> _checkCameraPermission() async {
    debugPrint('[QR Scanner] Checking camera permission...');
    final status = await AppSettings.checkCameraPermission();
    debugPrint('[QR Scanner] Permission status returned: $status');
    if (!mounted) return;
    if (status == 'permanently_denied') {
      setState(() {
        _isCameraDenied = true;
        _isCameraPermanentlyDenied = true;
      });
    } else if (status == 'denied') {
      setState(() {
        _isCameraDenied = true;
        _isCameraPermanentlyDenied = false;
      });
    } else {
      // 'granted' or 'not_determined' -> allow MobileScanner to run and prompt natively
      setState(() {
        _isCameraDenied = false;
        _isCameraPermanentlyDenied = false;
      });
      try {
        debugPrint('[QR Scanner] Starting camera controller...');
        await _scannerController?.start();
        debugPrint('[QR Scanner] Camera controller started successfully');
      } catch (e) {
        debugPrint('[QR Scanner] Error starting camera controller: $e');
      }
    }
  }

  Future<void> _toggleTorch() async {
    try {
      await _scannerController?.toggleTorch();
      if (mounted) {
        setState(() {
          _isTorchOn = !_isTorchOn;
        });
      }
    } catch (_) {}
  }

  Future<void> _switchCamera() async {
    try {
      await _scannerController?.switchCamera();
    } catch (_) {}
  }

  Future<void> _pickQrFromGallery() async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(source: ImageSource.gallery);
      if (image == null) return;

      final capture = await _scannerController?.analyzeImage(image.path);
      if (capture == null || capture.barcodes.isEmpty) {
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n?.teamsNoQrFound ?? 'No QR code found in the selected image'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      for (final barcode in capture.barcodes) {
        final raw = barcode.rawValue;
        if (raw != null && raw.isNotEmpty) {
          _handleBarcode(raw);
          return;
        }
      }

      if (mounted) {
        final l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.teamsInvalidQr ?? 'Invalid QR code: not a CricScore team link or code'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error reading image: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleBarcode(String raw) {
    debugPrint('[QR Scanner] Barcode detected: $raw');
    if (_isProcessingScan) {
      debugPrint('[QR Scanner] Scan ignored (already processing scan)');
      return;
    }
    _isProcessingScan = true;

    final code = CodeUtils.normalizeInviteCode(raw);
    debugPrint('[QR Scanner] Normalized invite code: $code');
    if (CodeUtils.isValidInviteCode(code)) {
      debugPrint('[QR Scanner] Valid code ($code). Stopping scanner and resolving...');
      HapticFeedback.mediumImpact();
      _scannerController?.stop();
      _resolveCode(code, source: 'qr');
    } else {
      debugPrint('[QR Scanner] Invalid QR detected: $raw');
      HapticFeedback.lightImpact();
      if (mounted) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid QR code: not a CricScore team link or code'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
          ),
        );
      }
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          _isProcessingScan = false;
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    _codeController.dispose();
    _browseSearchController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _resolveCode(String rawInput, {required String source}) async {
    final code = CodeUtils.normalizeInviteCode(rawInput);
    if (code.isEmpty) return;

    setState(() {
      _isResolving = true;
      _resolveError = null;
      _resolvedResult = null;
      _previewTeam = null;
      _joinSource = source;
      _isAlreadyMember = false;
      _hasPendingRequest = false;
      _submitMessage = null;
    });

    try {
      final repo = ref.read(teamRepositoryProvider);
      final result = await repo.resolveInvite(code);

      if (!result.isValid) {
        setState(() {
          _isResolving = false;
          _resolveError = result.message ?? 'Invalid invite code';
          _resolvedResult = result;
        });
        return;
      }

      final team = result.team!;
      final currentUser = ref.read(authStateProvider).value;

      bool isMember = false;
      bool hasPending = false;

      if (currentUser != null) {
        isMember = await repo.isPlayerInTeam(team.id, currentUser.uid);
        final myReq = await repo.getMyJoinRequest(team.id, currentUser.uid);
        hasPending = myReq != null && myReq.status == JoinRequestStatus.pending;
      }

      setState(() {
        _isResolving = false;
        _resolvedResult = result;
        _previewTeam = team;
        _isAlreadyMember = isMember;
        _hasPendingRequest = hasPending;
      });
    } catch (e) {
      setState(() {
        _isResolving = false;
        _resolveError = 'Could not verify invite code. Please check your connection and try again.';
      });
    }
  }

  Future<void> _previewDirectTeam(Team team) async {
    setState(() {
      _isResolving = true;
      _resolveError = null;
      _resolvedResult = null;
      _previewTeam = team;
      _joinSource = 'browse';
      _isAlreadyMember = false;
      _hasPendingRequest = false;
      _submitMessage = null;
    });

    final currentUser = ref.read(authStateProvider).value;
    final repo = ref.read(teamRepositoryProvider);
    bool isMember = false;
    bool hasPending = false;

    if (currentUser != null) {
      isMember = await repo.isPlayerInTeam(team.id, currentUser.uid);
      final myReq = await repo.getMyJoinRequest(team.id, currentUser.uid);
      hasPending = myReq != null && myReq.status == JoinRequestStatus.pending;
    }

    setState(() {
      _isResolving = false;
      _isAlreadyMember = isMember;
      _hasPendingRequest = hasPending;
    });
  }

  Future<void> _sendJoinRequest() async {
    final team = _previewTeam;
    final currentUser = ref.read(authStateProvider).value;
    if (team == null || currentUser == null) return;

    setState(() {
      _isSubmittingRequest = true;
      _submitMessage = null;
    });

    try {
      final repo = ref.read(teamRepositoryProvider);
      final profile = ref.read(userProfileProvider).value;
      final requesterName = profile?.name.isNotEmpty == true
          ? profile!.name
          : (currentUser.displayName ?? 'Player');

      final request = JoinRequest(
        uid: currentUser.uid,
        requesterName: requesterName,
        source: _joinSource,
      );

      await repo.sendJoinRequest(team.id, request);

      setState(() {
        _isSubmittingRequest = false;
        _hasPendingRequest = true;
        _submitMessage = 'Join request submitted! The captain will review it.';
      });
    } catch (e) {
      setState(() {
        _isSubmittingRequest = false;
        _submitMessage = 'Failed to submit request: $e';
      });
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && data!.text!.isNotEmpty) {
      final raw = data.text!.trim();
      final normalized = CodeUtils.normalizeInviteCode(raw);
      _codeController.text = normalized;
      _resolveCode(normalized, source: 'code');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.teamsJoin ?? 'Join a Team'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          indicatorColor:
              isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
          tabs: [
            Tab(icon: const Icon(Icons.qr_code_scanner), text: l10n?.teamsScanQr ?? 'Scan QR'),
            Tab(icon: const Icon(Icons.pin_outlined), text: l10n?.teamsInviteCode ?? 'Enter code'),
            Tab(icon: const Icon(Icons.explore_outlined), text: l10n?.teamsAllTeams ?? 'Browse teams'),
          ],
        ),
      ),
      body: Column(
        children: [
          // If a team is resolved or previewed, show the preview card docked at top
          if (_isResolving)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_resolveError != null ||
              (_resolvedResult != null && !_resolvedResult!.isValid))
            _buildResolutionError(isDark)
          else if (_previewTeam != null)
            _buildTeamPreviewCard(isDark),

          // Main Tabs Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildQrScannerTab(isDark),
                _buildEnterCodeTab(isDark),
                _buildBrowseTeamsTab(isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 1: QR Scanner ─────────────────────────────────────────────

  Widget _buildQrScannerTab(bool isDark) {
    final l10n = AppLocalizations.of(context);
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
                    ? 'Camera access is required to scan QR codes. Please open app settings to grant camera permission, or enter your code manually.'
                    : 'Camera permission is required to scan team QR codes. You can grant access or type the invite code manually instead.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkMutedForeground
                      : AppColors.lightMutedForeground,
                ),
              ),
              const SizedBox(height: 20),
              if (_isCameraPermanentlyDenied)
                ElevatedButton.icon(
                  onPressed: () => AppSettings.openAppSettings(),
                  icon: const Icon(Icons.settings),
                  label: Text(l10n?.teamsOpenAppSettings ?? 'Open App Settings'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    foregroundColor: Colors.white,
                  ),
                )
              else
                ElevatedButton.icon(
                  onPressed: () async {
                    try {
                      await _scannerController?.start();
                    } catch (_) {}
                    _checkCameraPermission();
                  },
                  icon: const Icon(Icons.camera_alt),
                  label: Text(l10n?.teamsGrantCameraPermission ?? 'Grant Camera Permission'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    foregroundColor: Colors.white,
                  ),
                ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => _tabController.animateTo(1),
                icon: const Icon(Icons.pin_outlined),
                label: Text(l10n?.teamsEnterCodeInstead ?? 'Enter Code Instead'),
              ),
            ],
          ),
        ),
      );
    }

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Camera preview with bounded layout to prevent zero-size hit tests
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth > 0 ? constraints.maxWidth : 300.0;
              final height = constraints.maxHeight > 0 ? constraints.maxHeight : 300.0;

              return SizedBox(
                width: width,
                height: height,
                child: MobileScanner(
                  fit: BoxFit.cover,
                  controller: _scannerController,
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      final raw = barcode.rawValue;
                      if (raw != null && raw.isNotEmpty) {
                        _handleBarcode(raw);
                        break;
                      }
                    }
                  },
                  errorBuilder: (context, error, child) {
                    debugPrint('[QR Scanner] errorBuilder: ${error.errorCode}');
                    final isPermission =
                        error.errorCode == MobileScannerErrorCode.permissionDenied;
                    if (isPermission) {
                      AppSettings.markCameraPermissionRequested();
                    }
                    final l10n = AppLocalizations.of(context);
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPermission
                                  ? Icons.no_photography_outlined
                                  : Icons.videocam_off_outlined,
                              size: 48,
                              color: AppColors.destructive,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              isPermission
                                  ? 'Camera Permission Required'
                                  : 'Camera error: ${error.errorCode.name}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isPermission
                                  ? 'Camera access is required to scan team QR codes. Please open settings to grant permission, or enter code manually.'
                                  : 'Could not initialize camera preview. Please retry or enter the invite code manually.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.darkMutedForeground
                                    : AppColors.lightMutedForeground,
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (isPermission)
                              ElevatedButton.icon(
                                onPressed: () => AppSettings.openAppSettings(),
                                icon: const Icon(Icons.settings),
                                label: Text(l10n?.teamsOpenAppSettings ?? 'Open App Settings'),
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
                                  debugPrint('[QR Scanner] Retrying camera start...');
                                  try {
                                    await _scannerController?.start();
                                  } catch (e) {
                                    debugPrint('[QR Scanner] Retry start error: $e');
                                  }
                                  setState(() {});
                                },
                                icon: const Icon(Icons.refresh),
                                label: Text(l10n?.teamsRetryCamera ?? 'Retry Camera'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isDark
                                      ? AppColors.darkPrimary
                                      : AppColors.lightPrimary,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => _tabController.animateTo(1),
                              icon: const Icon(Icons.pin_outlined),
                              label: Text(l10n?.teamsEnterCodeInstead ?? 'Enter Code Instead'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),

          // 2. Square scan reticle frame overlay in center (non-interactive, passes hit tests)
          IgnorePointer(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                Container(
                  width: 250,
                  height: 250,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      width: 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                            .withValues(alpha: 0.25),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      // Top-left corner bracket
                      Positioned(
                        top: 0,
                        left: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                              left: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                            ),
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      // Top-right corner bracket
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                              right: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                            ),
                            borderRadius: const BorderRadius.only(
                              topRight: Radius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      // Bottom-left corner bracket
                      Positioned(
                        bottom: 0,
                        left: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                              left: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                            ),
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      // Bottom-right corner bracket
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                              right: BorderSide(
                                  color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                                  width: 4),
                            ),
                            borderRadius: const BorderRadius.only(
                              bottomRight: Radius.circular(18),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Point the camera at the team QR',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

          // 3. Top floating controls bar (torch, camera flip, pick from gallery)
          Positioned(
            top: 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: Icon(
                      _isTorchOn ? Icons.flash_on : Icons.flash_off,
                      color: _isTorchOn ? Colors.amber : Colors.white,
                    ),
                    tooltip: 'Toggle Flash',
                    onPressed: _toggleTorch,
                  ),
                  IconButton(
                    icon: const Icon(Icons.flip_camera_ios, color: Colors.white),
                    tooltip: 'Switch Camera',
                    onPressed: _switchCamera,
                  ),
                  TextButton.icon(
                    onPressed: _pickQrFromGallery,
                    icon: const Icon(Icons.photo_library_outlined, color: Colors.white, size: 18),
                    label: const Text(
                      'Pick from gallery',
                      style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. Always-visible "Enter code instead" button docked at bottom
          Positioned(
            bottom: 24,
            left: 24,
            right: 24,
            child: ElevatedButton.icon(
              onPressed: () => _tabController.animateTo(1),
              icon: const Icon(Icons.pin_outlined),
              label: const Text(
                'Enter code instead',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 2: Enter Code ─────────────────────────────────────────────

  Widget _buildEnterCodeTab(bool isDark) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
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
                  'Enter 6-character Invite Code',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Received from a team captain or flyer (e.g. 7K3M9Q)',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? AppColors.darkMutedForeground
                        : AppColors.lightMutedForeground,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _codeController,
                  textCapitalization: TextCapitalization.characters,
                  maxLength: 6,
                  style: const TextStyle(
                    fontSize: 22,
                    letterSpacing: 6,
                    fontWeight: FontWeight.w900,
                  ),
                  decoration: InputDecoration(
                    hintText: 'E.g. 7K3M9Q',
                    hintStyle: TextStyle(
                      color: isDark ? Colors.white24 : Colors.black26,
                      letterSpacing: 4,
                    ),
                    counterText: '',
                    prefixIcon: const Icon(Icons.tag),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.paste_outlined),
                      tooltip: 'Paste from clipboard',
                      onPressed: _pasteFromClipboard,
                    ),
                  ),
                  onChanged: (val) {
                    if (val.length == 6) {
                      _resolveCode(val, source: 'code');
                    }
                  },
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
                      if (_codeController.text.trim().isNotEmpty) {
                        _resolveCode(_codeController.text.trim(), source: 'code');
                      }
                    },
                    icon: const Icon(Icons.search),
                    label: const Text(
                      'Look up team',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Tab 3: Browse Teams ───────────────────────────────────────────

  Widget _buildBrowseTeamsTab(bool isDark) {
    final teamsAsync = ref.watch(allTeamsProvider);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            controller: _browseSearchController,
            decoration: const InputDecoration(
              hintText: 'Search teams by name or city…',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Expanded(
          child: teamsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Failed to load teams: $err'),
              ),
            ),
            data: (teams) {
              final query = _browseSearchController.text.trim().toLowerCase();
              final filtered = query.isEmpty
                  ? teams
                  : teams.where((t) {
                      return t.name.toLowerCase().contains(query) ||
                          t.city.toLowerCase().contains(query);
                    }).toList();

              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.search_off_outlined,
                          size: 48,
                          color: isDark
                              ? AppColors.darkMutedForeground
                              : AppColors.lightMutedForeground,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No matching teams found',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                separatorBuilder: (context, index) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final team = filtered[idx];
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
                        team.name.length >= 2
                            ? team.name.substring(0, 2).toUpperCase()
                            : team.name.toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    title: Text(
                      team.name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${team.memberCount} members · ${team.city}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _previewDirectTeam(team),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  // ── Resolution Error Widget ───────────────────────────────────────

  Widget _buildResolutionError(bool isDark) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.destructive.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.destructive.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline,
              color: AppColors.destructive, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cannot Join Team',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.destructive,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _resolveError ?? _resolvedResult?.message ?? 'Invalid code',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 18),
            onPressed: () => setState(() {
              _resolveError = null;
              _resolvedResult = null;
            }),
          ),
        ],
      ),
    );
  }

  // ── Team Preview Card ─────────────────────────────────────────────

  Widget _buildTeamPreviewCard(bool isDark) {
    final team = _previewTeam!;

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
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: isDark
                      ? AppGradients.pitchDark
                      : AppGradients.pitchLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Text(
                  team.name.length >= 2
                      ? team.name.substring(0, 2).toUpperCase()
                      : team.name.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      team.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${team.memberCount} players · ${team.city}',
                      style: TextStyle(
                        fontSize: 13,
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
                onPressed: () => setState(() => _previewTeam = null),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Status & Action button
          if (_isAlreadyMember)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.verified, color: AppColors.success, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'You are already a member of this squad.',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          else if (_hasPendingRequest)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.schedule, color: AppColors.warning, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Join request submitted. Awaiting captain approval.',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AppColors.warning,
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
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _isSubmittingRequest ? null : _sendJoinRequest,
                icon: _isSubmittingRequest
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.group_add),
                label: const Text(
                  'Request to join',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),

          if (_submitMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _submitMessage!,
              style: TextStyle(
                fontSize: 12,
                color: _hasPendingRequest
                    ? AppColors.success
                    : AppColors.destructive,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
