import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/app_user.dart';
import '../../../services/driver_service.dart';

class AdminDriverApprovalScreen extends ConsumerWidget {
  const AdminDriverApprovalScreen({super.key});

  Future<void> _showRejectDialog(
      BuildContext context, WidgetRef ref, AppUser driver) async {
    final reasonController = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Reject ${driver.fullName}'),
        content: TextField(
          controller: reasonController,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Reason (e.g., Blurry license photo)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return;
              await ref.read(driverServiceProvider).reviewDriverApplication(
                    driverUid: driver.uid,
                    approve: false,
                    rejectionReason: reason,
                  );
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
            },
            child: const Text('Confirm Reject'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendingAsync = ref.watch(pendingDriversProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Admin: Driver Approvals')),
      body: pendingAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (drivers) {
          if (drivers.isEmpty) {
            return const Center(
              child: Text(
                'No pending driver applications to review.',
                style: TextStyle(fontSize: 16),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: drivers.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final driver = drivers[index];
              final d = driver.driverDetails!;

              return Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driver.fullName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.darkSlate,
                        ),
                      ),
                      Text('${driver.phoneNumber} • ${driver.city}'),
                      const Divider(height: 24),
                      Text('ID Number: ${d.idNumber}'),
                      Text(
                          'License: ${d.driversLicenseNumber} (Code ${d.licenseCode})'),
                      Text(
                          'Vehicle: ${d.vehicleMakeModel} (${d.vehicleYear}) • ${d.licensePlate}'),
                      Text(
                          'Specs: ${d.maxPayloadKg}kg • Bed: ${d.loadBedDimensions} • Canopy: ${d.hasCanopy ? 'Yes' : 'No'}'),
                      const SizedBox(height: 12),
                      const Text(
                        'Uploaded Documents & Photos:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 90,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            if (d.idDocumentUrl != null)
                              _DocThumb(
                                  label: 'ID Doc', url: d.idDocumentUrl!),
                            if (d.driversLicenseUrl != null)
                              _DocThumb(
                                  label: 'License', url: d.driversLicenseUrl!),
                            if (d.vehicleRegistrationUrl != null)
                              _DocThumb(
                                  label: 'Reg Disk',
                                  url: d.vehicleRegistrationUrl!),
                            ...d.vehiclePhotoUrls.map(
                              (url) => _DocThumb(label: 'Vehicle', url: url),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                              onPressed: () =>
                                  _showRejectDialog(context, ref, driver),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green.shade700,
                              ),
                              onPressed: () async {
                                await ref
                                    .read(driverServiceProvider)
                                    .reviewDriverApplication(
                                      driverUid: driver.uid,
                                      approve: true,
                                    );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        '${driver.fullName} approved for East London dispatch!'),
                                  ),
                                );
                              },
                              child: const Text('Approve Driver'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _DocThumb extends StatelessWidget {
  final String label;
  final String url;

  const _DocThumb({required this.label, required this.url});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(url, width: 68, height: 68, fit: BoxFit.cover),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}