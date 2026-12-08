import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cricscore_flutter/core/theme/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ThemeProvider Persistence Tests', () {
    test('Defaults to ThemeMode.light on first launch (empty SharedPreferences)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final themeMode = container.read(themeModeProvider);
      expect(themeMode, equals(ThemeMode.light));
    });

    test('Loads saved dark theme from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({kThemeModePrefsKey: 'dark'});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final themeMode = container.read(themeModeProvider);
      expect(themeMode, equals(ThemeMode.dark));
    });

    test('Loads saved system theme from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({kThemeModePrefsKey: 'system'});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      final themeMode = container.read(themeModeProvider);
      expect(themeMode, equals(ThemeMode.system));
    });

    test('setTheme updates state and persists to SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeProvider), equals(ThemeMode.light));

      await container.read(themeModeProvider.notifier).setTheme(ThemeMode.dark);
      expect(container.read(themeModeProvider), equals(ThemeMode.dark));
      expect(prefs.getString(kThemeModePrefsKey), equals('dark'));

      await container.read(themeModeProvider.notifier).setTheme(ThemeMode.system);
      expect(container.read(themeModeProvider), equals(ThemeMode.system));
      expect(prefs.getString(kThemeModePrefsKey), equals('system'));

      await container.read(themeModeProvider.notifier).setTheme(ThemeMode.light);
      expect(container.read(themeModeProvider), equals(ThemeMode.light));
      expect(prefs.getString(kThemeModePrefsKey), equals('light'));
    });
  });
}
