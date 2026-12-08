# Razorpay Online Payments: Production Go-Live Guide

This document outlines the complete architectural roadmap to upgrade CricScore Ground Booking from the current **Offline Pay-At-Venue** model (Firebase Spark Plan) to **Online Razorpay Payments & Marketplace Split Payouts** (Firebase Blaze Plan).

---

## 1. Google Play Store Policy Compliance

> **Important**: Rental of physical real-world sports facilities (cricket grounds, turf pitches, practice nets) constitutes **physical goods and services**. Under Google Play's Payments Policy (Section 3: *In-App Purchases*), transactions for real-world physical venue bookings are **exempt from Google Play In-App Billing** and may use external payment gateways such as Razorpay, UPI, credit/debit cards, and NetBanking.

---

## 2. Infrastructure Prerequisites

1. **Firebase Upgrade**: Upgrade the project from Spark to the **Blaze (Pay-as-you-go)** plan to allow outbound HTTPS requests from Cloud Functions to `api.razorpay.com`.
2. **Google Cloud Secret Manager**:
   - `RAZORPAY_KEY_ID`
   - `RAZORPAY_KEY_SECRET`
   - `RAZORPAY_WEBHOOK_SECRET`
   *Never store Razorpay API keys or secrets in the Flutter app source code, assets, or environment variables.*

---

## 3. Server Architecture (Cloud Functions)

### Function 1: `createRazorpayOrder` (Callable Function)
- **Trigger**: Client requests online checkout for a booking.
- **Security Validation**:
  - Validates caller authentication (`context.auth.uid`).
  - Reads `grounds/{groundId}` directly on the server to obtain the authoritative `price_per_hour`.
  - Re-computes the amount server-side (preventing client-side price tampering).
  - Verifies that the slot in `grounds/{groundId}/booked_slots/{slotKey}` is still available.
- **Execution**:
  - Calls `razorpay.orders.create({ amount: amountInPaise, currency: "INR", receipt: bookingId })`.
  - Writes pending order details to `bookings/{bookingId}` (`razorpay_order_id`, `payment_status: "pending"`).
  - Returns `order_id` to the Flutter client.

### Function 2: `razorpayWebhook` (HTTP Cloud Function)
- **Trigger**: HTTPS POST from Razorpay server upon payment completion (`payment.captured` / `order.paid`).
- **Signature Verification**:
  - Computes `crypto.createHmac('sha256', WEBHOOK_SECRET).update(rawBody).digest('hex')`.
  - Compares cryptographically with header `x-razorpay-signature`.
- **Atomic State Update**:
  - Updates `bookings/{bookingId}`:
    - `payment_status = "paid"`
    - `status = "confirmed"`
    - `razorpay_payment_id = payment.id`
    - `updated_at = serverTimestamp()`
  - Ensures `grounds/{groundId}/booked_slots/{slotKey}` remains locked.

---

## 4. Razorpay Route (Marketplace Payouts & Anti-Fraud)

To automatically disburse earnings to ground owners:

1. **Owner Onboarding (Linked Accounts)**:
   - Ground owners onboard via Razorpay Route API (`/v1/accounts`) providing bank account, IFSC, and business KYC.
   - Ground owner's `razorpay_account_id` is saved on `ground_applications/{uid}`.
2. **Escrow / Payment Hold**:
   - Payments are placed on hold (`on_hold: 1`) at capture time.
   - Payout release is triggered only when the match booking reaches `status == "completed"` or 2 hours post slot completion.
   - If the ground owner is a no-show or cancels, an automated 100% refund is initiated back to the player's original payment method.
3. **Platform Commission**:
   - Standard marketplace fee (e.g., 5%) deducted automatically at split time.
4. **New Owner Delayed Payouts**:
   - Accounts with `verification_level == 'new'` have a mandatory 7-day settlement delay or require 5 completed bookings before funds transfer.

---

## 5. Flutter Client Integration

1. Switch active payment service in Riverpod dependency injection:
   ```dart
   final paymentServiceProvider = Provider<PaymentService>((ref) {
     return RazorpayPaymentService();
   });
   ```
2. Integrate `razorpay_flutter` plugin for checkout sheet presentation.
3. Handshake response with `verifyPayment()` before updating local UI state.

