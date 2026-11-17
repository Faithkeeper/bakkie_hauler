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
  final String? cargoPhotoUrl;
  final String preferredTime;
  final BookingStatus status;
  final String city;
  final String? assignedDriverId;
  final String? assignedDriverName;
  final String? assignedDriverPhone;
  final String? assignedVehiclePlate;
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
    this.cargoPhotoUrl,
    required this.preferredTime,
    this.status = BookingStatus.pending,
    this.city = 'East London',
    this.assignedDriverId,
    this.assignedDriverName,
    this.assignedDriverPhone,
    this.assignedVehiclePlate,
    required this.createdAt,
  });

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
      'cargoPhotoUrl': cargoPhotoUrl,
      'preferredTime': preferredTime,
      'status': status.name,
      'city': city,
      'assignedDriverId': assignedDriverId,
      'assignedDriverName': assignedDriverName,
      'assignedDriverPhone': assignedDriverPhone,
      'assignedVehiclePlate': assignedVehiclePlate,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TransportRequest.fromMap(Map<String, dynamic> map) {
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
      cargoPhotoUrl: map['cargoPhotoUrl'],
      preferredTime: map['preferredTime'] ?? 'Immediate',
      status: BookingStatus.values.firstWhere(
        (e) => e.name == map['status'],
        orElse: () => BookingStatus.pending,
      ),
      city: map['city'] ?? 'East London',
      assignedDriverId: map['assignedDriverId'],
      assignedDriverName: map['assignedDriverName'],
      assignedDriverPhone: map['assignedDriverPhone'],
      assignedVehiclePlate: map['assignedVehiclePlate'],
      createdAt: map['createdAt'] != null
          ? DateTime.parse(map['createdAt'])
          : DateTime.now(),
    );
  }
}