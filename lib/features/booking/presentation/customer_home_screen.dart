import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/transport_request.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';

class CustomerHomeScreen extends ConsumerWidget {
  const CustomerHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      body: userAsync.when(
        loading: () => const Center(child: CircularIndicatorStyled()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (user) {
          if (user == null) return const Center(child: Text('No active session.'));

          final requestsStream = ref.watch(bookingServiceProvider).watchCustomerRequests(user.uid);

          return CustomScrollView(
            slivers: [
              // Gorgeous Glowing App Bar Header
              SliverAppBar.large(
                backgroundColor: AppTheme.surfaceDark,
                expandedHeight: 180,
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryAmber.withValues(alpha: 0.15),
                          AppTheme.darkSlate,
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
                    alignment: Alignment.bottomLeft,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jambo, ${user.fullName.split(' ').first} 👋',
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ready to move freight in ${user.city}?',
                          style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.7)),
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.person_outline_rounded, color: Colors.white),
                    onPressed: () => context.push('/profile'),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Hero Booking Banner
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.primaryAmber.withValues(alpha: 0.3)),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryAmber.withValues(alpha: 0.1),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryAmber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(Icons.local_shipping_rounded, color: AppTheme.primaryAmber),
                                ),
                                const SizedBox(width: 14),
                                const Text(
                                  'On-Demand Bakkie Hauler',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              'Instant cargo transport for furniture, hardware, appliances, and retail stock across East London.',
                              style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.7), height: 1.4),
                            ),
                            const SizedBox(height: 20),
                            ElevatedButton.icon(
                              onPressed: () => context.push('/create-booking'),
                              icon: const Icon(Icons.add_circle_outline_rounded),
                              label: const Text('Book Bakkie Transport Now'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      const Text(
                        'Active & Recent Bookings',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      const SizedBox(height: 12),
                      StreamBuilder<List<TransportRequest>>(
                        stream: requestsStream,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState == ConnectionState.waiting) {
                            return const Center(child: CircularProgressIndicator());
                          }
                          final items = snapshot.data ?? [];
                          if (items.isEmpty) {
                            return Container(
                              padding: const EdgeInsets.all(30),
                              alignment: Alignment.center,
                              child: Text(
                                'No transport requests yet. Tap above to start your first haul!',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
                              ),
                            );
                          }

                          return ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final req = items[index];
                              return Card(
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => context.push('/track-booking/${req.requestId}'),
                                  child: Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: _getStatusColor(req.status).withValues(alpha: 0.2),
                                            borderRadius: BorderRadius.circular(14),
                                          ),
                                          child: Icon(_getStatusIcon(req.status), color: _getStatusColor(req.status)),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${req.pickupLocation} → ${req.destinationLocation}',
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                '${req.cargoType} • R ${req.totalAmount.toStringAsFixed(0)}',
                                                style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.6)),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Icon(Icons.chevron_right_rounded, color: Colors.white54),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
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

  Color _getStatusColor(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending: return AppTheme.primaryAmber;
      case BookingStatus.accepted: return AppTheme.accentBlue;
      case BookingStatus.inTransit: return Colors.purpleAccent;
      case BookingStatus.completed: return AppTheme.successGreen;
      case BookingStatus.cancelled: return AppTheme.errorRed;
    }
  }

  IconData _getStatusIcon(BookingStatus status) {
    switch (status) {
      case BookingStatus.pending: return Icons.hourglass_top_rounded;
      case BookingStatus.accepted: return Icons.thumb_up_rounded;
      case BookingStatus.inTransit: return Icons.local_shipping_rounded;
      case BookingStatus.completed: return Icons.check_circle_rounded;
      case BookingStatus.cancelled: return Icons.cancel_rounded;
    }
  }
}

class CircularIndicatorStyled extends StatelessWidget {
  const CircularIndicatorStyled({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator(color: AppTheme.primaryAmber));
  }
}