import 'package:cloud_firestore/cloud_firestore.dart';

/// Tracks restaurant registration & subscription metadata in `AdminSignUp`.
/// Currently all restaurants are on the `free` plan (`isActive: true`).
/// In the future, Razorpay checkout can update `planType`, `subscriptionStatus`,
/// `planEndDate`, `lastPaymentId`, `lastPaymentAmount`, and `lastPaymentDate`.
class SubscriptionService {
  SubscriptionService._();

  // TODO: Add Razorpay Key ID here when ready to enable paid plans.
  static const String razorpayKeyId = '';

  /// Default subscription fields saved at registration time.
  static Map<String, dynamic> initialFreePlanFields() {
    return {
      'registeredAt': FieldValue.serverTimestamp(),
      'planType': 'free',
      'subscriptionStatus': 'active',
      'planStartDate': FieldValue.serverTimestamp(),
      'planEndDate': null,
      'isActive': true,
      'razorpayCustomerId': null,
      'lastPaymentId': null,
      'lastPaymentAmount': 0,
      'lastPaymentDate': null,
    };
  }

  /// Checks whether a restaurant account is allowed to log in.
  static bool canAccessAdmin(Map<String, dynamic> data) {
    final isActive = data['isActive'] as bool? ?? true;
    if (!isActive) return false;

    final status = data['subscriptionStatus']?.toString() ?? 'active';
    if (status == 'expired' || status == 'suspended') return false;

    final planType = data['planType']?.toString() ?? 'free';
    if (planType != 'free' && data['planEndDate'] is Timestamp) {
      final endDate = (data['planEndDate'] as Timestamp).toDate();
      if (DateTime.now().isAfter(endDate)) return false;
    }

    return true;
  }
}
