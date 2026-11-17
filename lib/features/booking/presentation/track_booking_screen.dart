import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/transport_request.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';
import '../../../services/payment_service.dart';
import '../../trust/presentation/trust_widgets.dart';

enum _BookingPaymentOption { espees, cashOnDelivery }

class TrackBookingScreen extends ConsumerStatefulWidget {
  final String requestId;

  const TrackBookingScreen({super.key, required this.requestId});

  @override
  ConsumerState<TrackBookingScreen> createState() => _TrackBookingScreenState();
}

class _TrackBookingScreenState extends ConsumerState<TrackBookingScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  Timer? _locationTimer;
  bool _isProcessingPayment = false;

  // Approximate East London fallback coordinates for lookup
  static const LatLng _elCenter = LatLng(-32.9716, 27.9022);

  // Helper to convert East London address strings to realistic coordinates
  LatLng _coordsFromAddress(String address) {
    final lower = address.toLowerCase();
    if (lower.contains('cbd') ||
        lower.contains('oxford') ||
        lower.contains('city')) {
      return const LatLng(-32.9833, 27.8667);
    } else if (lower.contains('beacon bay') || lower.contains('mercer')) {
      return const LatLng(-32.9375, 27.9194);
    } else if (lower.contains('gonubie')) {
      return const LatLng(-32.9358, 28.0289);
    } else if (lower.contains('quigney') || lower.contains('beach')) {
      return const LatLng(-33.0075, 27.9225);
    } else if (lower.contains('ezenzeleni') || lower.contains('mdantsane')) {
      return const LatLng(-32.9167, 27.7167);
    }
    // Default spread offset based on string hash for unique deterministic testing
    final hashOffset = (address.hashCode % 50) * 0.001;
    return LatLng(
      _elCenter.latitude + hashOffset,
      _elCenter.longitude - hashOffset,
    );
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  void _startDriverLocationBroadcaster(String requestId) {
    _locationTimer?.cancel();
    _locationTimer = Timer.periodic(const Duration(seconds: 8), (timer) async {
      try {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) return;

        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) return;
        }

        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );

        await ref
            .read(bookingServiceProvider)
            .updateDriverLocation(
              requestId: requestId,
              lat: position.latitude,
              lng: position.longitude,
            );
      } catch (e) {
        // Silently retry on next tick
      }
    });
  }

  Future<void> _showPaymentOptions(
    BuildContext context,
    WidgetRef ref,
    TransportRequest request,
  ) async {
    final option = await showModalBottomSheet<_BookingPaymentOption>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Select Payment Method',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade800,
                ),
                onPressed: () =>
                    Navigator.pop(sheetContext, _BookingPaymentOption.espees),
                icon: const Icon(Icons.account_balance_wallet_rounded),
                label: const Text('Pay with Espees Merchant Gateway'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(
                  sheetContext,
                  _BookingPaymentOption.cashOnDelivery,
                ),
                icon: const Icon(Icons.money_rounded),
                label: const Text('Cash on Delivery (Pay Driver Directly)'),
              ),
            ],
          ),
        ),
      ),
    );

    if (option == null || !mounted || !context.mounted) return;
    setState(() => _isProcessingPayment = true);

    try {
      final paymentService = ref.read(paymentServiceProvider);
      String? paymentReference;
      if (option == _BookingPaymentOption.espees) {
        final transaction = await paymentService.initiateEspeesPayment(
          requestId: request.requestId,
          customerId: request.customerId,
          amount: request.totalAmount,
          platformCommission: request.platformCommission,
          driverEarnings: request.driverEarnings,
          narration: 'Bakkie Hauler Transport - ${request.cargoType}',
        );
        paymentReference = transaction.externalReference;
        final checkoutUrl = transaction.checkoutUrl;
        if (checkoutUrl == null) {
          throw StateError('Espees did not return a checkout URL.');
        }

        final checkoutUri = Uri.parse(checkoutUrl);
        final didLaunch = await launchUrl(
          checkoutUri,
          mode: LaunchMode.externalApplication,
        );
        if (!didLaunch) {
          throw StateError('Could not open the Espees checkout page.');
        }
      } else {
        await paymentService.recordCashTransaction(
          requestId: request.requestId,
          customerId: request.customerId,
          amount: request.totalAmount,
          platformCommission: request.platformCommission,
          driverEarnings: request.driverEarnings,
        );
      }

      if (!mounted || !context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            option == _BookingPaymentOption.espees
                ? 'Espees checkout opened. Payment Ref: ${paymentReference ?? "N/A"}'
                : 'Cash on Delivery selected. Cash payment recorded.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted || !context.mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Payment failed: $error')));
    } finally {
      if (mounted) setState(() => _isProcessingPayment = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final requestStream = ref
        .watch(bookingServiceProvider)
        .watchRequest(widget.requestId);
    final userAsync = ref.watch(currentUserProfileProvider);
    final currentUser = userAsync.when(
      data: (user) => user,
      loading: () => null,
      error: (error, stackTrace) => null,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Delivery Tracking'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            tooltip: 'Emergency SOS',
            icon: const Icon(Icons.sos_rounded, color: Colors.red),
            onPressed: currentUser == null
                ? null
                : () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => EmergencySosSheet(
                      requestId: widget.requestId,
                      userId: currentUser.uid,
                    ),
                  ),
          ),
        ],
      ),
      body: StreamBuilder<TransportRequest?>(
        stream: requestStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final request = snapshot.data;
          if (request == null) {
            return const Center(child: Text('Transport request not found.'));
          }

          final currentUser = userAsync.when(
            data: (user) => user,
            loading: () => null,
            error: (error, stackTrace) => null,
          );
          final isAssignedDriver = currentUser?.uid == request.assignedDriverId;
          final driverPosition =
              request.driverLatitude != null && request.driverLongitude != null
              ? LatLng(request.driverLatitude!, request.driverLongitude!)
              : null;

          if (isAssignedDriver &&
              (request.status == BookingStatus.accepted ||
                  request.status == BookingStatus.inTransit) &&
              _locationTimer == null) {
            _startDriverLocationBroadcaster(request.requestId);
          }

          final pickupLatLng = _coordsFromAddress(request.pickupLocation);
          final destLatLng = _coordsFromAddress(request.destinationLocation);

          // Calculate accurate distance in kilometers
          final distanceMeters = Geolocator.distanceBetween(
            pickupLatLng.latitude,
            pickupLatLng.longitude,
            destLatLng.latitude,
            destLatLng.longitude,
          );
          final distanceKm = (distanceMeters / 1000).toStringAsFixed(1);

          // Build markers
          final Set<Marker> markers = {
            Marker(
              markerId: const MarkerId('pickup'),
              position: pickupLatLng,
              infoWindow: InfoWindow(
                title: 'Pickup: ${request.pickupLocation}',
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueAzure,
              ),
            ),
            Marker(
              markerId: const MarkerId('destination'),
              position: destLatLng,
              infoWindow: InfoWindow(
                title: 'Destination: ${request.destinationLocation}',
              ),
              icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueRed,
              ),
            ),
            if (request.driverLatitude != null &&
                request.driverLongitude != null)
              Marker(
                markerId: const MarkerId('driver'),
                position: LatLng(
                  request.driverLatitude!,
                  request.driverLongitude!,
                ),
                infoWindow: InfoWindow(
                  title: 'Driver: ${request.assignedDriverName ?? "Bakkie"}',
                ),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange,
                ),
              ),
          };

          // Build route polyline connecting pickup to destination
          final Set<Polyline> polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              points: [pickupLatLng, destLatLng],
              color: AppTheme.darkSlate,
              width: 5,
            ),
          };

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: driverPosition ?? pickupLatLng,
                  zoom: 13.0,
                ),
                markers: markers,
                polylines: polylines,
                myLocationEnabled: true,
                myLocationButtonEnabled: true,
                zoomControlsEnabled: false,
                onMapCreated: (GoogleMapController controller) {
                  if (!_controller.isCompleted) {
                    _controller.complete(controller);
                  }
                },
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Chip(
                            label: Text(request.status.name.toUpperCase()),
                            backgroundColor: AppTheme.primaryAmber.withValues(
                              alpha: 0.2,
                            ),
                          ),
                          Text(
                            'Calculated Distance: ~$distanceKm km',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${request.pickupLocation} → ${request.destinationLocation}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Cargo: ${request.cargoType} (${request.weightKg}kg)',
                      ),
                      if (!request.isPaid) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.amber.shade400),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Total Fare:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'R ${request.totalAmount.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.darkSlate,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Includes R ${request.platformCommission.toStringAsFixed(2)} platform fee.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryAmber,
                                  foregroundColor: AppTheme.darkSlate,
                                ),
                                onPressed: _isProcessingPayment
                                    ? null
                                    : () => _showPaymentOptions(
                                        context,
                                        ref,
                                        request,
                                      ),
                                icon: const Icon(Icons.payment_rounded),
                                label: Text(
                                  _isProcessingPayment
                                      ? 'Processing...'
                                      : 'Proceed to Checkout / Payment',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (request.assignedDriverName != null) ...[
                        const Divider(height: 18),
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppTheme.darkSlate,
                              child: Icon(
                                Icons.local_shipping,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    request.assignedDriverName!,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Plate: ${request.assignedVehiclePlate ?? "N/A"} • ${request.assignedDriverPhone ?? ""}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (isAssignedDriver) ...[
                        const SizedBox(height: 14),
                        if (request.status == BookingStatus.accepted)
                          ElevatedButton(
                            onPressed: () => ref
                                .read(bookingServiceProvider)
                                .updateBookingStatus(
                                  requestId: request.requestId,
                                  newStatus: BookingStatus.inTransit,
                                ),
                            child: const Text(
                              'Start Transit (Goods Picked Up)',
                            ),
                          )
                        else if (request.status == BookingStatus.inTransit)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green.shade700,
                            ),
                            onPressed: () => ref
                                .read(bookingServiceProvider)
                                .updateBookingStatus(
                                  requestId: request.requestId,
                                  newStatus: BookingStatus.completed,
                                ),
                            child: const Text('Mark Delivery Completed'),
                          ),
                      ] else if (request.status == BookingStatus.pending) ...[
                        const SizedBox(height: 14),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                          onPressed: () => ref
                              .read(bookingServiceProvider)
                              .updateBookingStatus(
                                requestId: request.requestId,
                                newStatus: BookingStatus.cancelled,
                              ),
                          child: const Text('Cancel Request'),
                        ),
                      ],
                      if (request.status == BookingStatus.completed) ...[
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryAmber,
                            foregroundColor: AppTheme.darkSlate,
                          ),
                          onPressed: () => showDialog(
                            context: context,
                            builder: (_) => RateTripDialog(
                              requestId: request.requestId,
                              currentUserId: currentUser?.uid ?? '',
                              currentUserName: currentUser?.fullName ?? 'User',
                              targetUserId: isAssignedDriver
                                  ? request.customerId
                                  : (request.assignedDriverId ?? ''),
                            ),
                          ),
                          icon: const Icon(Icons.star_rate_rounded),
                          label: const Text('Rate Your Hauler Experience'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
