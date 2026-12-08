import 'dart:math';

/// Utility functions for generating and normalizing human-friendly codes:
/// - Player IDs: e.g. "CS-7K3M9Q" (CS- prefix + 6 chars)
/// - Team Invite Codes: e.g. "7K3M9Q" (6 chars)
///
/// Uses characters excluding look-alike characters 0, O, 1, and I.
class CodeUtils {
  static const String safeCharset = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
  static const int codeLength = 6;
  static const String playerCodePrefix = 'CS-';

  /// Generates a random 6-character safe alphanumeric code.
  static String generateRandomSafeCode({int length = codeLength, Random? random}) {
    final rng = random ?? Random();
    return List.generate(
      length,
      (_) => safeCharset[rng.nextInt(safeCharset.length)],
    ).join();
  }

  /// Generates a player code with "CS-" prefix (e.g. "CS-7K3M9Q").
  static String generatePlayerCode({Random? random}) {
    return '$playerCodePrefix${generateRandomSafeCode(random: random)}';
  }

  /// Generates a team invite code (e.g. "7K3M9Q").
  static String generateInviteCode({Random? random}) {
    return generateRandomSafeCode(random: random);
  }

  /// Normalizes a player code:
  /// - Trims whitespace
  /// - Converts to uppercase
  /// - Ensures "CS-" prefix even if typed as "cs-7k3m9q", "cs7k3m9q", or "7k3m9q"
  static String normalizePlayerCode(String input) {
    var raw = input.trim();
    if (raw.contains('/player/')) {
      raw = raw.split('/player/').last;
    } else if (raw.contains('player/')) {
      raw = raw.split('player/').last;
    }
    if (raw.contains('?')) {
      raw = raw.split('?').first;
    }
    var cleaned = raw.toUpperCase();
    if (cleaned.startsWith('CS-')) {
      cleaned = cleaned.substring(3);
    } else if (cleaned.startsWith('CS')) {
      cleaned = cleaned.substring(2);
    }
    // Remove any leftover hyphens or spaces
    cleaned = cleaned.replaceAll(RegExp(r'[\s\-]'), '');
    return '$playerCodePrefix$cleaned';
  }

  /// Validates whether a string matches the player code pattern: "CS-XXXXXX"
  static bool isValidPlayerCode(String input) {
    final regExp = RegExp(r'^CS-[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{6}$');
    return regExp.hasMatch(normalizePlayerCode(input));
  }

  /// Normalizes a team invite code:
  /// - Extracts code from custom scheme (cricscore://join/{code}) or https URL if pasted
  /// - Trims whitespace and uppercases
  /// - Strips hyphens/spaces
  static String normalizeInviteCode(String input) {
    var raw = input.trim();
    if (raw.contains('/join/')) {
      raw = raw.split('/join/').last;
    } else if (raw.contains('join/')) {
      raw = raw.split('join/').last;
    }
    // Strip query parameters if present (e.g. ?source=...)
    if (raw.contains('?')) {
      raw = raw.split('?').first;
    }
    raw = raw.replaceAll(RegExp(r'[\s\-]'), '').toUpperCase();
    return raw;
  }

  /// Validates whether an invite code is exactly 6 safe characters.
  static bool isValidInviteCode(String input) {
    final regExp = RegExp(r'^[23456789ABCDEFGHJKLMNPQRSTUVWXYZ]{6}$');
    return regExp.hasMatch(normalizeInviteCode(input));
  }
}
