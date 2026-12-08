import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cricscore_flutter/core/utils/firestore_debug_wrapper.dart';
import 'package:cricscore_flutter/features/auth/presentation/auth_providers.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';
import 'package:cricscore_flutter/features/grounds/domain/payment_service.dart';

class GroundRepository {
  final FirebaseFirestore _firestore;

  GroundRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference get _groundsCol => _firestore.collection('grounds');
  CollectionReference get _applicationsCol => _firestore.collection('ground_applications');
  CollectionReference get _bookingsCol => _firestore.collection('bookings');
  CollectionReference get _adminAuditCol => _firestore.collection('admin_audit');
  CollectionReference get _adminsCol => _firestore.collection('admins');

  // ----- GROUNDS -----

  static final List<Ground> defaultCuratedGrounds = [
    Ground(
      id: 'curated_surat_arena',
      ownerUid: 'system_curated',
      name: 'Surat Box Cricket Turf',
      city: 'Surat',
      address: 'Vesu Main Road, Near VIP Circle, Surat',
      latitude: 21.1418,
      longitude: 72.7709,
      sportTypes: const ['Cricket', 'Box Cricket'],
      pitchType: 'Turf',
      facilities: const ['Turf Pitch', 'Floodlights', 'Pavilion', 'Parking', 'Drinking Water', 'Washrooms'],
      pricePerHour: 1200,
      openingHour: 6,
      closingHour: 23,
      slotMinutes: 60,
      blockedDates: const [],
      photos: const [],
      ratingAvg: 4.8,
      ratingCount: 34,
      isActive: true,
      verified: true,
      verificationLevel: 'verified',
      createdAt: DateTime(2025, 1, 1),
    ),
    Ground(
      id: 'curated_mumbai_turf',
      ownerUid: 'system_curated',
      name: 'Shivaji Park Cricket Ground',
      city: 'Mumbai',
      address: 'Dadar West, Shivaji Park, Mumbai',
      latitude: 19.0269,
      longitude: 72.8378,
      sportTypes: const ['Cricket'],
      pitchType: 'Natural Turf',
      facilities: const ['Turf Pitch', 'Practice Nets', 'Pavilion', 'Drinking Water', 'Washrooms'],
      pricePerHour: 1500,
      openingHour: 6,
      closingHour: 22,
      slotMinutes: 60,
      blockedDates: const [],
      photos: const [],
      ratingAvg: 4.9,
      ratingCount: 62,
      isActive: true,
      verified: true,
      verificationLevel: 'verified',
      createdAt: DateTime(2025, 1, 1),
    ),
    Ground(
      id: 'curated_ahmedabad_arena',
      ownerUid: 'system_curated',
      name: 'SG Highway Sports Turf',
      city: 'Ahmedabad',
      address: 'Near Vaishnodevi Circle, SG Highway, Ahmedabad',
      latitude: 23.1147,
      longitude: 72.5385,
      sportTypes: const ['Cricket', 'Box Cricket'],
      pitchType: 'Astro Turf',
      facilities: const ['Turf Pitch', 'Floodlights', 'Parking', 'Washrooms'],
      pricePerHour: 1100,
      openingHour: 6,
      closingHour: 24,
      slotMinutes: 60,
      blockedDates: const [],
      photos: const [],
      ratingAvg: 4.7,
      ratingCount: 28,
      isActive: true,
      verified: true,
      verificationLevel: 'verified',
      createdAt: DateTime(2025, 1, 1),
    ),
    Ground(
      id: 'curated_bengaluru_club',
      ownerUid: 'system_curated',
      name: 'Koramangala Cricket Arena',
      city: 'Bengaluru',
      address: '80 Feet Road, 4th Block, Koramangala, Bengaluru',
      latitude: 12.9352,
      longitude: 77.6245,
      sportTypes: const ['Cricket', 'Box Cricket'],
      pitchType: 'Turf',
      facilities: const ['Turf Pitch', 'Floodlights', 'Practice Nets', 'Drinking Water'],
      pricePerHour: 1400,
      openingHour: 6,
      closingHour: 23,
      slotMinutes: 60,
      blockedDates: const [],
      photos: const [],
      ratingAvg: 4.8,
      ratingCount: 45,
      isActive: true,
      verified: true,
      verificationLevel: 'verified',
      createdAt: DateTime(2025, 1, 1),
    ),
    Ground(
      id: 'curated_delhi_turf',
      ownerUid: 'system_curated',
      name: 'Capital Cricket Hub',
      city: 'Delhi',
      address: 'Siri Fort Institutional Area, New Delhi',
      latitude: 28.5529,
      longitude: 77.2185,
      sportTypes: const ['Cricket'],
      pitchType: 'Turf',
      facilities: const ['Turf Pitch', 'Practice Nets', 'Pavilion', 'Parking'],
      pricePerHour: 1300,
      openingHour: 6,
      closingHour: 22,
      slotMinutes: 60,
      blockedDates: const [],
      photos: const [],
      ratingAvg: 4.6,
      ratingCount: 19,
      isActive: true,
      verified: true,
      verificationLevel: 'verified',
      createdAt: DateTime(2025, 1, 1),
    ),
  ];

  Stream<List<Ground>> streamGrounds({
    String? city,
    String? facility,
    int? maxPrice,
    String? currentUid,
    int limit = 50,
  }) {
    Query query = _groundsCol
        .where('is_active', isEqualTo: true)
        .where('verified', isEqualTo: true);

    // Filter by city if specified
    if (city != null && city.trim().isNotEmpty && city != 'All') {
      query = query.where('city', isEqualTo: city.trim());
    }

    query = query.limit(limit);

    return guardFirestoreStream<List<Ground>>(
      operation: 'streamGrounds(city: $city, facility: $facility, maxPrice: $maxPrice)',
      path: 'grounds',
      stream: () => query.snapshots().map((snapshot) {
        var grounds = snapshot.docs.map((doc) {
          return Ground.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
        }).where((g) {
          if (g.isSuspended) return false;

          // Anti-fraud: hide grounds with 3 or more user reports
          if (g.reportCount >= 3) return false;

          // Facility filter
          if (facility != null && facility != 'All' && !g.facilities.contains(facility)) {
            return false;
          }

          // Max price filter
          if (maxPrice != null && g.pricePerHour > maxPrice) {
            return false;
          }

          return true;
        }).toList();

        return grounds;
      }),
    );
  }

  Future<Ground?> getGround(String groundId) async {
    try {
      final doc = await _groundsCol.doc(groundId).get();
      if (doc.exists) {
        return Ground.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
      }
    } catch (_) {}
    return defaultCuratedGrounds.where((g) => g.id == groundId).firstOrNull;
  }

  Stream<Ground?> streamGround(String groundId) {
    return _groundsCol.doc(groundId).snapshots().map((doc) {
      if (doc.exists) {
        return Ground.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
      }
      return defaultCuratedGrounds.where((g) => g.id == groundId).firstOrNull;
    });
  }

  // ----- BOOKINGS & SLOTS -----

  Stream<List<BookedSlot>> streamBookedSlots(String groundId, String dateIso) {
    final sanitizedDate = dateIso.replaceAll('-', '');
    return _groundsCol
        .doc(groundId)
        .collection('booked_slots')
        .where(FieldPath.documentId, isGreaterThanOrEqualTo: '${sanitizedDate}_0000')
        .where(FieldPath.documentId, isLessThanOrEqualTo: '${sanitizedDate}_2359')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return BookedSlot.fromFirestore(doc.data(), doc.id);
      }).toList();
    });
  }

  /// Atomically creates a booking and the minimal public slot lock
  Future<void> createBooking(Booking booking) async {
    final batch = _firestore.batch();

    // 1. Booking document in /bookings/{deterministicId}
    final bookingRef = _bookingsCol.doc(booking.id);
    batch.set(bookingRef, booking.toFirestore());

    // 2. Public minimal lock in /grounds/{groundId}/booked_slots/{slotKey}
    final slotKey = Booking.buildSlotKey(
      dateIso: booking.date,
      startTime: booking.startTime,
    );
    final slotRef = _groundsCol.doc(booking.groundId).collection('booked_slots').doc(slotKey);
    batch.set(slotRef, {
      'status': 'booked',
      'user_id': booking.userId,
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Cancels booking before deadline and frees the public slot lock
  Future<void> cancelBooking({
    required Booking booking,
    required String reason,
  }) async {
    if (!booking.canCancel()) {
      throw Exception('Cancellation deadline has passed (must be cancelled at least 6 hours before slot).');
    }

    final batch = _firestore.batch();

    // 1. Update booking status
    final bookingRef = _bookingsCol.doc(booking.id);
    batch.update(bookingRef, {
      'status': 'cancelled',
      'cancel_reason': reason,
      'updated_at': FieldValue.serverTimestamp(),
    });

    // 2. Free public slot lock
    final slotKey = Booking.buildSlotKey(
      dateIso: booking.date,
      startTime: booking.startTime,
    );
    final slotRef = _groundsCol.doc(booking.groundId).collection('booked_slots').doc(slotKey);
    batch.delete(slotRef);

    await batch.commit();
  }

  /// Owner updates booking status (accept, reject, completed, no-show)
  Future<void> ownerUpdateBookingStatus({
    required Booking booking,
    required String status,
    String? reason,
  }) async {
    final batch = _firestore.batch();
    final bookingRef = _bookingsCol.doc(booking.id);

    final updates = <String, dynamic>{
      'status': status,
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (reason != null) updates['cancel_reason'] = reason;

    batch.update(bookingRef, updates);

    // If rejected or cancelled, delete slot lock to free the slot immediately
    final slotKey = Booking.buildSlotKey(
      dateIso: booking.date,
      startTime: booking.startTime,
    );
    final slotRef = _groundsCol.doc(booking.groundId).collection('booked_slots').doc(slotKey);

    if (status == 'rejected' || status == 'cancelled') {
      batch.delete(slotRef);
    }

    // If completed, increment total_completed_bookings on ground
    if (status == 'completed') {
      final groundRef = _groundsCol.doc(booking.groundId);
      batch.update(groundRef, {
        'total_completed_bookings': FieldValue.increment(1),
      });
    }

    await batch.commit();
  }

  Stream<Booking?> streamBooking(String bookingId) {
    return _bookingsCol.doc(bookingId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return Booking.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  Stream<List<Booking>> streamMyBookings(String userId) {
    return _bookingsCol
        .where('user_id', isEqualTo: userId)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Booking.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Stream<List<Booking>> streamOwnerBookings(String ownerUid) {
    return _bookingsCol
        .where('owner_uid', isEqualTo: ownerUid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Booking.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Stream<List<Ground>> streamOwnerGrounds(String ownerUid) {
    return _groundsCol
        .where('owner_uid', isEqualTo: ownerUid)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Ground.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  Future<void> updateGroundDetails({
    required String groundId,
    required String name,
    required String city,
    required String address,
    required String pitchType,
    required List<String> facilities,
    required int pricePerHour,
    required int openingHour,
    required int closingHour,
    required List<String> blockedDates,
  }) async {
    await _groundsCol.doc(groundId).update({
      'name': name,
      'city': city,
      'address': address,
      'pitch_type': pitchType,
      'facilities': facilities,
      'price_per_hour': pricePerHour,
      'opening_hour': openingHour,
      'closing_hour': closingHour,
      'blocked_dates': blockedDates,
    });
  }

  // ----- GROUND APPLICATIONS (OWNER ONBOARDING) -----

  Future<void> submitApplication(GroundApplication application) async {
    await _applicationsCol.doc(application.uid).set(application.toFirestore());
  }

  Stream<GroundApplication?> streamMyApplication(String uid) {
    return _applicationsCol.doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return GroundApplication.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
    });
  }

  Stream<List<GroundApplication>> streamAllApplications() {
    return _applicationsCol
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return GroundApplication.fromFirestore(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // ----- ADMIN ACTIONS & VERIFICATION -----

  Future<bool> checkIsAdmin(String uid) async {
    try {
      final doc = await _adminsCol.doc(uid).get();
      return doc.exists;
    } catch (_) {
      return false;
    }
  }

  Future<void> adminApproveApplication({
    required GroundApplication app,
    required Map<String, dynamic> checklist,
    required String adminUid,
  }) async {
    final batch = _firestore.batch();

    // 1. Mark application as approved
    final appRef = _applicationsCol.doc(app.uid);
    batch.update(appRef, {
      'status': 'approved',
      'reviewed_by': adminUid,
    });

    // 2. Create the ground document (verified = true, level = 'new')
    final groundRef = _groundsCol.doc(app.uid);
    final ground = Ground(
      id: app.uid,
      ownerUid: app.uid,
      name: app.groundName,
      city: app.city,
      address: app.address,
      sportTypes: const ['cricket'],
      pitchType: app.pitchType,
      facilities: app.facilities,
      pricePerHour: app.pricePerHour,
      openingHour: 6,
      closingHour: 22,
      blockedDates: const [],
      photos: app.photos,
      ratingAvg: 0.0,
      ratingCount: 0,
      isActive: true,
      verified: true,
      verificationLevel: 'new',
      verifiedBy: adminUid,
      verifiedAt: DateTime.now(),
      verificationChecklist: checklist,
      totalCompletedBookings: 0,
      reportCount: 0,
      createdAt: DateTime.now(),
    );
    batch.set(groundRef, ground.toFirestore());

    // 3. Write immutable admin audit entry
    final auditRef = _adminAuditCol.doc();
    batch.set(auditRef, {
      'admin_uid': adminUid,
      'action': 'approve_application',
      'target_id': app.uid,
      'target_type': 'ground',
      'reason': 'Application verified and approved',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> adminRejectApplication({
    required String uid,
    required String reason,
    required String adminUid,
  }) async {
    final batch = _firestore.batch();

    final appRef = _applicationsCol.doc(uid);
    batch.update(appRef, {
      'status': 'rejected',
      'reject_reason': reason,
      'reviewed_by': adminUid,
    });

    final auditRef = _adminAuditCol.doc();
    batch.set(auditRef, {
      'admin_uid': adminUid,
      'action': 'reject_application',
      'target_id': uid,
      'target_type': 'ground_application',
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> adminVerifyGround({
    required String groundId,
    required String adminUid,
    required Map<String, dynamic> checklist,
  }) async {
    final batch = _firestore.batch();

    final groundRef = _groundsCol.doc(groundId);
    batch.update(groundRef, {
      'verification_level': 'verified',
      'verified_by': adminUid,
      'verified_at': FieldValue.serverTimestamp(),
      'verification_checklist': checklist,
    });

    final auditRef = _adminAuditCol.doc();
    batch.set(auditRef, {
      'admin_uid': adminUid,
      'action': 'mark_verified',
      'target_id': groundId,
      'target_type': 'ground',
      'reason': 'Owner passed verification review',
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> adminSuspendGround({
    required String groundId,
    required String reason,
    required String adminUid,
  }) async {
    final batch = _firestore.batch();

    final groundRef = _groundsCol.doc(groundId);
    batch.update(groundRef, {
      'verification_level': 'suspended',
      'is_active': false,
    });

    final auditRef = _adminAuditCol.doc();
    batch.set(auditRef, {
      'admin_uid': adminUid,
      'action': 'suspend_ground',
      'target_id': groundId,
      'target_type': 'ground',
      'reason': reason,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  // ----- REVIEWS & REPORTS -----

  Future<void> submitReview({
    required String groundId,
    required GroundReview review,
  }) async {
    final reviewRef = _groundsCol.doc(groundId).collection('reviews').doc(review.uid);
    await reviewRef.set(review.toFirestore());
  }

  Stream<List<GroundReview>> streamReviews(String groundId) {
    return _groundsCol
        .doc(groundId)
        .collection('reviews')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return GroundReview.fromFirestore(doc.data(), doc.id);
      }).toList();
    });
  }

  Future<void> submitReport({
    required String groundId,
    required GroundReport report,
  }) async {
    final batch = _firestore.batch();

    final reportRef = _groundsCol.doc(groundId).collection('reports').doc(report.uid);
    batch.set(reportRef, report.toFirestore());

    final groundRef = _groundsCol.doc(groundId);
    batch.update(groundRef, {
      'report_count': FieldValue.increment(1),
    });

    await batch.commit();
  }
}

// ----- RIVERPOD PROVIDERS -----

final groundRepositoryProvider = Provider<GroundRepository>((ref) {
  return GroundRepository();
});

final paymentServiceProvider = Provider<PaymentService>((ref) {
  return PayAtVenuePaymentService();
});

final isAdminProvider = FutureProvider.autoDispose<bool>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return false;
  return ref.watch(groundRepositoryProvider).checkIsAdmin(user.uid);
});

class GroundsFilterCityNotifier extends Notifier<String> {
  @override
  String build() => 'All';
  void setCity(String city) => state = city;
}

final groundsFilterCityProvider =
    NotifierProvider<GroundsFilterCityNotifier, String>(
        GroundsFilterCityNotifier.new);

class GroundsFilterFacilityNotifier extends Notifier<String> {
  @override
  String build() => 'All';
  void setFacility(String facility) => state = facility;
}

final groundsFilterFacilityProvider =
    NotifierProvider<GroundsFilterFacilityNotifier, String>(
        GroundsFilterFacilityNotifier.new);

class GroundsFilterMaxPriceNotifier extends Notifier<int?> {
  @override
  int? build() => null;
  void setMaxPrice(int? price) => state = price;
}

final groundsFilterMaxPriceProvider =
    NotifierProvider<GroundsFilterMaxPriceNotifier, int?>(
        GroundsFilterMaxPriceNotifier.new);

final groundsStreamProvider = StreamProvider.autoDispose<List<Ground>>((ref) {
  final repo = ref.watch(groundRepositoryProvider);
  final city = ref.watch(groundsFilterCityProvider);
  final facility = ref.watch(groundsFilterFacilityProvider);
  final maxPrice = ref.watch(groundsFilterMaxPriceProvider);
  final user = ref.watch(authStateProvider).value;

  return repo.streamGrounds(
    city: city,
    facility: facility,
    maxPrice: maxPrice,
    currentUid: user?.uid,
  );
});

final groundDetailProvider =
    StreamProvider.autoDispose.family<Ground?, String>((ref, groundId) {
  return ref.watch(groundRepositoryProvider).streamGround(groundId);
});

final groundReviewsProvider =
    StreamProvider.autoDispose.family<List<GroundReview>, String>((ref, groundId) {
  return ref.watch(groundRepositoryProvider).streamReviews(groundId);
});

final bookedSlotsStreamProvider = StreamProvider.autoDispose
    .family<List<BookedSlot>, ({String groundId, String dateIso})>((ref, arg) {
  return ref.watch(groundRepositoryProvider).streamBookedSlots(arg.groundId, arg.dateIso);
});

final bookingDetailProvider =
    StreamProvider.autoDispose.family<Booking?, String>((ref, bookingId) {
  return ref.watch(groundRepositoryProvider).streamBooking(bookingId);
});

final myBookingsProvider = StreamProvider.autoDispose<List<Booking>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(groundRepositoryProvider).streamMyBookings(user.uid);
});

final ownerBookingsProvider = StreamProvider.autoDispose<List<Booking>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(groundRepositoryProvider).streamOwnerBookings(user.uid);
});

final ownerGroundsProvider = StreamProvider.autoDispose<List<Ground>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(groundRepositoryProvider).streamOwnerGrounds(user.uid);
});

final myGroundApplicationProvider =
    StreamProvider.autoDispose<GroundApplication?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return ref.watch(groundRepositoryProvider).streamMyApplication(user.uid);
});

final allGroundApplicationsProvider =
    StreamProvider.autoDispose<List<GroundApplication>>((ref) {
  return ref.watch(groundRepositoryProvider).streamAllApplications();
});
