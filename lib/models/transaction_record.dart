enum PaymentProvider { espees, cashOnDelivery, instantEFT }
enum TransactionStatus { pending, success, failed, refunded }

class TransactionRecord {
  final String transactionId;
  final String requestId;
  final String customerId;
  final double amount;
  final double platformCommission;
  final double driverEarnings;
  final PaymentProvider provider;
  final TransactionStatus status;
  final String? externalReference; // e.g. Espees payment_ref
  final String? checkoutUrl;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const TransactionRecord({
    required this.transactionId,
    required this.requestId,
    required this.customerId,
    required this.amount,
    required this.platformCommission,
    required this.driverEarnings,
    required this.provider,
    required this.status,
    this.externalReference,
    this.checkoutUrl,
    required this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'transactionId': transactionId,
      'requestId': requestId,
      'customerId': customerId,
      'amount': amount,
      'platformCommission': platformCommission,
      'driverEarnings': driverEarnings,
      'provider': provider.name,
      'status': status.name,
      'externalReference': externalReference,
      'checkoutUrl': checkoutUrl,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  factory TransactionRecord.fromMap(Map<String, dynamic> map) {
    return TransactionRecord(
      transactionId: map['transactionId'] ?? '',
      requestId: map['requestId'] ?? '',
      customerId: map['customerId'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      platformCommission: (map['platformCommission'] ?? 0.0).toDouble(),
      driverEarnings: (map['driverEarnings'] ?? 0.0).toDouble(),
      provider: PaymentProvider.values.firstWhere(
        (e) => e.name == map['provider'],
        orElse: () => PaymentProvider.espees,
      ),
      status: TransactionStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => TransactionStatus.pending,
      ),
      externalReference: map['externalReference'],
      checkoutUrl: map['checkoutUrl'],
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.parse(map['updatedAt'])
          : null,
    );
  }
}