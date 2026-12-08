import 'package:cloud_firestore/cloud_firestore.dart';

enum JoinRequestStatus { pending, accepted, rejected }

class JoinRequest {
  final String uid;
  final String requesterName;
  final String? message;
  final JoinRequestStatus status;
  final String source;
  final DateTime? createdAt;

  const JoinRequest({
    required this.uid,
    required this.requesterName,
    this.message,
    this.status = JoinRequestStatus.pending,
    this.source = 'browse',
    this.createdAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'requester_name': requesterName,
      'message': message,
      'status': status.name,
      'source': source,
      'user_id': uid,
      'created_at': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory JoinRequest.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};
    return JoinRequest(
      uid: snapshot.id,
      requesterName: data['requester_name'] as String? ?? '',
      message: data['message'] as String?,
      status: _parseStatus(data['status'] as String?),
      source: data['source'] as String? ?? 'browse',
      createdAt: (data['created_at'] as Timestamp?)?.toDate(),
    );
  }

  static JoinRequestStatus _parseStatus(String? value) {
    switch (value) {
      case 'accepted':
        return JoinRequestStatus.accepted;
      case 'rejected':
        return JoinRequestStatus.rejected;
      default:
        return JoinRequestStatus.pending;
    }
  }
}
