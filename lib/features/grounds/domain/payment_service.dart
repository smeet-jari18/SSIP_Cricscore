enum PaymentStatus { success, pending, failed }

class PaymentResult {
  final PaymentStatus status;
  final String transactionId;
  final String message;

  const PaymentResult({
    required this.status,
    required this.transactionId,
    required this.message,
  });
}

class PaymentVerificationResult {
  final bool isVerified;
  final String transactionId;
  final String? errorMessage;

  const PaymentVerificationResult({
    required this.isVerified,
    required this.transactionId,
    this.errorMessage,
  });
}

class RefundResult {
  final bool isRefunded;
  final String refundId;
  final String? message;

  const RefundResult({
    required this.isRefunded,
    required this.refundId,
    this.message,
  });
}

abstract class PaymentService {
  Future<PaymentResult> createPayment({
    required String bookingId,
    required int amountInInr,
    required String customerPhone,
    required String customerEmail,
  });

  Future<PaymentVerificationResult> verifyPayment({
    required String paymentId,
    required String orderId,
    required String signature,
  });

  Future<RefundResult> refund({
    required String paymentId,
    required int amountInInr,
    required String reason,
  });
}

/// Offline-first Pay-At-Venue implementation (Phase 3 Active Mode)
class PayAtVenuePaymentService implements PaymentService {
  @override
  Future<PaymentResult> createPayment({
    required String bookingId,
    required int amountInInr,
    required String customerPhone,
    required String customerEmail,
  }) async {
    // Generates offline payment token for venue settlement
    final txId = 'VENUE_${bookingId}_${DateTime.now().millisecondsSinceEpoch}';
    return PaymentResult(
      status: PaymentStatus.success,
      transactionId: txId,
      message: 'Payment will be collected at the venue before match commencement.',
    );
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String paymentId,
    required String orderId,
    required String signature,
  }) async {
    return PaymentVerificationResult(
      isVerified: true,
      transactionId: paymentId,
    );
  }

  @override
  Future<RefundResult> refund({
    required String paymentId,
    required int amountInInr,
    required String reason,
  }) async {
    return const RefundResult(
      isRefunded: true,
      refundId: 'VENUE_CANCELLATION_NO_CHARGE',
      message: 'No online payment was charged; no refund required.',
    );
  }
}

/// Razorpay Online Payment Gateway Stub (Phase 4 Preparation)
/// Requires: Firebase Blaze plan, Cloud Functions, Razorpay Route API keys in Secret Manager.
class RazorpayPaymentService implements PaymentService {
  @override
  Future<PaymentResult> createPayment({
    required String bookingId,
    required int amountInInr,
    required String customerPhone,
    required String customerEmail,
  }) async {
    // TODO: Phase 4 Online Integration
    // Call Callable Cloud Function 'createRazorpayOrder' with bookingId and amount.
    // Order ID must be returned by server to ensure price tampering is impossible.
    throw UnsupportedError(
      'Online payments are currently disabled on the Spark plan. '
      'Please consult RAZORPAY_GO_LIVE.md for Cloud Function and Blaze setup.',
    );
  }

  @override
  Future<PaymentVerificationResult> verifyPayment({
    required String paymentId,
    required String orderId,
    required String signature,
  }) async {
    // TODO: Verify HMAC SHA-256 signature via backend webhook Cloud Function
    throw UnsupportedError(
      'Online payment verification must run on Cloud Functions to safeguard Razorpay secret keys.',
    );
  }

  @override
  Future<RefundResult> refund({
    required String paymentId,
    required int amountInInr,
    required String reason,
  }) async {
    // TODO: Trigger Razorpay Route refund via Cloud Function
    throw UnsupportedError('Refunds require Cloud Functions server integration.');
  }
}

