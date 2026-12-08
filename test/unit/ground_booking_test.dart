import 'package:flutter_test/flutter_test.dart';
import 'package:cricscore_flutter/features/grounds/domain/ground_models.dart';

void main() {
  group('Ground Booking Unit Tests', () {
    test('Deterministic Booking ID and Slot Key generation', () {
      final bookingId = Booking.buildId(
        groundId: 'ground_xyz',
        dateIso: '2026-12-25',
        startTime: '08:30',
      );
      expect(bookingId, equals('ground_xyz_20261225_0830'));

      final slotKey = Booking.buildSlotKey(
        dateIso: '2026-12-25',
        startTime: '08:30',
      );
      expect(slotKey, equals('20261225_0830'));
    });

    test('Two different grounds booking same date and slot produce distinct IDs without collision', () {
      const dateIso = '2026-12-25';
      const startTime = '08:30';

      final bookingIdGroundA = Booking.buildId(
        groundId: 'ground_aaa',
        dateIso: dateIso,
        startTime: startTime,
      );
      final bookingIdGroundB = Booking.buildId(
        groundId: 'ground_bbb',
        dateIso: dateIso,
        startTime: startTime,
      );

      expect(bookingIdGroundA, equals('ground_aaa_20261225_0830'));
      expect(bookingIdGroundB, equals('ground_bbb_20261225_0830'));
      expect(bookingIdGroundA, isNot(equals(bookingIdGroundB)));

      final slotKeyGroundA = Booking.buildSlotKey(
        dateIso: dateIso,
        startTime: startTime,
      );
      final slotKeyGroundB = Booking.buildSlotKey(
        dateIso: dateIso,
        startTime: startTime,
      );
      expect(slotKeyGroundA, equals('20261225_0830'));
      expect(slotKeyGroundB, equals('20261225_0830'));
    });

    test('Cancellation deadline window (6 hours before match start)', () {
      final now = DateTime.now();

      // Slot 24 hours in the future -> can cancel
      final futureDate = now.add(const Duration(days: 2));
      final futureDateIso =
          '${futureDate.year}-${futureDate.month.toString().padLeft(2, '0')}-${futureDate.day.toString().padLeft(2, '0')}';
      final futureBooking = Booking(
        id: 'b1',
        groundId: 'g1',
        groundName: 'Eden Gardens',
        ownerUid: 'owner1',
        userId: 'u1',
        userName: 'Player One',
        date: futureDateIso,
        startTime: '10:00',
        endTime: '12:00',
        amount: 1000,
        status: 'confirmed',
        createdAt: now,
        updatedAt: now,
      );
      expect(futureBooking.canCancel(), isTrue);

      // Slot in the past -> cannot cancel
      final pastDate = now.subtract(const Duration(days: 1));
      final pastDateIso =
          '${pastDate.year}-${pastDate.month.toString().padLeft(2, '0')}-${pastDate.day.toString().padLeft(2, '0')}';
      final pastBooking = Booking(
        id: 'b2',
        groundId: 'g1',
        groundName: 'Eden Gardens',
        ownerUid: 'owner1',
        userId: 'u1',
        userName: 'Player One',
        date: pastDateIso,
        startTime: '10:00',
        endTime: '12:00',
        amount: 1000,
        status: 'confirmed',
        createdAt: pastDate,
        updatedAt: pastDate,
      );
      expect(pastBooking.canCancel(), isFalse);

      // Already cancelled or completed booking -> cannot cancel
      final cancelledBooking = Booking(
        id: 'b3',
        groundId: 'g1',
        groundName: 'Eden Gardens',
        ownerUid: 'owner1',
        userId: 'u1',
        userName: 'Player One',
        date: futureDateIso,
        startTime: '10:00',
        endTime: '12:00',
        amount: 1000,
        status: 'cancelled',
        createdAt: now,
        updatedAt: now,
      );
      expect(cancelledBooking.canCancel(), isFalse);
    });

    test('Ground verification levels and badges', () {
      final newGround = Ground(
        id: 'g_new',
        ownerUid: 'owner_1',
        name: 'New Ground',
        city: 'Surat',
        address: 'Dumas Road',
        sportTypes: const ['cricket'],
        pitchType: 'turf',
        facilities: const ['Parking'],
        pricePerHour: 600,
        openingHour: 6,
        closingHour: 22,
        blockedDates: const [],
        photos: const [],
        verificationLevel: 'new',
        createdAt: DateTime.now(),
      );
      expect(newGround.isNewlyListed, isTrue);
      expect(newGround.isVerifiedBadge, isFalse);
      expect(newGround.isSuspended, isFalse);

      final verifiedGround = Ground(
        id: 'g_ver',
        ownerUid: 'owner_2',
        name: 'Verified Arena',
        city: 'Ahmedabad',
        address: 'Motera',
        sportTypes: const ['cricket'],
        pitchType: 'turf',
        facilities: const ['Parking', 'Floodlights'],
        pricePerHour: 1200,
        openingHour: 6,
        closingHour: 23,
        blockedDates: const [],
        photos: const [],
        verificationLevel: 'verified',
        verified: true,
        createdAt: DateTime.now(),
      );
      expect(verifiedGround.isNewlyListed, isFalse);
      expect(verifiedGround.isVerifiedBadge, isTrue);
      expect(verifiedGround.isSuspended, isFalse);

      final suspendedGround = Ground(
        id: 'g_sus',
        ownerUid: 'owner_3',
        name: 'Suspended Pitch',
        city: 'Vadodara',
        address: 'Alkapuri',
        sportTypes: const ['cricket'],
        pitchType: 'matting',
        facilities: const [],
        pricePerHour: 400,
        openingHour: 8,
        closingHour: 18,
        blockedDates: const [],
        photos: const [],
        verificationLevel: 'suspended',
        isActive: false,
        createdAt: DateTime.now(),
      );
      expect(suspendedGround.isSuspended, isTrue);
      expect(suspendedGround.isNewlyListed, isFalse);
      expect(suspendedGround.isVerifiedBadge, isFalse);
    });

    test('Anti-fraud: reports threshold', () {
      final reportedGround = Ground(
        id: 'g_rep',
        ownerUid: 'owner_bad',
        name: 'Reported Ground',
        city: 'Mumbai',
        address: 'Bandra',
        sportTypes: const ['cricket'],
        pitchType: 'turf',
        facilities: const [],
        pricePerHour: 1500,
        openingHour: 6,
        closingHour: 22,
        blockedDates: const [],
        photos: const [],
        verificationLevel: 'verified',
        verified: true,
        reportCount: 3,
        createdAt: DateTime.now(),
      );

      expect(reportedGround.reportCount >= 3, isTrue);
    });

    test('Blocked dates filtering', () {
      final groundWithBlocked = Ground(
        id: 'g_block',
        ownerUid: 'owner_b',
        name: 'Holiday Ground',
        city: 'Pune',
        address: 'FC Road',
        sportTypes: const ['cricket'],
        pitchType: 'turf',
        facilities: const [],
        pricePerHour: 800,
        openingHour: 6,
        closingHour: 22,
        blockedDates: const ['2026-12-25', '2026-12-31'],
        photos: const [],
        createdAt: DateTime.now(),
      );

      expect(groundWithBlocked.blockedDates.contains('2026-12-25'), isTrue);
      expect(groundWithBlocked.blockedDates.contains('2026-12-26'), isFalse);
    });
  });
}

