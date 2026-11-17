import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/trust_models.dart';
import '../../../services/trust_service.dart';

class AdminTrustDashboard extends ConsumerWidget {
  const AdminTrustDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trustService = ref.watch(trustServiceProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Trust, Safety & Dispute Moderation'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Active SOS Emergencies', icon: Icon(Icons.warning_rounded)),
              Tab(text: 'Open Disputes', icon: Icon(Icons.report_problem_rounded)),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            StreamBuilder<List<EmergencyLog>>(
              stream: trustService.watchActiveEmergencies(),
              builder: (context, snapshot) {
                final emergencies = snapshot.data ?? [];
                if (emergencies.isEmpty) {
                  return const Center(child: Text('No active emergency alerts. All clear.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: emergencies.length,
                  itemBuilder: (context, index) {
                    final e = emergencies[index];
                    return Card(
                      color: Colors.red.shade50,
                      child: ListTile(
                        leading: const Icon(Icons.sos_rounded, color: Colors.red, size: 36),
                        title: Text('Incident: ${e.emergencyType.name.toUpperCase()}'),
                        subtitle: Text('Details: ${e.details}\nTime: ${e.timestamp}\nCoords: ${e.latitude ?? 'N/A'}, ${e.longitude ?? 'N/A'}'),
                        isThreeLine: true,
                      ),
                    );
                  },
                );
              },
            ),
            StreamBuilder<List<DisputeRecord>>(
              stream: trustService.watchOpenDisputes(),
              builder: (context, snapshot) {
                final disputes = snapshot.data ?? [];
                if (disputes.isEmpty) {
                  return const Center(child: Text('No open dispute tickets.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: disputes.length,
                  itemBuilder: (context, index) {
                    final d = disputes[index];
                    return Card(
                      child: ListTile(
                        title: Text('Category: ${d.category.name.toUpperCase()}'),
                        subtitle: Text('Description: ${d.description}\nBooking ID: ${d.requestId}'),
                        isThreeLine: true,
                        trailing: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                          onPressed: () async {
                            // Resolve dispute action
                            await FirebaseFirestore.instance.collection('disputes').doc(d.disputeId).update({'status': 'resolved'});
                          },
                          child: const Text('Resolve'),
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
    );
  }
}