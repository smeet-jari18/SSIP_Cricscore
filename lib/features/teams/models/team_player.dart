import 'package:cloud_firestore/cloud_firestore.dart';

class TeamPlayer {
  final String uid;
  final String name;
  final String role;
  final bool isGuest;
  final String? avatarUrl;
  final String? playerCode;
  final DateTime? joinedAt;

  const TeamPlayer({
    required this.uid,
    required this.name,
    this.role = 'All-rounder',
    this.isGuest = false,
    this.avatarUrl,
    this.playerCode,
    this.joinedAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'role': role,
      'is_guest': isGuest,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (playerCode != null) 'player_code': playerCode,
      'joined_at': joinedAt != null
          ? Timestamp.fromDate(joinedAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory TeamPlayer.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return TeamPlayer(
      uid: snapshot.id,
      name: data['name'] as String? ?? '',
      role: data['role'] as String? ?? 'All-rounder',
      isGuest: data['is_guest'] as bool? ?? false,
      avatarUrl: data['avatar_url'] as String?,
      playerCode: data['player_code'] as String?,
      joinedAt: (data['joined_at'] as Timestamp?)?.toDate(),
    );
  }

  TeamPlayer copyWith({
    String? uid,
    String? name,
    String? role,
    bool? isGuest,
    String? avatarUrl,
    String? playerCode,
    DateTime? joinedAt,
  }) {
    return TeamPlayer(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      role: role ?? this.role,
      isGuest: isGuest ?? this.isGuest,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      playerCode: playerCode ?? this.playerCode,
      joinedAt: joinedAt ?? this.joinedAt,
    );
  }
}
