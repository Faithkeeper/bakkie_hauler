import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/trust_models.dart';

class TrustService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> submitReview({
    required String requestId,
    required String authorId,
    required String authorName,
    required String targetUserId,
    required double rating,
    required String comment,
  }) async {
    final existing = await _firestore
        .collection('reviews')
        .where('requestId', isEqualTo: requestId)
        .where('authorId', isEqualTo: authorId)
        .get();

    if (existing.docs.isNotEmpty) {
      throw Exception('You have already submitted a review for this trip.');
    }

    final docRef = _firestore.collection('reviews').doc();
    final review = ReviewRecord(
      reviewId: docRef.id,
      requestId: requestId,
      authorId: authorId,
      authorName: authorName,
      targetUserId: targetUserId,
      rating: rating,
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );
    await docRef.set(review.toMap());
  }

  Future<void> submitDispute({
    required String requestId,
    required String reporterId,
    required ComplaintCategory category,
    required String description,
  }) async {
    final docRef = _firestore.collection('disputes').doc();
    final dispute = DisputeRecord(
      disputeId: docRef.id,
      requestId: requestId,
      reporterId: reporterId,
      category: category,
      description: description.trim(),
      status: DisputeStatus.open,
      createdAt: DateTime.now(),
    );
    await docRef.set(dispute.toMap());
  }

  Future<void> logEmergency({
    required String requestId,
    required String userId,
    required EmergencyType emergencyType,
    required String details,
  }) async {
    Position? position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } on Exception catch (error) {
      debugPrint('Could not capture emergency location: $error');
    }

    final docRef = _firestore.collection('emergencies').doc();
    final log = EmergencyLog(
      logId: docRef.id,
      requestId: requestId,
      userId: userId,
      emergencyType: emergencyType,
      details: details.trim(),
      timestamp: DateTime.now(),
      resolved: false,
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
    await docRef.set(log.toMap());
  }

  /// Admin driver account management (suspend or activate driver)
  Future<void> setDriverAccountStatus({
    required String driverUid,
    required bool suspend,
    String? reason,
  }) async {
    await _firestore.collection('users').doc(driverUid).update({
      'driverDetails.verificationStatus': suspend ? 'rejected' : 'approved',
      'driverDetails.rejectionReason':
          reason ?? (suspend ? 'Account suspended by admin.' : null),
      'driverDetails.isOnline': false,
    });
  }

  Stream<List<DisputeRecord>> watchOpenDisputes() {
    return _firestore
        .collection('disputes')
        .where('status', isEqualTo: DisputeStatus.open.name)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => DisputeRecord.fromMap(d.data())).toList(),
        );
  }

  Stream<List<EmergencyLog>> watchActiveEmergencies() {
    return _firestore
        .collection('emergencies')
        .where('resolved', isEqualTo: false)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => EmergencyLog.fromMap(d.data())).toList(),
        );
  }
}

final trustServiceProvider = Provider<TrustService>((ref) => TrustService());
