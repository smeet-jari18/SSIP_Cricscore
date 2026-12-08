import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricscore_flutter/core/diagnostics/debug_error_collector.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/theme/theme_provider.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (kDebugMode) {
    debugPrint('[STARTUP DIAGNOSTICS]');
    debugPrint('  Flavor: ${appFlavor ?? "dev"}');
    final appId = appFlavor == 'prod'
        ? 'com.cricscore.app'
        : (appFlavor == 'staging' ? 'com.cricscore.app.staging' : 'com.cricscore.app.dev');
    debugPrint('  ApplicationId: $appId');
    debugPrint('  Firebase Project: ${DefaultFirebaseOptions.currentPlatform.projectId}');
    debugPrint('  Firebase AppId: ${DefaultFirebaseOptions.currentPlatform.appId}');
    debugPrint('  Google ServerClientId: ${AppConfig.googleServerClientId}');
  }

  final sharedPrefs = await SharedPreferences.getInstance();

  // Crashlytics setup with user privacy toggle
  final shareUsage = sharedPrefs.getBool('share_usage_data') ?? true;
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(shareUsage && !kDebugMode);

  FlutterError.onError = (errorDetails) {
    if (kDebugMode) {
      DebugErrorCollector.record(
        source: 'FlutterError',
        error: errorDetails.exception,
        stackTrace: errorDetails.stack,
      );
    }
    if (shareUsage && !kDebugMode) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    } else {
      FlutterError.presentError(errorDetails);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      DebugErrorCollector.record(
        source: 'PlatformDispatcher',
        error: error,
        stackTrace: stack,
      );
    }
    if (shareUsage && !kDebugMode) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    }
    return true;
  };

  try {
    await GoogleSignIn.instance.initialize(
      serverClientId: AppConfig.googleServerClientId,
    );
  } catch (_) {
    // Graceful fallback if platform doesn't support Google Sign In initialization
  }

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(sharedPrefs),
      ],
      child: const CricScoreApp(),
    ),
  );
}
