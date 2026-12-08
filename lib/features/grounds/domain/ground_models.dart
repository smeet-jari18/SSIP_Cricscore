import 'package:cloud_firestore/cloud_firestore.dart';

class GroundApplication {
  final String uid;
  final String ownerName;
  final String phone;
  final String groundName;
  final String city;
  final String address;
  final String description;
  final int pricePerHour;
  final String pitchType;
  final List<String> facilities;
  final List<String> photos;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String? reviewedBy;
  final String? rejectReason;
  final bool termsAccepted;
  final DateTime? termsAcceptedAt;
  final DateTime createdAt;

  const GroundApplication({
    required this.uid,
    required this.ownerName,
    required this.phone,
    required this.groundName,
    required this.city,
    required this.address,
    required this.description,
    required this.pricePerHour,
    required this.pitchType,
    required this.facilities,
    required this.photos,
    required this.status,
    this.reviewedBy,
    this.rejectReason,
    this.termsAccepted = true,
    this.termsAcceptedAt,
    required this.createdAt,
  });

  factory GroundApplication.fromFirestore(Map<String, dynamic> data, String id) {
    return GroundApplication(
      uid: id,
      ownerName: data['owner_name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      groundName: data['ground_name'] as String? ?? '',
      city: data['city'] as String? ?? '',
      address: data['address'] as String? ?? '',
      description: data['description'] as String? ?? '',
      pricePerHour: (data['price_per_hour'] as num?)?.toInt() ?? 500,
      pitchType: data['pitch_type'] as String? ?? 'turf',
      facilities: List<String>.from(data['facilities'] ?? []),
      photos: List<String>.from(data['photos'] ?? []),
      status: data['status'] as String? ?? 'pending',
      reviewedBy: data['reviewed_by'] as String?,
      rejectReason: data['reject_reason'] as String?,
      termsAccepted: data['terms_accepted'] as bool? ?? true,
      termsAcceptedAt: (data['terms_accepted_at'] as Timestamp?)?.toDate(),
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'owner_name': ownerName,
      'phone': phone,
      'ground_name': groundName,
      'city': city,
      'address': address,
      'description': description,
      'price_per_hour': pricePerHour,
      'pitch_type': pitchType,
      'facilities': facilities,
      'photos': photos,
      'status': status,
      if (reviewedBy != null) 'reviewed_by': reviewedBy,
      if (rejectReason != null) 'reject_reason': rejectReason,
      'terms_accepted': termsAccepted,
      'terms_accepted_at': termsAcceptedAt != null
          ? Timestamp.fromDate(termsAcceptedAt!)
          : FieldValue.serverTimestamp(),
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

class Ground {
  final String id;
  final String ownerUid;
  final String name;
  final String city;
  final String address;
  final double? latitude;
  final double? longitude;
  final List<String> sportTypes;
  final String pitchType;
  final List<String> facilities;
  final int pricePerHour;
  final int openingHour;
  final int closingHour;
  final int slotMinutes;
  final List<String> blockedDates;
  final List<String> photos;
  final double ratingAvg;
  final int ratingCount;
  final bool isActive;
  final bool verified;
  final String verificationLevel; // 'new' | 'verified' | 'suspended'
  final String? verifiedBy;
  final DateTime? verifiedAt;
  final Map<String, dynamic> verificationChecklist;
  final int totalCompletedBookings;
  final int reportCount;
  final DateTime createdAt;

  const Ground({
    required this.id,
    required this.ownerUid,
    required this.name,
    required this.city,
    required this.address,
    this.latitude,
    this.longitude,
    required this.sportTypes,
    required this.pitchType,
    required this.facilities,
    required this.pricePerHour,
    required this.openingHour,
    required this.closingHour,
    this.slotMinutes = 60,
    required this.blockedDates,
    required this.photos,
    this.ratingAvg = 0.0,
    this.ratingCount = 0,
    this.isActive = true,
    this.verified = false,
    this.verificationLevel = 'new',
    this.verifiedBy,
    this.verifiedAt,
    this.verificationChecklist = const {},
    this.totalCompletedBookings = 0,
    this.reportCount = 0,
    required this.createdAt,
  });

  bool get isSuspended => verificationLevel == 'suspended';
  bool get isNewlyListed => verificationLevel == 'new';
  bool get isVerifiedBadge => verificationLevel == 'verified';

  factory Ground.fromFirestore(Map<String, dynamic> data, String id) {
    return Ground(
      id: id,
      ownerUid: data['owner_uid'] as String? ?? '',
      name: data['name'] as String? ?? '',
      city: data['city'] as String? ?? '',
      address: data['address'] as String? ?? '',
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
      sportTypes: List<String>.from(data['sport_types'] ?? ['cricket']),
      pitchType: data['pitch_type'] as String? ?? 'turf',
      facilities: List<String>.from(data['facilities'] ?? []),
      pricePerHour: (data['price_per_hour'] as num?)?.toInt() ?? 500,
      openingHour: (data['opening_hour'] as num?)?.toInt() ?? 6,
      closingHour: (data['closing_hour'] as num?)?.toInt() ?? 22,
      slotMinutes: (data['slot_minutes'] as num?)?.toInt() ?? 60,
      blockedDates: List<String>.from(data['blocked_dates'] ?? []),
      photos: List<String>.from(data['photos'] ?? []),
      ratingAvg: (data['rating_avg'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (data['rating_count'] as num?)?.toInt() ?? 0,
      isActive: data['is_active'] as bool? ?? true,
      verified: data['verified'] as bool? ?? false,
      verificationLevel: data['verification_level'] as String? ?? 'new',
      verifiedBy: data['verified_by'] as String?,
      verifiedAt: (data['verified_at'] as Timestamp?)?.toDate(),
      verificationChecklist:
          Map<String, dynamic>.from(data['verification_checklist'] ?? {}),
      totalCompletedBookings:
          (data['total_completed_bookings'] as num?)?.toInt() ?? 0,
      reportCount: (data['report_count'] as num?)?.toInt() ?? 0,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'owner_uid': ownerUid,
      'name': name,
      'city': city,
      'address': address,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'sport_types': sportTypes,
      'pitch_type': pitchType,
      'facilities': facilities,
      'price_per_hour': pricePerHour,
      'opening_hour': openingHour,
      'closing_hour': closingHour,
      'slot_minutes': slotMinutes,
      'blocked_dates': blockedDates,
      'photos': photos,
      'rating_avg': ratingAvg,
      'rating_count': ratingCount,
      'is_active': isActive,
      'verified': verified,
      'verification_level': verificationLevel,
      if (verifiedBy != null) 'verified_by': verifiedBy,
      if (verifiedAt != null) 'verified_at': Timestamp.fromDate(verifiedAt!),
      'verification_checklist': verificationChecklist,
      'total_completed_bookings': totalCompletedBookings,
      'report_count': reportCount,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

class Booking {
  final String id; // Format: {groundId}_{yyyyMMdd}_{HHmm}
  final String groundId;
  final String groundName;
  final String ownerUid;
  final String userId;
  final String userName;
  final String date; // yyyy-MM-dd
  final String startTime; // HH:mm
  final String endTime; // HH:mm
  final int amount;
  final String paymentMode; // 'pay_at_venue' | 'online'
  final String paymentStatus; // 'unpaid' | 'paid' | 'refunded'
  final String status; // 'pending' | 'confirmed' | 'rejected' | 'cancelled' | 'completed' | 'no_show'
  final String? note;
  final String? cancelReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Booking({
    required this.id,
    required this.groundId,
    required this.groundName,
    required this.ownerUid,
    required this.userId,
    required this.userName,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.amount,
    this.paymentMode = 'pay_at_venue',
    this.paymentStatus = 'unpaid',
    this.status = 'pending',
    this.note,
    this.cancelReason,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Deterministic ID generator per ground, date, and start time
  static String buildId({
    required String groundId,
    required String dateIso, // yyyy-MM-dd
    required String startTime, // HH:mm
  }) {
    final sanitizedDate = dateIso.replaceAll('-', '');
    final sanitizedTime = startTime.replaceAll(':', '');
    return '${groundId}_${sanitizedDate}_$sanitizedTime';
  }

  /// Slot doc key in grounds/{groundId}/booked_slots/{slotKey}
  static String buildSlotKey({
    required String dateIso,
    required String startTime,
  }) {
    final sanitizedDate = dateIso.replaceAll('-', '');
    final sanitizedTime = startTime.replaceAll(':', '');
    return '${sanitizedDate}_$sanitizedTime';
  }

  /// Checks if cancellation is still allowed (within configurable window, default 6 hours before start)
  bool canCancel({Duration window = const Duration(hours: 6)}) {
    if (status != 'pending' && status != 'confirmed') return false;
    try {
      final parts = date.split('-');
      final timeParts = startTime.split(':');
      final slotDateTime = DateTime(
        int.parse(parts[0]),
        int.parse(parts[1]),
        int.parse(parts[2]),
        int.parse(timeParts[0]),
        int.parse(timeParts[1]),
      );
      final deadline = slotDateTime.subtract(window);
      return DateTime.now().isBefore(deadline);
    } catch (_) {
      return false;
    }
  }

  factory Booking.fromFirestore(Map<String, dynamic> data, String id) {
    return Booking(
      id: id,
      groundId: data['ground_id'] as String? ?? '',
      groundName: data['ground_name'] as String? ?? '',
      ownerUid: data['owner_uid'] as String? ?? '',
      userId: data['user_id'] as String? ?? '',
      userName: data['user_name'] as String? ?? '',
      date: data['date'] as String? ?? '',
      startTime: data['start_time'] as String? ?? '',
      endTime: data['end_time'] as String? ?? '',
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      paymentMode: data['payment_mode'] as String? ?? 'pay_at_venue',
      paymentStatus: data['payment_status'] as String? ?? 'unpaid',
      status: data['status'] as String? ?? 'pending',
      note: data['note'] as String?,
      cancelReason: data['cancel_reason'] as String?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ground_id': groundId,
      'ground_name': groundName,
      'owner_uid': ownerUid,
      'user_id': userId,
      'user_name': userName,
      'date': date,
      'start_time': startTime,
      'end_time': endTime,
      'amount': amount,
      'payment_mode': paymentMode,
      'payment_status': paymentStatus,
      'status': status,
      if (note != null) 'note': note,
      if (cancelReason != null) 'cancel_reason': cancelReason,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }
}

class BookedSlot {
  final String id; // {yyyyMMdd}_{HHmm}
  final String status; // 'booked'
  final String userId;
  final DateTime createdAt;

  const BookedSlot({
    required this.id,
    required this.status,
    required this.userId,
    required this.createdAt,
  });

  factory BookedSlot.fromFirestore(Map<String, dynamic> data, String id) {
    return BookedSlot(
      id: id,
      status: data['status'] as String? ?? 'booked',
      userId: data['user_id'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'status': status,
      'user_id': userId,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

class GroundReview {
  final String uid;
  final int rating; // 1 to 5
  final String text;
  final String userName;
  final DateTime createdAt;

  const GroundReview({
    required this.uid,
    required this.rating,
    required this.text,
    required this.userName,
    required this.createdAt,
  });

  factory GroundReview.fromFirestore(Map<String, dynamic> data, String id) {
    return GroundReview(
      uid: id,
      rating: (data['rating'] as num?)?.toInt() ?? 5,
      text: data['text'] as String? ?? '',
      userName: data['user_name'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'rating': rating,
      'text': text,
      'user_name': userName,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

class GroundReport {
  final String uid;
  final String reason;
  final String text;
  final DateTime createdAt;

  const GroundReport({
    required this.uid,
    required this.reason,
    required this.text,
    required this.createdAt,
  });

  factory GroundReport.fromFirestore(Map<String, dynamic> data, String id) {
    return GroundReport(
      uid: id,
      reason: data['reason'] as String? ?? 'other',
      text: data['text'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'reason': reason,
      'text': text,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

class AdminAudit {
  final String id;
  final String adminUid;
  final String action;
  final String targetId;
  final String targetType;
  final String? reason;
  final DateTime timestamp;

  const AdminAudit({
    required this.id,
    required this.adminUid,
    required this.action,
    required this.targetId,
    required this.targetType,
    this.reason,
    required this.timestamp,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'admin_uid': adminUid,
      'action': action,
      'target_id': targetId,
      'target_type': targetType,
      if (reason != null) 'reason': reason,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}

