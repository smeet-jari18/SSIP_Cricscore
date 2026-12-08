/// Cricket match creation validation logic
class MatchValidator {
  /// Validate overs count
  static String? validateOvers(int overs) {
    if (overs <= 0) {
      return 'Overs must be greater than 0';
    }
    return null;
  }

  /// Validate selected teams
  static String? validateTeams({
    required String teamAId,
    required String teamBId,
  }) {
    if (teamAId.isEmpty || teamBId.isEmpty) {
      return 'Please select both Team A and Team B';
    }
    if (teamAId == teamBId) {
      return 'Team A and Team B cannot be the same team';
    }
    return null;
  }

  /// Validate squad player count
  static String? validateSquadPlayers(
    List<String> playerIds, {
    int minPlayers = 2,
    int maxPlayers = 11,
  }) {
    if (playerIds.length < minPlayers) {
      return 'Please select at least $minPlayers players';
    }
    if (playerIds.length > maxPlayers) {
      return 'Squad cannot exceed $maxPlayers players';
    }
    return null;
  }

  /// Validate ground name
  static String? validateGround(String groundName) {
    if (groundName.trim().isEmpty) {
      return 'Please enter a ground or venue name';
    }
    return null;
  }

  /// Validate quick team creation (name, min 2 players, max 15 players)
  static String? validateQuickTeam({
    required String name,
    required List<String> playerNames,
    int minPlayers = 2,
    int maxPlayers = 15,
  }) {
    if (name.trim().isEmpty) {
      return 'Please enter a team name';
    }
    final validPlayers = playerNames.where((p) => p.trim().isNotEmpty).toList();
    if (validPlayers.length < minPlayers) {
      return 'Please add at least $minPlayers players';
    }
    if (validPlayers.length > maxPlayers) {
      return 'Squad cannot exceed $maxPlayers players';
    }
    return null;
  }
}
