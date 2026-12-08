import 'package:flutter/services.dart' show appFlavor;

enum Environment {
  dev,
  staging,
  prod,
}

class AppConfig {
  static Environment get currentEnvironment {
    switch (appFlavor) {
      case 'prod':
        return Environment.prod;
      case 'staging':
        return Environment.staging;
      case 'dev':
      default:
        return Environment.dev;
    }
  }

  static String get appName {
    switch (currentEnvironment) {
      case Environment.prod:
        return 'CricScore';
      case Environment.staging:
        return 'CricScore Staging';
      case Environment.dev:
        return 'CricScore Dev';
    }
  }

  static bool get isProd => currentEnvironment == Environment.prod;
  static bool get isDev => currentEnvironment == Environment.dev;

  /// Google OAuth Web Client ID (client_type 3) for dev environment
  static const String devGoogleServerClientId =
      '48196420287-kraelq1ragahqhlg95058af9aj5ud14j.apps.googleusercontent.com';

  /// Google OAuth Web Client ID (client_type 3) for prod environment
  static const String prodGoogleServerClientId =
      '48196420287-kraelq1ragahqhlg95058af9aj5ud14j.apps.googleusercontent.com';

  /// Active Google OAuth Web Client ID based on environment
  static String get googleServerClientId =>
      isProd ? prodGoogleServerClientId : devGoogleServerClientId;
}
