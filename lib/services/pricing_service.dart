import '../models/app_user.dart';

class PricingDetails {
  final double baseFare;
  final double distanceKm;
  final double distanceFee;
  final double weightFee;
  final double totalAmount;
  final double platformCommission;
  final double driverEarnings;

  const PricingDetails({
    required this.baseFare,
    required this.distanceKm,
    required this.distanceFee,
    required this.weightFee,
    required this.totalAmount,
    required this.platformCommission,
    required this.driverEarnings,
  });
}

class PricingService {
  /// Calculates trip cost based on vehicle category, distance, and weight.
  static PricingDetails calculatePrice({
    required VehicleCategory vehicleCategory,
    required double distanceKm,
    required double weightKg,
  }) {
    double baseFare = 150.0;
    double perKmRate = 12.0;
    double perKgRate = 0.5;

    switch (vehicleCategory) {
      case VehicleCategory.halfTonBakkie:
        baseFare = 130.0;
        perKmRate = 10.0;
        break;
      case VehicleCategory.oneTonBakkie:
        baseFare = 180.0;
        perKmRate = 14.0;
        break;
      case VehicleCategory.tipper:
        baseFare = 250.0;
        perKmRate = 20.0;
        break;
      case VehicleCategory.truck:
        baseFare = 400.0;
        perKmRate = 35.0;
        break;
    }

    final distanceFee = distanceKm * perKmRate;
    final weightFee = (weightKg > 100 ? (weightKg - 100) * perKgRate : 0.0);
    final totalAmount = baseFare + distanceFee + weightFee;

    // Platform commission: 15%
    final platformCommission = totalAmount * 0.15;
    final driverEarnings = totalAmount - platformCommission;

    return PricingDetails(
      baseFare: baseFare,
      distanceKm: distanceKm,
      distanceFee: distanceFee,
      weightFee: weightFee,
      totalAmount: totalAmount,
      platformCommission: platformCommission,
      driverEarnings: driverEarnings,
    );
  }
}