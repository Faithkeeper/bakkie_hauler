import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/transport_request.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';

class TrackBookingScreen extends ConsumerStatefulWidget {
  final String requestId;

  const TrackBookingScreen({super.key, required this.requestId});

  @override
  ConsumerState<TrackBookingScreen> createState() => _TrackBookingScreenState();
}

class _TrackBookingScreenState extends ConsumerState<TrackBookingScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  Timer? _locationTimer;

  // Default initial camera centered on East London
  static const LatLng _eastLondonDefault = LatLng(-32.9716, 27.9022);

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _locationTimer?.cancel();
    super.dispose();
  }

  void _startDriverLocationBroadcaster(String requestId) {
    _locationTimer?.cancel();
    // Periodically update driver GPS coordinates while active
    _locationTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      try {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) return;

        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) return;
        }

        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );

        await ref.read(bookingServiceProvider).updateDriverLocation(
              requestId: requestId,
              lat: position.latitude,
              lng: position.longitude,
            );
      } catch (e) {
        // Handle location errors silently during background ping
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final requestStream =
        ref.watch(bookingServiceProvider).watchRequest(widget.requestId);
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Live Delivery Tracking'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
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

          // Start driver broadcasting if driver is viewing active job
          if (isAssignedDriver &&
              (request.status == BookingStatus.accepted ||
                  request.status == BookingStatus.inTransit) &&
              _locationTimer == null) {
            _startDriverLocationBroadcaster(request.requestId);
          }

          // Build markers
          final Set<Marker> markers = {
            Marker(
              markerId: const MarkerId('pickup'),
              position: const LatLng(-32.9716, 27.9022), // Mock geocoded pin for EL
              infoWindow: InfoWindow(title: 'Pickup: ${request.pickupLocation}'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
            ),
            Marker(
              markerId: const MarkerId('destination'),
              position: const LatLng(-32.9900, 27.9200),
              infoWindow: InfoWindow(title: 'Destination: ${request.destinationLocation}'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            ),
            if (request.driverLatitude != null && request.driverLongitude != null)
              Marker(
                markerId: const MarkerId('driver'),
                position: LatLng(request.driverLatitude!, request.driverLongitude!),
                infoWindow: InfoWindow(title: 'Driver: ${request.assignedDriverName ?? "Bakkie"}'),
                icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
              ),
          };

          return Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(
                  target: request.driverLatitude != null
                      ? LatLng(request.driverLatitude!, request.driverLongitude!)
                      : _eastLondonDefault,
                  zoom: 13.5,
                ),
                markers: markers,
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
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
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
                            backgroundColor: AppTheme.primaryAmber.withValues(alpha: 0.2),
                          ),
                          Text(
                            'Est. Distance: ~7.5 km',
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${request.pickupLocation} → ${request.destinationLocation}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Text('Cargo: ${request.cargoType} (${request.weightKg}kg)'),
                      if (request.assignedDriverName != null) ...[
                        const Divider(height: 20),
                        Row(
                          children: [
                            const CircleAvatar(
                              backgroundColor: AppTheme.darkSlate,
                              child: Icon(Icons.local_shipping, color: Colors.white),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    request.assignedDriverName!,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    'Vehicle Plate: ${request.assignedVehiclePlate ?? "N/A"} • ${request.assignedDriverPhone ?? ""}',
                                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (isAssignedDriver) ...[
                        const SizedBox(height: 16),
                        if (request.status == BookingStatus.accepted)
                          ElevatedButton(
                            onPressed: () => ref
                                .read(bookingServiceProvider)
                                .updateBookingStatus(
                                  requestId: request.requestId,
                                  newStatus: BookingStatus.inTransit,
                                ),
                            child: const Text('Start Transit (Goods Picked Up)'),
                          )
                        else if (request.status == BookingStatus.inTransit)
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.green.shade700),
                            onPressed: () => ref
                                .read(bookingServiceProvider)
                                .updateBookingStatus(
                                  requestId: request.requestId,
                                  newStatus: BookingStatus.completed,
                                ),
                            child: const Text('Mark Delivery Completed'),
                          ),
                      ] else if (request.status == BookingStatus.pending) ...[
                        const SizedBox(height: 16),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                          onPressed: () => ref
                              .read(bookingServiceProvider)
                              .updateBookingStatus(
                                requestId: request.requestId,
                                newStatus: BookingStatus.cancelled,
                              ),
                          child: const Text('Cancel Request'),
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