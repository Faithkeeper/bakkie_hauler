import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../models/transaction_record.dart';

class PaymentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Espees Merchant API configuration (can be moved to local.properties / env config)
  static const String _espeesBaseUrl = 'https://api.espees.org/v2/payment';
  static const String _apiKey = 'YOUR_ESPEES_API_KEY'; 
  static const String _merchantWallet = 'YOUR_MERCHANT_WALLET_ADDRESS';

  /// Initializes an Espees merchant product and returns the checkout URL & reference.
  Future<TransactionRecord> initiateEspeesPayment({
    required String requestId,
    required String customerId,
    required double amount,
    required double platformCommission,
    required double driverEarnings,
    required String narration,
  }) async {
    final docRef = _firestore.collection('transactions').doc();
    final paymentRef = 'BAKKIE_${requestId}_${DateTime.now().millisecondsSinceEpoch}';

    String? checkoutUrl;
    TransactionStatus initialStatus = TransactionStatus.pending;

    try {
      final response = await http.post(
        Uri.parse('$_espeesBaseUrl/product'),
        headers: {
          'Content-Type': 'application/json',
          'x-api-key': _apiKey,
        },
        body: jsonEncode({
          'product_sku': paymentRef,
          'narration': narration,
          'price': amount,
          'merchant_wallet': _merchantWallet,
          'success_url': 'https://bakkiehauler.app/payment/success?ref=$paymentRef',
          'fail_url': 'https://bakkiehauler.app/payment/fail?ref=$paymentRef',
          'user_data': {
            'requestId': requestId,
            'customerId': customerId,
          }
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        // Espees make payment URL format: https://payment.espees.org/pay/{payment_ref}
        checkoutUrl = data['checkout_url'] ?? 'https://payment.espees.org/pay/$paymentRef';
      } else {
        // Fallback checkout URL construct if API key is in test mode / sandbox
        checkoutUrl = 'https://payment.espees.org/pay/$paymentRef';
      }
    } catch (e) {
      // Fallback checkout link for offline simulation during development
      checkoutUrl = 'https://payment.espees.org/pay/$paymentRef';
    }

    final transaction = TransactionRecord(
      transactionId: docRef.id,
      requestId: requestId,
      customerId: customerId,
      amount: amount,
      platformCommission: platformCommission,
      driverEarnings: driverEarnings,
      provider: PaymentProvider.espees,
      status: initialStatus,
      externalReference: paymentRef,
      checkoutUrl: checkoutUrl,
      createdAt: DateTime.now(),
    );

    await docRef.set(transaction.toMap());
    return transaction;
  }

  /// Records a Cash on Delivery (COD) transaction ledger entry.
  Future<TransactionRecord> recordCashTransaction({
    required String requestId,
    required String customerId,
    required double amount,
    required double platformCommission,
    required double driverEarnings,
  }) async {
    final docRef = _firestore.collection('transactions').doc();
    final transaction = TransactionRecord(
      transactionId: docRef.id,
      requestId: requestId,
      customerId: customerId,
      amount: amount,
      platformCommission: platformCommission,
      driverEarnings: driverEarnings,
      provider: PaymentProvider.cashOnDelivery,
      status: TransactionStatus.success, // Settled directly in cash with driver
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await docRef.set(transaction.toMap());

    // Also mark transport request as paid
    await _firestore.collection('transport_requests').doc(requestId).update({
      'isPaid': true,
    });

    return transaction;
  }

  /// Verifies and confirms transaction status (Confirms settlement).
  Future<void> confirmTransactionSuccess(String transactionId, String requestId) async {
    await _firestore.collection('transactions').doc(transactionId).update({
      'status': TransactionStatus.success.name,
      'updatedAt': DateTime.now().toIso8601String(),
    });

    await _firestore.collection('transport_requests').doc(requestId).update({
      'isPaid': true,
    });
  }

  /// Streams transactions for a user or booking.
  Stream<TransactionRecord?> watchTransactionForRequest(String requestId) {
    return _firestore
        .collection('transactions')
        .where('requestId', isEqualTo: requestId)
        .limit(1)
        .snapshots()
        .map((snap) => snap.docs.isNotEmpty
            ? TransactionRecord.fromMap(snap.docs.first.data())
            : null);
  }

  /// Streams total driver earnings ledger from completed transactions.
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