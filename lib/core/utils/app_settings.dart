import 'package:flutter/services.dart';

/// Platform channel utility for application settings and camera permissions
/// without external permission plugin dependencies.
class AppSettings {
  static const MethodChannel _channel =
      MethodChannel('com.cricscore.app/app_settings');

  /// Open application details in system settings so the user can grant permissions.
  static Future<bool> openAppSettings() async {
    try {
      final res = await _channel.invokeMethod<bool>('openAppSettings');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Check camera permission status: 'granted', 'denied', 'permanently_denied', or 'unknown'.
  static Future<String> checkCameraPermission() async {
    try {
      final res = await _channel.invokeMethod<String>('checkCameraPermission');
      return res ?? 'unknown';
    } catch (_) {
      return 'unknown';
    }
  }

  /// Mark that a camera permission prompt has been shown on Android
  static Future<bool> markCameraPermissionRequested() async {
    try {
      final res =
          await _channel.invokeMethod<bool>('markCameraPermissionRequested');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }
}
