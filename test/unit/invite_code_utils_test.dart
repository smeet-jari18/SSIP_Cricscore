import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/core/utils/code_utils.dart';

void main() {
  group('CodeUtils - Player Code & Invite Code', () {
    test('generateRandomSafeCode only uses safe characters (no 0, O, 1, I)', () {
      const excluded = ['0', 'O', '1', 'I'];
      final generated = CodeUtils.generateRandomSafeCode(length: 100);

      expect(generated.length, 100);
      for (final char in excluded) {
        expect(generated.contains(char), isFalse,
            reason: 'Generated code contains forbidden char: $char');
      }
      for (var i = 0; i < generated.length; i++) {
        expect(CodeUtils.safeCharset.contains(generated[i]), isTrue);
      }
    });

    test('generatePlayerCode produces format CS-XXXXXX with length 9', () {
      final code = CodeUtils.generatePlayerCode();
      expect(code.startsWith('CS-'), isTrue);
      expect(code.length, 9);
      expect(CodeUtils.isValidPlayerCode(code), isTrue);
    });

    test('generateInviteCode produces 6 safe characters', () {
      final invite = CodeUtils.generateInviteCode();
      expect(invite.length, 6);
      expect(CodeUtils.isValidInviteCode(invite), isTrue);
    });

    test('normalizePlayerCode handles varied inputs', () {
      // standard lowercase with hyphen
      expect(CodeUtils.normalizePlayerCode('cs-7k3m9q'), 'CS-7K3M9Q');
      // uppercase with spaces
      expect(CodeUtils.normalizePlayerCode('  CS-7K3M9Q  '), 'CS-7K3M9Q');
      // without hyphen
      expect(CodeUtils.normalizePlayerCode('cs7k3m9q'), 'CS-7K3M9Q');
      // raw code without prefix
      expect(CodeUtils.normalizePlayerCode('7k3m9q'), 'CS-7K3M9Q');
      // mixed case with extra whitespace
      expect(CodeUtils.normalizePlayerCode('  Cs-7k3m9q '), 'CS-7K3M9Q');
    });

    test('isValidPlayerCode accepts valid codes and rejects invalid ones', () {
      expect(CodeUtils.isValidPlayerCode('CS-7K3M9Q'), isTrue);
      expect(CodeUtils.isValidPlayerCode('cs-7k3m9q'), isTrue); // normalizes
      expect(CodeUtils.isValidPlayerCode('CS-123456'), isFalse); // contains '1'
      expect(CodeUtils.isValidPlayerCode('CS-023456'), isFalse); // contains '0'
      expect(CodeUtils.isValidPlayerCode('CS-O23456'), isFalse); // contains 'O'
      expect(CodeUtils.isValidPlayerCode('CS-I23456'), isFalse); // contains 'I'
      expect(CodeUtils.isValidPlayerCode('CS-SHORT'), isFalse); // too short
    });

    test('normalizeInviteCode handles plain codes, custom schemes, and URLs', () {
      expect(CodeUtils.normalizeInviteCode('7k3m9q'), '7K3M9Q');
      expect(CodeUtils.normalizeInviteCode('  7K3M9Q  '), '7K3M9Q');
      expect(CodeUtils.normalizeInviteCode('cricscore://join/7K3M9Q'), '7K3M9Q');
      expect(
        CodeUtils.normalizeInviteCode('https://cricscore.app/join/7K3M9Q?source=qr'),
        '7K3M9Q',
      );
      expect(CodeUtils.normalizeInviteCode('join/7K3M9Q'), '7K3M9Q');
    });

    test('isValidInviteCode validates 6 safe characters', () {
      expect(CodeUtils.isValidInviteCode('7K3M9Q'), isTrue);
      expect(CodeUtils.isValidInviteCode('7k3m9q'), isTrue);
      expect(CodeUtils.isValidInviteCode('7K3M9'), isFalse); // 5 chars
      expect(CodeUtils.isValidInviteCode('7K3M9QZ'), isFalse); // 7 chars
      expect(CodeUtils.isValidInviteCode('0K3M9Q'), isFalse); // contains '0'
      expect(CodeUtils.isValidInviteCode('OK3M9Q'), isFalse); // contains 'O'
      expect(CodeUtils.isValidInviteCode('1K3M9Q'), isFalse); // contains '1'
      expect(CodeUtils.isValidInviteCode('IK3M9Q'), isFalse); // contains 'I'
    });

    test('collision retry simulation allocates unique code within max attempts', () {
      final existingCodes = {'CS-AAAAAA', 'CS-BBBBBB'};
      final sequence = ['CS-AAAAAA', 'CS-BBBBBB', 'CS-7K3M9Q'];
      var seqIdx = 0;

      String allocateWithRetry() {
        const maxAttempts = 5;
        for (var i = 0; i < maxAttempts; i++) {
          final candidate = sequence[seqIdx++];
          if (!existingCodes.contains(candidate)) {
            existingCodes.add(candidate);
            return candidate;
          }
        }
        throw Exception('Max attempts exceeded');
      }

      final allocated = allocateWithRetry();
      expect(allocated, 'CS-7K3M9Q');
      expect(existingCodes.contains('CS-7K3M9Q'), isTrue);
    });
  });
}
