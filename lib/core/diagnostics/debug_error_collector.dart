import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cricscore_flutter/core/config/app_config.dart';
import 'package:cricscore_flutter/core/constants/app_constants.dart';
import 'package:cricscore_flutter/firebase_options.dart';

class CapturedError {
  final DateTime timestamp;
  final String source;
  final String message;
  final String? type;
  final String? code;
  final String? operation;
  final String? path;
  final String? stackTrace;

  const CapturedError({
    required this.timestamp,
    required this.source,
    required this.message,
    this.type,
    this.code,
    this.operation,
    this.path,
    this.stackTrace,
  });

  @override
  String toString() {
    final buffer = StringBuffer();
    buffer.write('[${timestamp.toIso8601String()}] [$source] ');
    if (type != null) buffer.write('Type: $type | ');
    if (code != null) buffer.write('Code: $code | ');
    if (operation != null) buffer.write('Op: $operation | ');
    if (path != null) buffer.write('Path: $path | ');
    buffer.write('Message: $message');
    return buffer.toString();
  }
}

class DebugErrorCollector {
  static final List<CapturedError> _errors = [];
  static final DateTime appStartTime = DateTime.now();
  static String currentRouterLocation = '/';
  static List<String> navigationStack = ['/'];

  static List<CapturedError> get errors => List.unmodifiable(_errors);

  static void record({
    required String source,
    required dynamic error,
    StackTrace? stackTrace,
    String? operation,
    String? path,
    String? code,
    String? type,
  }) {
    if (!kDebugMode) return;

    final String errType = type ?? error.runtimeType.toString();
    final String errMessage = error?.toString() ?? 'Unknown error';
    String? errCode = code;

    if (error is PlatformException) {
      errCode ??= error.code;
    } else if (error is FirebaseException) {
      errCode ??= error.code;
    }

    final entry = CapturedError(
      timestamp: DateTime.now(),
      source: source,
      message: errMessage,
      type: errType,
      code: errCode,
      operation: operation,
      path: path,
      stackTrace: stackTrace != null
          ? stackTrace.toString().split('\n').take(4).join('\n')
          : null,
    );

    _errors.insert(0, entry);
    if (_errors.length > 30) {
      _errors.removeLast();
    }

    debugPrint('[DEBUG ERROR COLLECTOR] $entry');
  }

  static void clear() {
    _errors.clear();
  }

  static void updateRoute(String location) {
    if (!kDebugMode) return;
    currentRouterLocation = location;
    navigationStack.add(location);
    if (navigationStack.length > 20) {
      navigationStack.removeAt(0);
    }
  }

  static String generateDiagnosticsReport() {
    final user = FirebaseAuth.instance.currentUser;
    final flavor = appFlavor ?? 'dev';
    final appId = flavor == 'prod'
        ? 'com.cricscore.app'
        : (flavor == 'staging' ? 'com.cricscore.app.staging' : 'com.cricscore.app.dev');

    final buffer = StringBuffer();
    buffer.writeln('=== CRICSCORE DIAGNOSTICS REPORT ===');
    buffer.writeln('Timestamp: ${DateTime.now().toIso8601String()}');
    buffer.writeln('Build Time: ${appStartTime.toIso8601String()}');
    buffer.writeln('Flavor: $flavor');
    buffer.writeln('Application ID: $appId');
    buffer.writeln('Version Name: ${AppConstants.appVersion}');
    buffer.writeln('Version Code: 1');
    buffer.writeln('Firebase Project ID: ${DefaultFirebaseOptions.currentPlatform.projectId}');
    buffer.writeln('Firebase App ID: ${DefaultFirebaseOptions.currentPlatform.appId}');
    buffer.writeln('Google ServerClientId: ${AppConfig.googleServerClientId}');
    buffer.writeln('Current UID: ${user?.uid ?? "Not signed in"}');
    buffer.writeln('Current Email: ${user?.email ?? "N/A"}');
    buffer.writeln('Provider IDs: ${user?.providerData.map((p) => p.providerId).join(", ") ?? "None"}');
    buffer.writeln('Current Router Location: $currentRouterLocation');
    buffer.writeln('Navigation History: ${navigationStack.join(" -> ")}');
    buffer.writeln('\n=== LAST ${_errors.length} CAPTURED ERRORS ===');

    if (_errors.isEmpty) {
      buffer.writeln('No errors captured.');
    } else {
      for (var i = 0; i < _errors.length; i++) {
        final e = _errors[i];
        buffer.writeln('#${i + 1} [${e.timestamp.toIso8601String()}] [${e.source}]');
        if (e.type != null) buffer.writeln('  Type: ${e.type}');
        if (e.code != null) buffer.writeln('  Code: ${e.code}');
        if (e.operation != null) buffer.writeln('  Operation: ${e.operation}');
        if (e.path != null) buffer.writeln('  Path: ${e.path}');
        buffer.writeln('  Message: ${e.message}');
        if (e.stackTrace != null) buffer.writeln('  Stack: ${e.stackTrace}');
        buffer.writeln();
      }
    }
    buffer.writeln('=== END OF REPORT ===');
    return buffer.toString();
  }
}
