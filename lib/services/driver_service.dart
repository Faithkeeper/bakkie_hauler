import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';

class DriverService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Uploads a compliance document or vehicle photo and returns its download URL.
  Future<String> uploadDriverFile({
    required String uid,
    required String folder, // e.g., 'id_doc', 'license', 'reg_disk', 'vehicle_photos'
    required File file,
  }) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
    final ref = _storage.ref().child('drivers/$uid/$folder/$fileName');
    final uploadTask = await ref.putFile(file);
    return await uploadTask.ref.getDownloadURL();
  }

  /// Submits complete driver & vehicle verification application for admin review.
  Future<void> submitDriverVerification({
    required String uid,
    required DriverDetails updatedDetails,
  }) async {
    final pendingDetails = DriverDetails(
      vehicleCategory: updatedDetails.vehicleCategory,
      vehicleMakeModel: updatedDetails.vehicleMakeModel,
      vehicleYear: updatedDetails.vehicleYear,
      licensePlate: updatedDetails.licensePlate,
      idNumber: updatedDetails.idNumber,
      driversLicenseNumber: updatedDetails.driversLicenseNumber,
      licenseCode: updatedDetails.licenseCode,
      maxPayloadKg: updatedDetails.maxPayloadKg,
      loadBedDimensions: updatedDetails.loadBedDimensions,
      hasCanopy: updatedDetails.hasCanopy,
      hasTowbar: updatedDetails.hasTowbar,
      idDocumentUrl: updatedDetails.idDocumentUrl,
      driversLicenseUrl: updatedDetails.driversLicenseUrl,
      vehicleRegistrationUrl: updatedDetails.vehicleRegistrationUrl,
      vehiclePhotoUrls: updatedDetails.vehiclePhotoUrls,
      verificationStatus: VerificationStatus.pending,
      rejectionReason: null,
      isOnline: false,
    );

    await _firestore.collection('users').doc(uid).update({
      'driverDetails': pendingDetails.toMap(),
    });
  }

  /// Toggles live availability for approved drivers.
  Future<void> setDriverAvailability({
    required String uid,
    required bool isOnline,
  }) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    final data = doc.data();
    if (!doc.exists || data == null) return;

    final user = AppUser.fromMap(data);
    if (user.driverDetails == null || !user.driverDetails!.isVerified) {
      throw Exception(
        'Driver must be approved by an administrator before going online.',
      );
    }

    await _firestore.collection('users').doc(uid).update({
      'driverDetails.isOnline': isOnline,
    });
  }

  /// Streams all drivers awaiting administrator approval.
  Stream<List<AppUser>> watchPendingDrivers() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: UserRole.driver.name)
        .where('driverDetails.verificationStatus',
            isEqualTo: VerificationStatus.pending.name)
        .snapshots()
        .map((snap) =>
            snap.docs.map((doc) => AppUser.fromMap(doc.data())).toList());
  }

  /// Administrator decision: approve or reject a driver application.
  Future<void> reviewDriverApplication({
    required String driverUid,
    required bool approve,
    String? rejectionReason,
  }) async {
    await _firestore.collection('users').doc(driverUid).update({
      'driverDetails.verificationStatus': approve
          ? VerificationStatus.approved.name
          : VerificationStatus.rejected.name,
      'driverDetails.rejectionReason': approve ? null : rejectionReason,
      if (!approve) 'driverDetails.isOnline': false,
    });
  }
}

final driverServiceProvider = Provider<DriverService>((ref) => DriverService());

final pendingDriversProvider = StreamProvider<List<AppUser>>((ref) {
  return ref.watch(driverServiceProvider).watchPendingDrivers();
});