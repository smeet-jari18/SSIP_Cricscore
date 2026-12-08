# Ground Booking & Management Audit (Phase 3)

**Date**: 2026-11-13  
**Target Plan**: Firebase Spark Plan (Zero Cloud Functions, Local Client Compute)  
**Payment Model**: Pay At Venue (Offline First) + Razorpay Go-Live Architecture Documented  

---

## Codebase Inventory & Status

| Item / Component | File Path | Status | Evidence / Notes |
| :--- | :--- | :--- | :--- |
| **Grounds Tab Screen** | `lib/features/grounds/presentation/grounds_screen.dart` | **PLACEHOLDER** | Contains hardcoded static container for "PPSU Cricket Ground". No data flow, filters, or slot booking. To be replaced. |
| **Profile Bookings Stat Query** | `lib/features/profile/presentation/profile_stats_provider.dart:40-43` | **REAL** | Firestore aggregate query `collection('bookings').where('user_id', isEqualTo: uid).count()` exists and works. |
| **Profile Screen Bookings Tap** | `lib/features/profile/presentation/profile_screen.dart:629` | **PARTIAL** | Tapping "Bookings" currently pushes `/grounds`. Needs to push `/bookings` (My Bookings). |
| **Create Match Wizard Ground Input** | `lib/features/matches/presentation/create_match_wizard_screen.dart:53` | **PARTIAL** | Only allows free-text ground name. Needs selector from user's confirmed bookings + free-text fallback. |
| **Ground Models** | `lib/features/grounds/domain/ground_models.dart` | **MISSING** | No models for `Ground`, `GroundApplication`, `Booking`, `BookedSlot`, `GroundReview`, `GroundReport`, `AdminAudit`. |
| **Ground Repository & Providers** | `lib/features/grounds/data/ground_repository.dart` | **MISSING** | No Firestore repository or Riverpod stream/future providers for grounds or bookings. |
| **Payment Service Layer** | `lib/features/grounds/domain/payment_service.dart` | **MISSING** | No abstract `PaymentService` or `PayAtVenuePaymentService` implementation. |
| **Razorpay Architecture Doc** | `cricscore_flutter/RAZORPAY_GO_LIVE.md` | **MISSING** | Cloud Function, webhook, and Play Billing exemption guidelines not documented yet. |
| **Ground Detail Screen** | `lib/features/grounds/presentation/ground_detail_screen.dart` | **MISSING** | Facilities, pricing, reviews, map launcher, and slot booking entry point missing. |
| **Slot Picker & 14-Day Calendar** | `lib/features/grounds/presentation/slot_picker_screen.dart` | **MISSING** | 14-day calendar, booked slot detection via `booked_slots` subcollection, past slot disabling missing. |
| **Booking Confirm Screen** | `lib/features/grounds/presentation/booking_confirm_screen.dart` | **MISSING** | Summary, note input, Pay at Venue flow, deterministic ID generation missing. |
| **My Bookings Screen** | `lib/features/grounds/presentation/my_bookings_screen.dart` | **MISSING** | Tabs (Upcoming / Past / Cancelled), status chips, 6-hour cancellation window missing. |
| **Booking Detail & Share** | `lib/features/grounds/presentation/booking_detail_screen.dart` | **MISSING** | Booking pass, directions, share text intent missing. |
| **Become Ground Owner Application** | `lib/features/grounds/presentation/owner/ground_application_screen.dart` | **MISSING** | Application form, ownership declaration checkbox, and application status tracker missing. |
| **Owner Dashboard Hub** | `lib/features/grounds/presentation/owner/owner_dashboard_screen.dart` | **MISSING** | Today's slots, pending request badge, earnings summary, Accept/Reject requests missing. |
| **Owner Manage Availability** | `lib/features/grounds/presentation/owner/manage_availability_screen.dart` | **MISSING** | Slot blocking, blocked dates, opening/closing hour management missing. |
| **Owner Add/Edit Ground** | `lib/features/grounds/presentation/owner/edit_ground_screen.dart` | **MISSING** | Pitch type, facilities, prices, coordinates management missing. |
| **Admin Review & Verification** | `lib/features/grounds/presentation/admin/admin_ground_review_screen.dart` | **MISSING** | Admin checklist toggles, Approve (level "new"), Mark verified, Reject, Suspend missing. |
| **Ground Reviews Subcollection** | `grounds/{id}/reviews/{uid}` | **MISSING** | No rating calculation or aggregate average query implementation. |
| **Firestore Rules for Grounds/Bookings** | `firebase/firestore.rules:201-285` | **PARTIAL** | Existing rules have preliminary sketch. Needs deterministic ID enforcement, `booked_slots` getAfter batch validation, admin verification checklist, reports anti-fraud, and audit logs. |
| **Firestore Indexes** | `firebase/firestore.indexes.json` | **PARTIAL** | Missing compound indexes for bookings by status/date and grounds by city/verification. |
| **Unit Tests** | `test/unit/ground_booking_test.dart` | **MISSING** | Slot generation, pricing calculation, cancellation deadline window, deterministic doc ID building tests missing. |
| **Widget Tests** | `test/widget/ground_booking_widgets_test.dart` | **MISSING** | Slot picker widget, booking confirm widget, admin review screen widget, 320dp overflow tests missing. |
| **Emulator Rules Tests** | `test/test_rules_ground_booking.mjs` | **MISSING** | Double booking prevention, getAfter batch validation, admin restrictions, cancellation deadline tests missing. |

---

## Data Model Compatibility & Decisions

1. **Deterministic Booking Document ID**:
   - `bookings/{groundId_yyyyMMdd_HHmm}` guarantees that two users cannot create a booking for the same slot. Firestore rules will enforce `bookingId == request.resource.data.ground_id + '_' + request.resource.data.date + '_' + request.resource.data.start_time` and `!exists(bookingDoc)`.
2. **Public Minimal Slot Lock (`booked_slots`)**:
   - `grounds/{groundId}/booked_slots/{date_start}` holds `{ status: 'booked', user_id: auth.uid }`. Rules enforce that creating a booking doc requires creating this doc in the same batch using `getAfter()`. When cancelled or rejected by owner, a batch deletes the `booked_slots` lock and updates `bookings` status to `cancelled`/`rejected`. This frees the slot immediately while keeping the booking history intact!
3. **Anti-Fraud & Verification**:
   - `grounds/{id}` holds `verification_level: 'new' | 'verified' | 'suspended'`, `verification_checklist`, `total_completed_bookings`, and `report_count`.
   - `admins/{uid}` document check controls admin actions. Admin reviews write immutable audit entries to `admin_audit/{id}`.
   - User reviews are stored in `grounds/{groundId}/reviews/{uid}` only writable if the user has a confirmed/completed booking at that ground. Rating average is computed via aggregate query, eliminating client race conditions.

