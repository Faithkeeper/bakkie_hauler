import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PaymentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Marks a request as paid (e.g. after successful gateway webhook or cash/card confirmation)
  Future<void> markRequestAsPaid(String requestId) async {
    await _firestore.collection('transport_requests').doc(requestId).update({
      'isPaid': true,
    });
  }

  /// Streams total earnings for a specific driver
  Stream<double> watchDriverTotalEarnings(String driverId) {
    return _firestore
        .collection('transport_requests')
        .where('assignedDriverId', isEqualTo: driverId)
        .where('status', isEqualTo: 'completed')
        .snapshots()
        .map((snapshot) {
      double total = 0.0;
      for (var doc in snapshot.docs) {
        total += (doc.data()['driverEarnings'] ?? 0.0).toDouble();
      }
      return total;
    });
  }
}

final paymentServiceProvider = Provider<PaymentService>((ref) => PaymentService());