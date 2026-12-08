import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Localization Audit Tests', () {
    late Map<String, dynamic> enJson;
    late Map<String, dynamic> hiJson;

    setUpAll(() {
      final enFile = File('lib/l10n/app_en.arb');
      final hiFile = File('lib/l10n/app_hi.arb');

      expect(enFile.existsSync(), isTrue, reason: 'app_en.arb must exist');
      expect(hiFile.existsSync(), isTrue, reason: 'app_hi.arb must exist');

      enJson = jsonDecode(enFile.readAsStringSync()) as Map<String, dynamic>;
      hiJson = jsonDecode(hiFile.readAsStringSync()) as Map<String, dynamic>;
    });

    test('Both ARB files must specify valid locales', () {
      expect(enJson['@@locale'], equals('en'));
      expect(hiJson['@@locale'], equals('hi'));
    });

    test('All non-metadata keys in English must exist in Hindi', () {
      final missingKeys = <String>[];
      for (final key in enJson.keys) {
        if (key.startsWith('@')) continue;
        if (!hiJson.containsKey(key)) {
          missingKeys.add(key);
        }
      }
      expect(
        missingKeys,
        isEmpty,
        reason: 'Missing Hindi translations for: ${missingKeys.join(', ')}',
      );
    });

    test('Essential cricket scoring terms must be present and translated', () {
      final cricketKeys = [
        'cricketWide',
        'cricketNoBall',
        'cricketBye',
        'cricketLegBye',
        'cricketFreeHit',
        'cricketWicket',
        'cricketOver',
        'cricketMaiden',
        'cricketExtras',
      ];

      for (final key in cricketKeys) {
        expect(enJson.containsKey(key), isTrue, reason: 'Missing EN $key');
        expect(hiJson.containsKey(key), isTrue, reason: 'Missing HI $key');
        expect(hiJson[key], isNotEmpty);
      }

      // Verify Hindi translations use authentic Devanagari cricket terminology
      expect(hiJson['cricketWide'], contains('वाइड'));
      expect(hiJson['cricketNoBall'], contains('नो बॉल'));
      expect(hiJson['cricketWicket'], contains('विकेट'));
      expect(hiJson['cricketFreeHit'], contains('फ्री हिट'));
    });

    test('ICU plural rules must be properly structured in both languages', () {
      final pluralKeys = [
        'runsCount',
        'wicketsCount',
        'oversCount',
        'ballsCount',
      ];

      for (final key in pluralKeys) {
        expect(enJson.containsKey(key), isTrue);
        expect(hiJson.containsKey(key), isTrue);

        final enVal = enJson[key] as String;
        final hiVal = hiJson[key] as String;

        expect(enVal, contains('{count, plural,'));
        expect(hiVal, contains('{count, plural,'));
      }
    });

    test('Legal and store compliance strings must exist in both languages', () {
      final storeKeys = [
        'profilePrivacyPolicy',
        'profileTerms',
        'profileHelpRules',
        'profileAbout',
        'profileContactSupport',
        'profileDeleteAccount',
        'profileDeleteWarning',
        'profileConfirmDelete',
        'offlineBanner',
      ];

      for (final key in storeKeys) {
        expect(enJson.containsKey(key), isTrue, reason: 'Missing EN $key');
        expect(hiJson.containsKey(key), isTrue, reason: 'Missing HI $key');
      }
    });
  });
}

