enum ComplaintCategory { propertyDamage, lateArrival, unsafeDriving, unprofessionalism, paymentDispute, other }
enum DisputeStatus { open, investigating, resolved, closed }
enum EmergencyType { accident, breakdown, threatOrHarassment, medical, other }

class ReviewRecord {
  final String reviewId;
  final String requestId;
  final String authorId;
  final String authorName;
  final String targetUserId;
  final double rating; // 1.0 to 5.0
  final String comment;
  final DateTime createdAt;

  const ReviewRecord({
    required this.reviewId,
    required this.requestId,
    required this.authorId,
    required this.authorName,
    required this.targetUserId,
    required this.rating,
    required this.comment,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'reviewId': reviewId,
        'requestId': requestId,
        'authorId': authorId,
        'authorName': authorName,
        'targetUserId': targetUserId,
        'rating': rating,
        'comment': comment,
        'createdAt': createdAt.toIso8601String(),
      };

  factory ReviewRecord.fromMap(Map<String, dynamic> map) => ReviewRecord(
        reviewId: map['reviewId'] ?? '',
        requestId: map['requestId'] ?? '',
        authorId: map['authorId'] ?? '',
        authorName: map['authorName'] ?? '',
        targetUserId: map['targetUserId'] ?? '',
        rating: (map['rating'] ?? 5.0).toDouble(),
        comment: map['comment'] ?? '',
        createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
      );
}

class DisputeRecord {
  final String disputeId;
  final String requestId;
  final String reporterId;
  final ComplaintCategory category;
  final String description;
  final DisputeStatus status;
  final DateTime createdAt;

  const DisputeRecord({
    required this.disputeId,
    required this.requestId,
    required this.reporterId,
    required this.category,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'disputeId': disputeId,
        'requestId': requestId,
        'reporterId': reporterId,
        'category': category.name,
        'description': description,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
      };

  factory DisputeRecord.fromMap(Map<String, dynamic> map) => DisputeRecord(
        disputeId: map['disputeId'] ?? '',
        requestId: map['requestId'] ?? '',
        reporterId: map['reporterId'] ?? '',
        category: ComplaintCategory.values.firstWhere(
          (e) => e.name == map['category'],
          orElse: () => ComplaintCategory.other,
        ),
        description: map['description'] ?? '',
        status: DisputeStatus.values.firstWhere(
          (e) => e.name == map['status'],
          orElse: () => DisputeStatus.open,
        ),
        createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
      );
}

class EmergencyLog {
  final String logId;
  final String requestId;
  final String userId;
  final EmergencyType emergencyType;
  final String details;
  final DateTime timestamp;
  final bool resolved;

  const EmergencyLog({
    required this.logId,
    required this.requestId,
    required this.userId,
    required this.emergencyType,
    required this.details,
    required this.timestamp,
    required this.resolved,
  });

  Map<String, dynamic> toMap() => {
        'logId': logId,
        'requestId': requestId,
        'userId': userId,
        'emergencyType': emergencyType.name,
        'details': details,
        'timestamp': timestamp.toIso8601String(),
        'resolved': resolved,
      };

  factory EmergencyLog.fromMap(Map<String, dynamic> map) => EmergencyLog(
        logId: map['logId'] ?? '',
        requestId: map['requestId'] ?? '',
        userId: map['userId'] ?? '',
        emergencyType: EmergencyType.values.firstWhere(
          (e) => e.name == map['emergencyType'],
          orElse: () => EmergencyType.other,
        ),
        details: map['details'] ?? '',
        timestamp: map['timestamp'] != null ? DateTime.parse(map['timestamp']) : DateTime.now(),
        resolved: map['resolved'] ?? false,
      );
}