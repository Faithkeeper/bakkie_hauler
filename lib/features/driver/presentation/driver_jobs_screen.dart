import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/transport_request.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';

class DriverJobsScreen extends ConsumerWidget {
  const DriverJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Available Delivery Jobs')),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (user) {
          if (user == null || user.driverDetails == null) {
            return const Center(child: Text('Driver profile not found.'));
          }

          final driver = user.driverDetails!;
          if (!driver.isVerified || !driver.isOnline) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  driver.isVerified
                      ? 'You are currently Offline. Toggle your availability online from your driver dashboard to view jobs.'
                      : 'Your account is pending administrator verification. You can accept jobs once approved.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            );
          }

          final requestsStream = ref
              .watch(bookingServiceProvider)
              .watchPendingRequests(user.city);

          return StreamBuilder<List<TransportRequest>>(
            stream: requestsStream,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final requests = snapshot.data ?? [];

              if (requests.isEmpty) {
                return const Center(
                  child: Text(
                    'No pending transport requests in East London right now.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: requests.length,
                separatorBuilder: (_, __) => const SizedBox(height: 16),
                itemBuilder: (context, index) {
                  final req = requests[index];

                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Chip(
                                label: Text(req.cargoType),
                                backgroundColor: AppTheme.primaryAmber.withValues(alpha: 0.2),
                              ),
                              Text(
                                '${req.weightKg} kg',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.trip_origin_rounded, color: AppTheme.darkSlate),
                            title: Text('Pickup: ${req.pickupLocation}'),
                          ),
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.location_on_rounded, color: Colors.red),
                            title: Text('Drop-off: ${req.destinationLocation}'),
                          ),
                          if (req.cargoPhotoUrl != null) ...[
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                req.cargoPhotoUrl!,
                                height: 120,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                              ),
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(bookingServiceProvider)
                                      .acceptRequest(
                                        requestId: req.requestId,
                                        driver: user,
                                      );
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Job accepted successfully!'),
                                    ),
                                  );
                                } catch (e) {
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Failed to accept job: $e')),
                                  );
                                }
                              },
                              icon: const Icon(Icons.check_circle_rounded),
                              label: const Text('Accept Transport Request'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}