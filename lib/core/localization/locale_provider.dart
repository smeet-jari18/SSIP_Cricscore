import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/theme/theme_provider.dart';

const String kAppLanguagePrefsKey = 'app_language';

class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedCode = prefs.getString(kAppLanguagePrefsKey);
    if (savedCode == 'hi') {
      return const Locale('hi');
    } else if (savedCode == 'en') {
      return const Locale('en');
    }
    // Default: system default
    return null;
  }

  Future<void> setLocale(String? languageCode) async {
    final prefs = ref.read(sharedPreferencesProvider);
    if (languageCode == 'hi') {
      state = const Locale('hi');
      await prefs.setString(kAppLanguagePrefsKey, 'hi');
    } else if (languageCode == 'en') {
      state = const Locale('en');
      await prefs.setString(kAppLanguagePrefsKey, 'en');
    } else {
      state = null;
      await prefs.remove(kAppLanguagePrefsKey);
    }
  }

  String get effectiveLanguageCode {
    if (state != null) return state!.languageCode;
    final systemLang = ui.PlatformDispatcher.instance.locale.languageCode;
    return systemLang == 'hi' ? 'hi' : 'en';
  }
}

final localeProvider =
    NotifierProvider<LocaleNotifier, Locale?>(LocaleNotifier.new);
