enum UserRole { customer, driver }

enum VehicleCategory { halfTonBakkie, oneTonBakkie, tipper, truck }

class DriverDetails {
  final VehicleCategory vehicleCategory;
  final String vehicleMakeModel;
  final String licensePlate;
  final String driversLicenseNumber;
  final bool isVerified;
  final bool isOnline;

  const DriverDetails({
    required this.vehicleCategory,
    required this.vehicleMakeModel,
    required this.licensePlate,
    required this.driversLicenseNumber,
    this.isVerified = false,
    this.isOnline = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'vehicleCategory': vehicleCategory.name,
      'vehicleMakeModel': vehicleMakeModel,
      'licensePlate': licensePlate,
      'driversLicenseNumber': driversLicenseNumber,
      'isVerified': isVerified,
      'isOnline': isOnline,
    };
  }

  factory DriverDetails.fromMap(Map<String, dynamic> map) {
    return DriverDetails(
      vehicleCategory: VehicleCategory.values.firstWhere(
        (e) => e.name == map['vehicleCategory'],
        orElse: () => VehicleCategory.oneTonBakkie,
      ),
      vehicleMakeModel: map['vehicleMakeModel'] ?? '',
      licensePlate: map['licensePlate'] ?? '',
      driversLicenseNumber: map['driversLicenseNumber'] ?? '',
      isVerified: map['isVerified'] ?? false,
      isOnline: map['isOnline'] ?? false,
    );
  }
}

class AppUser {
  final String uid;
  final String fullName;
  final String email;
  final String phoneNumber;
  final UserRole role;
  final String city;
  final DriverDetails? driverDetails;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    this.city = 'East London',
    this.driverDetails,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'fullName': fullName,
      'email': email,
      'phoneNumber': phoneNumber,
      'role': role.name,
      'city': city,
      if (driverDetails != null) 'driverDetails': driverDetails!.toMap(),
    };
  }

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      uid: map['uid'] ?? '',
      fullName: map['fullName'] ?? '',
      email: map['email'] ?? '',
      phoneNumber: map['phoneNumber'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => UserRole.customer,
      ),
      city: map['city'] ?? 'East London',
      driverDetails: map['driverDetails'] != null
          ? DriverDetails.fromMap(Map<String, dynamic>.from(map['driverDetails']))
          : null,
    );
  }
}