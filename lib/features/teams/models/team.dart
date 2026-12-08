import 'package:cloud_firestore/cloud_firestore.dart';

class Team {
  final String id;
  final String name;
  final String city;
  final String? logoUrl;
  final String captainUid;
  final String adminUid;
  final int memberCount;
  final bool isQuick;
  final String? inviteCode;
  final DateTime? createdAt;
  final List<String> memberUids;

  const Team({
    required this.id,
    required this.name,
    required this.city,
    this.logoUrl,
    required this.captainUid,
    required this.adminUid,
    this.memberCount = 0,
    this.isQuick = false,
    this.inviteCode,
    this.createdAt,
    this.memberUids = const [],
  });

  Map<String, dynamic> toFirestore() {
    final members = memberUids.isNotEmpty ? memberUids : [adminUid];
    return {
      'name': name,
      'city': city,
      'logo_url': logoUrl,
      'captain_uid': captainUid,
      'admin_uid': adminUid,
      'member_count': memberCount,
      'member_uids': members,
      if (isQuick) 'is_quick': true,
      if (inviteCode != null) 'invite_code': inviteCode,
      'created_at': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory Team.fromFirestore(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? {};
    final rawMembers = (data['member_uids'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .toList();
    final admin = data['admin_uid'] as String? ?? '';
    final members = rawMembers ?? (admin.isNotEmpty ? [admin] : <String>[]);

    return Team(
      id: snapshot.id,
      name: data['name'] as String? ?? '',
      city: data['city'] as String? ?? '',
      logoUrl: data['logo_url'] as String?,
      captainUid: data['captain_uid'] as String? ?? '',
      adminUid: admin,
      memberCount: data['member_count'] as int? ?? 0,
      isQuick: data['is_quick'] as bool? ?? false,
      inviteCode: data['invite_code'] as String?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
      memberUids: members,
    );
  }

  Team copyWith({
    String? name,
    String? city,
    String? logoUrl,
    String? captainUid,
    String? adminUid,
    int? memberCount,
    bool? isQuick,
    String? inviteCode,
    DateTime? createdAt,
    List<String>? memberUids,
  }) {
    return Team(
      id: id,
      name: name ?? this.name,
      city: city ?? this.city,
      logoUrl: logoUrl ?? this.logoUrl,
      captainUid: captainUid ?? this.captainUid,
      adminUid: adminUid ?? this.adminUid,
      memberCount: memberCount ?? this.memberCount,
      isQuick: isQuick ?? this.isQuick,
      inviteCode: inviteCode ?? this.inviteCode,
      createdAt: createdAt ?? this.createdAt,
      memberUids: memberUids ?? this.memberUids,
    );
  }

  bool isAdmin(String uid) => adminUid == uid || captainUid == uid;
}
