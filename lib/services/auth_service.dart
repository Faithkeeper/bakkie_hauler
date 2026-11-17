import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/app_user.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<AppUser?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    if (!doc.exists || doc.data() == null) return null;
    return AppUser.fromMap(doc.data()!);
  }

  Stream<AppUser?> watchUserProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return AppUser.fromMap(doc.data()!);
    });
  }

  Future<AppUser> registerCustomer({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    String city = 'East London',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final newUser = AppUser(
      uid: credential.user!.uid,
      fullName: fullName.trim(),
      email: email.trim(),
      phoneNumber: phoneNumber.trim(),
      role: UserRole.customer,
      city: city,
    );

    await _firestore
        .collection('users')
        .doc(newUser.uid)
        .set(newUser.toMap());

    return newUser;
  }

  Future<AppUser> registerDriver({
    required String fullName,
    required String email,
    required String phoneNumber,
    required String password,
    required VehicleCategory vehicleCategory,
    required String vehicleMakeModel,
    required String licensePlate,
    required String driversLicenseNumber,
    String city = 'East London',
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final newDriver = AppUser(
      uid: credential.user!.uid,
      fullName: fullName.trim(),
      email: email.trim(),
      phoneNumber: phoneNumber.trim(),
      role: UserRole.driver,
      city: city,
      driverDetails: DriverDetails(
        vehicleCategory: vehicleCategory,
        vehicleMakeModel: vehicleMakeModel.trim(),
        licensePlate: licensePlate.trim().toUpperCase(),
        driversLicenseNumber: driversLicenseNumber.trim().toUpperCase(),
      ),
    );

    await _firestore
        .collection('users')
        .doc(newDriver.uid)
        .set(newDriver.toMap());

    return newDriver;
  }

  Future<AppUser?> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return getUserProfile(credential.user!.uid);
  }

  Future<void> sendPasswordReset(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<void> updateProfile({
    required String uid,
    required String fullName,
    required String phoneNumber,
    required String city,
    DriverDetails? driverDetails,
  }) async {
    final updates = <String, dynamic>{
      'fullName': fullName.trim(),
      'phoneNumber': phoneNumber.trim(),
      'city': city.trim(),
    };
    if (driverDetails != null) {
      updates['driverDetails'] = driverDetails.toMap();
    }
    await _firestore.collection('users').doc(uid).update(updates);
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserProfileProvider = StreamProvider<AppUser?>((ref) {
  final authState = ref.watch(authStateProvider);

  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      return ref.watch(authServiceProvider).watchUserProfile(user.uid);
    },
    loading: () => const Stream.empty(),
    error: (error, stackTrace) => Stream.value(null),
  );
});