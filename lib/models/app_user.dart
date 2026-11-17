enum UserRole { customer, driver }

enum VehicleCategory { halfTonBakkie, oneTonBakkie, tipper, truck }

enum VerificationStatus { incomplete, pending, approved, rejected }

class DriverDetails {
  final VehicleCategory vehicleCategory;
  final String vehicleMakeModel;
  final int vehicleYear;
  final String licensePlate;
  final String idNumber;
  final String driversLicenseNumber;
  final String licenseCode; // e.g., B, EB, C1, EC
  final int maxPayloadKg;
  final String loadBedDimensions; // e.g., "2.2m x 1.5m"
  final bool hasCanopy;
  final bool hasTowbar;
  final String? idDocumentUrl;
  final String? driversLicenseUrl;
  final String? vehicleRegistrationUrl;
  final List<String> vehiclePhotoUrls;
  final VerificationStatus verificationStatus;
  final String? rejectionReason;
  final bool isOnline;

  const DriverDetails({
    required this.vehicleCategory,
    required this.vehicleMakeModel,
    this.vehicleYear = 2020,
    required this.licensePlate,
    this.idNumber = '',
    required this.driversLicenseNumber,
    this.licenseCode = 'B',
    this.maxPayloadKg = 1000,
    this.loadBedDimensions = '',
    this.hasCanopy = false,
    this.hasTowbar = false,
    this.idDocumentUrl,
    this.driversLicenseUrl,
    this.vehicleRegistrationUrl,
    this.vehiclePhotoUrls = const [],
    this.verificationStatus = VerificationStatus.incomplete,
    this.rejectionReason,
    this.isOnline = false,
  });

  bool get isVerified => verificationStatus == VerificationStatus.approved;

  Map<String, dynamic> toMap() {
    return {
      'vehicleCategory': vehicleCategory.name,
      'vehicleMakeModel': vehicleMakeModel,
      'vehicleYear': vehicleYear,
      'licensePlate': licensePlate,
      'idNumber': idNumber,
      'driversLicenseNumber': driversLicenseNumber,
      'licenseCode': licenseCode,
      'maxPayloadKg': maxPayloadKg,
      'loadBedDimensions': loadBedDimensions,
      'hasCanopy': hasCanopy,
      'hasTowbar': hasTowbar,
      'idDocumentUrl': idDocumentUrl,
      'driversLicenseUrl': driversLicenseUrl,
      'vehicleRegistrationUrl': vehicleRegistrationUrl,
      'vehiclePhotoUrls': vehiclePhotoUrls,
      'verificationStatus': verificationStatus.name,
      'rejectionReason': rejectionReason,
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
      vehicleYear: map['vehicleYear'] ?? 2020,
      licensePlate: map['licensePlate'] ?? '',
      idNumber: map['idNumber'] ?? '',
      driversLicenseNumber: map['driversLicenseNumber'] ?? '',
      licenseCode: map['licenseCode'] ?? 'B',
      maxPayloadKg: map['maxPayloadKg'] ?? 1000,
      loadBedDimensions: map['loadBedDimensions'] ?? '',
      hasCanopy: map['hasCanopy'] ?? false,
      hasTowbar: map['hasTowbar'] ?? false,
      idDocumentUrl: map['idDocumentUrl'],
      driversLicenseUrl: map['driversLicenseUrl'],
      vehicleRegistrationUrl: map['vehicleRegistrationUrl'],
      vehiclePhotoUrls: List<String>.from(map['vehiclePhotoUrls'] ?? []),
      verificationStatus: VerificationStatus.values.firstWhere(
        (e) => e.name == map['verificationStatus'],
        orElse: () => (map['isVerified'] == true)
            ? VerificationStatus.approved
            : VerificationStatus.incomplete,
      ),
      rejectionReason: map['rejectionReason'],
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
  final bool isAdmin;
  final String city;
  final DriverDetails? driverDetails;

  const AppUser({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.role,
    this.isAdmin = false,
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
      'isAdmin': isAdmin,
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
      isAdmin: map['isAdmin'] ?? false,
      city: map['city'] ?? 'East London',
      driverDetails: map['driverDetails'] != null
          ? DriverDetails.fromMap(
              Map<String, dynamic>.from(map['driverDetails']))
          : null,
    );
  }
}