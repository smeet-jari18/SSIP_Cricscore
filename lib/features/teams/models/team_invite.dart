import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cricscore_flutter/features/teams/models/team.dart';

class TeamInvite {
  final String code;
  final String teamId;
  final bool active;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? expiresAt;
  final bool autoApprove;

  const TeamInvite({
    required this.code,
    required this.teamId,
    this.active = true,
    required this.createdBy,
    this.createdAt,
    this.expiresAt,
    this.autoApprove = false,
  });

  bool get isExpired => expiresAt != null && DateTime.now().isAfter(expiresAt!);
  bool get isValid => active && !isExpired;

  Map<String, dynamic> toFirestore() {
    return {
      'team_id': teamId,
      'active': active,
      'created_by': createdBy,
      'created_at': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      if (expiresAt != null) 'expires_at': Timestamp.fromDate(expiresAt!),
      'auto_approve': autoApprove,
    };
  }

  factory TeamInvite.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return TeamInvite(
      code: snapshot.id,
      teamId: data['team_id'] as String? ?? '',
      active: data['active'] as bool? ?? true,
      createdBy: data['created_by'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      expiresAt: (data['expires_at'] as Timestamp?)?.toDate(),
      autoApprove: data['auto_approve'] as bool? ?? false,
    );
  }

  TeamInvite copyWith({
    String? code,
    String? teamId,
    bool? active,
    String? createdBy,
    DateTime? createdAt,
    DateTime? expiresAt,
    bool? autoApprove,
  }) {
    return TeamInvite(
      code: code ?? this.code,
      teamId: teamId ?? this.teamId,
      active: active ?? this.active,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      autoApprove: autoApprove ?? this.autoApprove,
    );
  }
}

class InviteResolutionResult {
  final String status; // 'valid', 'invalid', 'expired', 'inactive'
  final String? message;
  final TeamInvite? invite;
  final Team? team;

  const InviteResolutionResult({
    required this.status,
    this.message,
    this.invite,
    this.team,
  });

  bool get isValid => status == 'valid' && team != null;
  bool get isExpired => status == 'expired';
  bool get isInactive => status == 'inactive';
  bool get isInvalid => status == 'invalid';
}
