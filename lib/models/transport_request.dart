enum BookingStatus { pending, accepted, inTransit, completed, cancelled }

class TransportRequest {
  final String requestId;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String pickupLocation;
  final String destinationLocation;
  final String cargoType;
  final double weightKg;
  final String dimensions;
  final List<String> cargoPhotoUrls;
  final String preferredTime;
  final DateTime? scheduledDateTime;
  final BookingStatus status;
  final String city;
  final List<String> declinedByDriverIds;
  final String? assignedDriverId;
  final String? assignedDriverName;
  final String? assignedDriverPhone;
  final String? assignedVehiclePlate;
  final double? driverLatitude;
  final double? driverLongitude;
  final double totalAmount;
  final double platformCommission;
  final double driverEarnings;
  final bool isPaid;
  final DateTime createdAt;

  const TransportRequest({
    required this.requestId,
    required this.customerId,
    required this.customerName,
    required this.customerPhone,
    required this.pickupLocation,
    required this.destinationLocation,
    required this.cargoType,
    required this.weightKg,
    required this.dimensions,
    this.cargoPhotoUrls = const [],
    required this.preferredTime,
    this.scheduledDateTime,
    this.status = BookingStatus.pending,
    this.city = 'East London',
    this.declinedByDriverIds = const [],
    this.assignedDriverId,
    this.assignedDriverName,
    this.assignedDriverPhone,
    this.assignedVehiclePlate,
    this.driverLatitude,
    this.driverLongitude,
    this.totalAmount = 200.0,
    this.platformCommission = 30.0,
    this.driverEarnings = 170.0,
    this.isPaid = false,
    required this.createdAt,
  });

  String? get primaryPhotoUrl =>
      cargoPhotoUrls.isNotEmpty ? cargoPhotoUrls.first : null;

  Map<String, dynamic> toMap() {
    return {
      'requestId': requestId,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'pickupLocation': pickupLocation,
      'destinationLocation': destinationLocation,
      'cargoType': cargoType,
      'weightKg': weightKg,
      'dimensions': dimensions,
      'cargoPhotoUrls': cargoPhotoUrls,
      'preferredTime': preferredTime,
      'scheduledDateTime': scheduledDateTime?.toIso8601String(),
      'status': status.name,
      'city': city,
      'declinedByDriverIds': declinedByDriverIds,
      'assignedDriverId': assignedDriverId,
      'assignedDriverName': assignedDriverName,
      'assignedDriverPhone': assignedDriverPhone,
      'assignedVehiclePlate': assignedVehiclePlate,
      'driverLatitude': driverLatitude,
      'driverLongitude': driverLongitude,
      'totalAmount': totalAmount,
      'platformCommission': platformCommission,
      'driverEarnings': driverEarnings,
      'isPaid': isPaid,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TransportRequest.fromMap(Map<String, dynamic> map) {
    final legacyPhoto = map['cargoPhotoUrl'] as String?;
    final listPhotos = List<String>.from(map['cargoPhotoUrls'] ?? []);
    if (listPhotos.isEmpty && legacyPhoto != null && legacyPhoto.isNotEmpty) {
      listPhotos.add(legacyPhoto);
    }

    return TransportRequest(
      requestId: map['requestId'] ?? '',
      customerId: map['customerId'] ?? '',
      customerName: map['customerName'] ?? '',
      customerPhone: map['customerPhone'] ?? '',
      pickupLocation: map['pickupLocation'] ?? '',
      destinationLocation: map['destinationLocation'] ?? '',
      cargoType: map['cargoType'] ?? '',
      weightKg: (map['weightKg'] ?? 100.0).toDouble(),
      dimensions: map['dimensions'] ?? '',
      cargoPhotoUrls: listPhotos,
      preferredTime: map['preferredTime'] ?? 'Immediate',
      scheduledDateTime: map['scheduledDateTime'] != null
          ? DateTime.tryParse(map['scheduledDateTime'])
          : null,
      status: BookingStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => BookingStatus.pending,
      ),
      city: map['city'] ?? 'East London',
      declinedByDriverIds: List<String>.from(map['declinedByDriverIds'] ?? []),
      assignedDriverId: map['assignedDriverId'],
      assignedDriverName: map['assignedDriverName'],
      assignedDriverPhone: map['assignedDriverPhone'],
      assignedVehiclePlate: map['assignedVehiclePlate'],
      driverLatitude: map['driverLatitude'] != null
          ? (map['driverLatitude'] as num).toDouble()
          : null,
      driverLongitude: map['driverLongitude'] != null
          ? (map['driverLongitude'] as num).toDouble()
          : null,
      totalAmount: ((map['totalAmount'] ?? 200.0) as num).toDouble(),
      platformCommission:
          ((map['platformCommission'] ?? 30.0) as num).toDouble(),
      driverEarnings: ((map['driverEarnings'] ?? 170.0) as num).toDouble(),
      isPaid: map['isPaid'] ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }
}