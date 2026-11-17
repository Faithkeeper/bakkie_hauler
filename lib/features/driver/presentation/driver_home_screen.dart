import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../models/app_user.dart';
import '../../../models/transport_request.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';
import '../../../services/driver_service.dart';
import '../../../services/payment_service.dart';

class DriverHomeScreen extends ConsumerWidget {
  const DriverHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Driver Portal'),
        actions: [
          userAsync.maybeWhen(
            data: (user) => (user?.isAdmin == true)
                ? IconButton(
                    tooltip: 'Admin Approvals',
                    icon: const Icon(Icons.admin_panel_settings_rounded),
                    onPressed: () => context.push('/admin-approvals'),
                  )
                : const SizedBox.shrink(),
            orElse: () => const SizedBox.shrink(),
          ),
          IconButton(
            tooltip: 'Profile & Vehicle',
            icon: const Icon(Icons.person_outline_rounded),
            onPressed: () => context.push('/profile'),
          ),
        ],
      ),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('No active session.'));
          }
          final driver = user.driverDetails;
          final status =
              driver?.verificationStatus ?? VerificationStatus.incomplete;
          final isOnline = driver?.isOnline ?? false;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Welcome, ${user.fullName}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.darkSlate,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${driver?.vehicleMakeModel ?? 'Vehicle'} • ${driver?.licensePlate ?? ''} (${driver?.maxPayloadKg ?? 0}kg max)',
                  style: TextStyle(fontSize: 15, color: Colors.grey[700]),
                ),
                const SizedBox(height: 20),

                if (status == VerificationStatus.approved) ...[
                  StreamBuilder<double>(
                    stream: ref
                        .watch(paymentServiceProvider)
                        .watchDriverTotalEarnings(user.uid),
                    builder: (context, earningsSnap) {
                      if (earningsSnap.hasError) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Text(
                            'Unable to load earnings: ${earningsSnap.error}',
                          ),
                        );
                      }

                      final earnings = earningsSnap.data ?? 0.0;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.green.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.green.shade300),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Total Driver Earnings',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Completed Jobs Payout (85%)',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'R ${earnings.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isOnline
                            ? [
                                Colors.green.shade900.withValues(alpha: 0.4),
                                AppTheme.surfaceDark,
                              ]
                            : [AppTheme.surfaceDark, AppTheme.darkSlate],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isOnline
                            ? AppTheme.successGreen.withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isOnline ? 'ONLINE & READY' : 'OFFLINE',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.2,
                                      color: isOnline
                                          ? AppTheme.successGreen
                                          : Colors.white54,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isOnline
                                        ? 'Accepting East London Hauls'
                                        : 'Go online to receive jobs',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch(
                              value: isOnline,
                              activeThumbColor: AppTheme.primaryAmber,
                              onChanged: (val) async {
                                await ref
                                    .read(driverServiceProvider)
                                    .setDriverAvailability(
                                      uid: user.uid,
                                      isOnline: val,
                                    );
                              },
                            ),
                          ],
                        ),
                        if (isOnline) ...[
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.primaryAmber,
                                foregroundColor: AppTheme.darkSlate,
                              ),
                              onPressed: () => context.push('/driver-jobs'),
                              icon: const Icon(Icons.bolt_rounded),
                              label: const Text('Browse Live Delivery Jobs'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'My Accepted Jobs',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkSlate,
                    ),
                  ),
                  const SizedBox(height: 10),
                  StreamBuilder<List<TransportRequest>>(
                    stream: ref
                        .watch(bookingServiceProvider)
                        .watchDriverAssignedRequests(user.uid),
                    builder: (context, snapshot) {
                      final jobs = snapshot.data ?? [];
                      if (jobs.isEmpty) {
                        return Text(
                          'No accepted jobs yet.',
                          style: TextStyle(color: Colors.grey[600]),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: jobs.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final job = jobs[index];
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${job.pickupLocation} → ${job.destinationLocation}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Customer: ${job.customerName} (${job.customerPhone})',
                                  ),
                                  Text(
                                    'Status: ${job.status.name.toUpperCase()}',
                                  ),
                                  if (job.status == BookingStatus.accepted) ...[
                                    const SizedBox(height: 10),
                                    ElevatedButton(
                                      onPressed: () => ref
                                          .read(bookingServiceProvider)
                                          .updateBookingStatus(
                                            requestId: job.requestId,
                                            newStatus: BookingStatus.inTransit,
                                          ),
                                      child: const Text('Start Transit'),
                                    ),
                                  ] else if (job.status ==
                                      BookingStatus.inTransit) ...[
                                    const SizedBox(height: 10),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.green.shade700,
                                      ),
                                      onPressed: () => ref
                                          .read(bookingServiceProvider)
                                          .updateBookingStatus(
                                            requestId: job.requestId,
                                            newStatus: BookingStatus.completed,
                                          ),
                                      child: const Text('Mark Delivered'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ] else if (status == VerificationStatus.pending) ...[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.amber.shade400),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.hourglass_top_rounded, color: Colors.amber),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Application Under Review: Our East London admin team is verifying your ID, license, and vehicle photos.',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: status == VerificationStatus.rejected
                          ? Colors.red.shade50
                          : Colors.blueGrey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: status == VerificationStatus.rejected
                            ? Colors.red.shade300
                            : Colors.blueGrey.shade200,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          status == VerificationStatus.rejected
                              ? 'Verification Rejected'
                              : 'Complete Driver & Vehicle Verification',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          status == VerificationStatus.rejected
                              ? 'Reason: ${driver?.rejectionReason ?? 'Please re-check your uploaded documents.'}'
                              : 'Submit your ID, driver\'s license, vehicle registration disk, and vehicle photos to get approved and go online.',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => context.push('/driver-verification'),
                          icon: const Icon(Icons.verified_user_rounded),
                          label: Text(
                            status == VerificationStatus.rejected
                                ? 'Update & Resubmit Documents'
                                : 'Start Verification',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
