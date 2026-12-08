class CricketUtils {
  /// Formats ball count into cricket overs notation (e.g., 22 balls -> "3.4").
  /// Guarantees that ".6" is never returned.
  static String formatOvers(int legalBalls) {
    if (legalBalls <= 0) return '0.0';
    final completedOvers = legalBalls ~/ 6;
    final ballsInOver = legalBalls % 6;
    return '$completedOvers.$ballsInOver';
  }

  /// Calculates Strike Rate: (Runs / Balls) * 100
  static String strikeRate(int runs, int balls) {
    if (balls <= 0) return '0.00';
    final sr = (runs / balls) * 100.0;
    return sr.toStringAsFixed(2);
  }

  /// Calculates Economy Rate: Runs / (Balls / 6)
  static String economy(int runsConceded, int legalBalls) {
    if (legalBalls <= 0) return '0.00';
    final overs = legalBalls / 6.0;
    final econ = runsConceded / overs;
    return econ.toStringAsFixed(2);
  }

  /// Calculates Current Run Rate: Runs / (Balls / 6)
  static String runRate(int totalRuns, int legalBalls) {
    if (legalBalls <= 0) return '0.00';
    final overs = legalBalls / 6.0;
    final crr = totalRuns / overs;
    return crr.toStringAsFixed(2);
  }

  /// Calculates Required Run Rate: Target Runs Remaining / (Remaining Balls / 6)
  static String requiredRunRate(int runsNeeded, int ballsRemaining) {
    if (runsNeeded <= 0) return '0.00';
    if (ballsRemaining <= 0) return '99.99';
    final overs = ballsRemaining / 6.0;
    final rrr = runsNeeded / overs;
    return rrr.toStringAsFixed(2);
  }
}
