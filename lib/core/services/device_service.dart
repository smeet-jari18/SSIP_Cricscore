import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DeviceService {
  static const MethodChannel _channel = MethodChannel('com.cricscore.app/app_settings');

  /// Toggles KEEP_SCREEN_ON via native window flags
  Future<void> setKeepScreenOn(bool enabled) async {
    try {
      await _channel.invokeMethod('setKeepScreenOn', {'enabled': enabled});
    } catch (_) {
      // Graceful fallback on non-Android or desktop platforms
    }
  }

  /// Returns current battery percentage (0-100) or -1 if unavailable
  Future<int> getBatteryLevel() async {
    try {
      final level = await _channel.invokeMethod<int>('getBatteryLevel');
      return level ?? -1;
    } catch (_) {
      return -1;
    }
  }

  /// Check internet connectivity by pinging DNS lookup
  Future<bool> checkInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 3));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }
}

final deviceServiceProvider = Provider<DeviceService>((ref) {
  return DeviceService();
});

/// Polled battery level stream (checks every 30s)
final batteryLevelProvider = StreamProvider<int>((ref) async* {
  final service = ref.watch(deviceServiceProvider);
  yield await service.getBatteryLevel();
  while (true) {
    await Future.delayed(const Duration(seconds: 30));
    yield await service.getBatteryLevel();
  }
});

/// Connectivity status stream (checks on interval, only emits on state transition)
final isOnlineProvider = StreamProvider<bool>((ref) async* {
  final service = ref.watch(deviceServiceProvider);
  var lastStatus = await service.checkInternet();
  yield lastStatus;
  while (true) {
    await Future.delayed(const Duration(seconds: 15));
    final currentStatus = await service.checkInternet();
    if (currentStatus != lastStatus) {
      lastStatus = currentStatus;
      yield currentStatus;
    }
  }
});

