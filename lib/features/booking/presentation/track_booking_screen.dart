import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/transport_request.dart';
import '../../../services/booking_service.dart';

class TrackBookingScreen extends ConsumerWidget {
  final String requestId;

  const TrackBookingScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestStream = ref.watch(bookingServiceProvider).watchRequest(requestId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Track Transport Request'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/customer-home'),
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

          return Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _getStatusColor(request.status),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Icon(_getStatusIcon(request.status), size: 48, color: Colors.white),
                      const SizedBox(height: 12),
                      Text(
                        _getStatusTitle(request.status),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getStatusSubtitle(request.status),
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text('Route Details', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.trip_origin_rounded, color: AppTheme.darkSlate),
                  title: const Text('Pickup'),
                  subtitle: Text(request.pickupLocation),
                ),
                ListTile(
                  leading: const Icon(Icons.location_on_rounded, color: Colors.red),
                  title: const Text('Destination'),
                  subtitle: Text(request.destinationLocation),
                ),
                const Divider(height: 32),
                const Text('Cargo Information', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Type: ${request.cargoType}'),
                Text('Weight: ${request.weightKg} kg'),
                Text('Dimensions: ${request.dimensions}'),
                if (request.assignedDriverName != null) ...[
                  const Divider(height: 32),
                  const Text('Assigned Bakkie Driver', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Driver: ${request.assignedDriverName}'),
                  Text('Phone: ${request.assignedDriverPhone}'),
                  Text('Vehicle Plate: ${request.assignedVehiclePlate}'),
                ],
                if (request.status == BookingStatus.pending) ...[
                  const Spacer(),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    onPressed: () async {
                      try {
                        await ref
                            .read(bookingServiceProvider)
                            .updateBookingStatus(
                              requestId: request.requestId,
                              newStatus: BookingStatus.cancelled,
                            );
                      } catch (error) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to cancel request: $error'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.cancel_outlined),
                    label: const Text('Cancel Request'),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Color _getStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return Colors.amber.shade800;
      case BookingStatus.accepted:
        return Colors.blue.shade700;
      case BookingStatus.inTransit:
        return Colors.deepPurple;
      case BookingStatus.completed:
        return Colors.green.shade700;
      case BookingStatus.cancelled:
        return Colors.red.shade700;
    }
  }

  IconData _getStatusIcon(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return Icons.hourglass_top_rounded;
      case BookingStatus.accepted:
        return Icons.thumb_up_rounded;
      case BookingStatus.inTransit:
        return Icons.local_shipping_rounded;
      case BookingStatus.completed:
        return Icons.check_circle_rounded;
      case BookingStatus.cancelled:
        return Icons.cancel_rounded;
    }
  }

  String _getStatusTitle(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return 'Searching for Bakkie Driver...';
      case BookingStatus.accepted:
        return 'Driver Accepted Job!';
      case BookingStatus.inTransit:
        return 'Cargo In Transit';
      case BookingStatus.completed:
        return 'Delivery Completed';
      case BookingStatus.cancelled:
        return 'Booking Cancelled';
    }
  }

  String _getStatusSubtitle(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending:
        return 'Notifying available verified bakkies in East London.';
      case BookingStatus.accepted:
        return 'Your driver is heading to the pickup location.';
      case BookingStatus.inTransit:
        return 'Your goods are on their way to the destination.';
      case BookingStatus.completed:
        return 'Transport finished successfully.';
      case BookingStatus.cancelled:
        return 'This transport request was cancelled.';
    }
  }
}