import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';
import '../models/transport_request.dart';

class BookingService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String?> uploadCargoPhoto({required String uid, required File file}) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_cargo.jpg';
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
    File? cargoPhoto,
  }) async {
    final docRef = _firestore.collection('transport_requests').doc();
    String? photoUrl;

    if (cargoPhoto != null) {
      photoUrl = await uploadCargoPhoto(uid: customer.uid, file: cargoPhoto);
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
      cargoPhotoUrl: photoUrl,
      preferredTime: preferredTime,
      status: BookingStatus.pending,
      city: customer.city,
      createdAt: DateTime.now(),
    );

    await docRef.set(request.toMap());
    return docRef.id;
  }

  /// Streams pending requests in the city for online/approved drivers.
  Stream<List<TransportRequest>> watchPendingRequests(String city) {
    return _firestore
        .collection('transport_requests')
        .where('city', isEqualTo: city)
        .where('status', isEqualTo: BookingStatus.pending.name)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => TransportRequest.fromMap(doc.data()))
            .toList());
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

  /// Driver accepts a transport request.
  Future<void> acceptRequest({
    required String requestId,
    required AppUser driver,
  }) async {
    if (driver.driverDetails == null || !driver.driverDetails!.isVerified) {
      throw Exception('Driver must be verified to accept jobs.');
    }

    await _firestore.collection('transport_requests').doc(requestId).update({
      'status': BookingStatus.accepted.name,
      'assignedDriverId': driver.uid,
      'assignedDriverName': driver.fullName,
      'assignedDriverPhone': driver.phoneNumber,
      'assignedVehiclePlate': driver.driverDetails!.licensePlate,
    });
  }

  /// Update booking status (e.g., inTransit, completed, cancelled).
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