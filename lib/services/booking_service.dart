import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../models/transport_request.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadCargoPhoto({
    required String uid,
    required File file,
    required int index,
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_cargo_$index.jpg';
    final ref = _storage.ref().child('bookings/$uid/$fileName');
    final task = await ref.putFile(file);
    return await task.ref.getDownloadURL();
  }

  Future<String> createRequest({
    required AppUser customer,
    required String pickup,
    required String destination,
    required String cargoType,
    required double weightKg,
    required String dimensions,
    required String preferredTime,
    DateTime? scheduledDateTime,
    List<File> cargoPhotos = const [],
  }) async {
    final docRef = _firestore.collection('transport_requests').doc();
    final photoUrls = <String>[];

    for (var i = 0; i < cargoPhotos.length; i++) {
      final url = await uploadCargoPhoto(
        uid: customer.uid,
        file: cargoPhotos[i],
        index: i,
      );
      photoUrls.add(url);
    }

    final request = TransportRequest(
      requestId: docRef.id,
      customerId: customer.uid,
      customerName: customer.fullName,
      customerPhone: customer.phoneNumber,
      pickupLocation: pickup.trim(),
      destinationLocation: destination.trim(),
      cargoType: cargoType,
      weightKg: weightKg,
      dimensions: dimensions.trim(),
      cargoPhotoUrls: photoUrls,
      preferredTime: preferredTime,
      scheduledDateTime: scheduledDateTime,
      status: BookingStatus.pending,
      city: customer.city,
      createdAt: DateTime.now(),
    );

    await docRef.set(request.toMap());
    return docRef.id;
  }

  /// Streams matching pending requests filtered by city, driver payload capacity, and non-declined status.
  Stream<List<TransportRequest>> watchMatchingRequestsForDriver(AppUser driver) {
    final maxPayload = driver.driverDetails?.maxPayloadKg ?? 0;

    return _firestore
        .collection('transport_requests')
        .where('city', isEqualTo: driver.city)
        .where('status', isEqualTo: BookingStatus.pending.name)
        .snapshots()
        .map((snap) {
      final matching = snap.docs
          .map((doc) => TransportRequest.fromMap(doc.data()))
          .where((req) =>
              !req.declinedByDriverIds.contains(driver.uid) &&
              req.weightKg <= maxPayload)
          .toList();

      matching.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return matching;
    });
  }

  /// Streams requests created by a specific customer.
  Stream<List<TransportRequest>> watchCustomerRequests(String customerId) {
    return _firestore
        .collection('transport_requests')
        .where('customerId', isEqualTo: customerId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => TransportRequest.fromMap(doc.data()))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Streams active/recent requests assigned to a driver.
  Stream<List<TransportRequest>> watchDriverAssignedRequests(String driverId) {
    return _firestore
        .collection('transport_requests')
        .where('assignedDriverId', isEqualTo: driverId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => TransportRequest.fromMap(doc.data()))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  /// Streams a single booking request for live tracking.
  Stream<TransportRequest?> watchRequest(String requestId) {
    return _firestore
        .collection('transport_requests')
        .doc(requestId)
        .snapshots()
        .map((doc) => doc.exists && doc.data() != null
            ? TransportRequest.fromMap(doc.data()!)
            : null);
  }

  /// Updates live driver coordinates during an active job.
  Future<void> updateDriverLocation({
    required String requestId,
    required double lat,
    required double lng,
  }) async {
    await _firestore.collection('transport_requests').doc(requestId).update({
      'driverLatitude': lat,
      'driverLongitude': lng,
    });
  }

  /// Atomically accepts a pending transport request using a Firestore transaction.
  Future<void> acceptRequest({
    required String requestId,
    required AppUser driver,
  }) async {
    if (driver.driverDetails == null || !driver.driverDetails!.isVerified) {
      throw Exception('Driver must be verified to accept jobs.');
    }

    final docRef = _firestore.collection('transport_requests').doc(requestId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw Exception('Transport request no longer exists.');
      }

      final currentStatus = snapshot.data()!['status'] as String?;
      if (currentStatus != BookingStatus.pending.name) {
        throw Exception('This request has already been claimed or cancelled.');
      }

      final weightKg = (snapshot.data()!['weightKg'] ?? 0).toDouble();
      if (weightKg > driver.driverDetails!.maxPayloadKg) {
        throw Exception('Cargo weight exceeds your vehicle payload capacity.');
      }

      transaction.update(docRef, {
        'status': BookingStatus.accepted.name,
        'assignedDriverId': driver.uid,
        'assignedDriverName': driver.fullName,
        'assignedDriverPhone': driver.phoneNumber,
        'assignedVehiclePlate': driver.driverDetails!.licensePlate,
      });
    });
  }

  /// Declines a request for the current driver without cancelling it for other drivers.
  Future<void> declineRequest({
    required String requestId,
    required String driverUid,
  }) async {
    await _firestore.collection('transport_requests').doc(requestId).update({
      'declinedByDriverIds': FieldValue.arrayUnion([driverUid]),
    });
  }

  /// Updates status for valid lifecycle transitions.
  Future<void> updateBookingStatus({
    required String requestId,
    required BookingStatus newStatus,
  }) async {
    await _firestore.collection('transport_requests').doc(requestId).update({
      'status': newStatus.name,
    });
  }
}

final bookingServiceProvider = Provider<BookingService>((ref) => BookingService());