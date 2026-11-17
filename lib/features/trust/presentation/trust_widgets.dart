import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/trust_models.dart';
import '../../../services/trust_service.dart';

class RateTripDialog extends ConsumerStatefulWidget {
  final String requestId;
  final String currentUserId;
  final String currentUserName;
  final String targetUserId;

  const RateTripDialog({
    super.key,
    required this.requestId,
    required this.currentUserId,
    required this.currentUserName,
    required this.targetUserId,
  });

  @override
  ConsumerState<RateTripDialog> createState() => _RateTripDialogState();
}

class _RateTripDialogState extends ConsumerState<RateTripDialog> {
  double _rating = 5.0;
  final _commentController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rate Your Delivery Experience'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              return IconButton(
                icon: Icon(
                  index < _rating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: Colors.amber,
                  size: 32,
                ),
                onPressed: () =>
                    setState(() => _rating = (index + 1).toDouble()),
              );
            }),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _commentController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Write a review or feedback...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submitting
              ? null
              : () async {
                  setState(() => _submitting = true);
                  try {
                    await ref
                        .read(trustServiceProvider)
                        .submitReview(
                          requestId: widget.requestId,
                          authorId: widget.currentUserId,
                          authorName: widget.currentUserName,
                          targetUserId: widget.targetUserId,
                          rating: _rating,
                          comment: _commentController.text,
                        );
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Thank you for your feedback!'),
                      ),
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to submit review: $error'),
                      ),
                    );
                  } finally {
                    if (mounted) setState(() => _submitting = false);
                  }
                },
          child: const Text('Submit Rating'),
        ),
      ],
    );
  }
}

class FileComplaintDialog extends ConsumerStatefulWidget {
  final String requestId;
  final String reporterId;

  const FileComplaintDialog({
    super.key,
    required this.requestId,
    required this.reporterId,
  });

  @override
  ConsumerState<FileComplaintDialog> createState() =>
      _FileComplaintDialogState();
}

class _FileComplaintDialogState extends ConsumerState<FileComplaintDialog> {
  ComplaintCategory _category = ComplaintCategory.unprofessionalism;
  final _descController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('File Dispute / Complaint'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<ComplaintCategory>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Complaint Category',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: ComplaintCategory.propertyDamage,
                child: Text('Property / Cargo Damage'),
              ),
              DropdownMenuItem(
                value: ComplaintCategory.lateArrival,
                child: Text('Late Arrival / No-show'),
              ),
              DropdownMenuItem(
                value: ComplaintCategory.unsafeDriving,
                child: Text('Unsafe Driving'),
              ),
              DropdownMenuItem(
                value: ComplaintCategory.unprofessionalism,
                child: Text('Unprofessionalism'),
              ),
              DropdownMenuItem(
                value: ComplaintCategory.paymentDispute,
                child: Text('Payment / Fare Dispute'),
              ),
            ],
            onChanged: (category) {
              if (category != null) {
                setState(() => _category = category);
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Describe the issue...',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submitting
              ? null
              : () async {
                  setState(() => _submitting = true);
                  try {
                    await ref
                        .read(trustServiceProvider)
                        .submitDispute(
                          requestId: widget.requestId,
                          reporterId: widget.reporterId,
                          category: _category,
                          description: _descController.text,
                        );
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Dispute submitted. Support will investigate shortly.',
                        ),
                      ),
                    );
                  } catch (error) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Failed to submit complaint: $error'),
                      ),
                    );
                  } finally {
                    if (mounted) setState(() => _submitting = false);
                  }
                },
          child: _submitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Submit Complaint'),
        ),
      ],
    );
  }
}

class EmergencySosSheet extends ConsumerStatefulWidget {
  final String requestId;
  final String userId;

  const EmergencySosSheet({
    super.key,
    required this.requestId,
    required this.userId,
  });

  @override
  ConsumerState<EmergencySosSheet> createState() => _EmergencySosSheetState();
}

class _EmergencySosSheetState extends ConsumerState<EmergencySosSheet> {
  EmergencyType _type = EmergencyType.threatOrHarassment;
  final _detailsController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.red, size: 28),
              SizedBox(width: 10),
              Text(
                'Emergency SOS & Safety Report',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'This will immediately alert Bakkie Hauler safety monitors and log your active coordinates.',
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<EmergencyType>(
            initialValue: _type,
            decoration: const InputDecoration(
              labelText: 'Emergency Incident Type',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: EmergencyType.threatOrHarassment,
                child: Text('Threat or Harassment'),
              ),
              DropdownMenuItem(
                value: EmergencyType.accident,
                child: Text('Vehicle Accident'),
              ),
              DropdownMenuItem(
                value: EmergencyType.breakdown,
                child: Text('Roadside Breakdown / Security Risk'),
              ),
              DropdownMenuItem(
                value: EmergencyType.medical,
                child: Text('Medical Emergency'),
              ),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _type = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _detailsController,
            decoration: const InputDecoration(
              labelText: 'Briefly describe emergency details',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: _sending
                ? null
                : () async {
                    setState(() => _sending = true);
                    await ref
                        .read(trustServiceProvider)
                        .logEmergency(
                          requestId: widget.requestId,
                          userId: widget.userId,
                          emergencyType: _type,
                          details: _detailsController.text,
                        );
                    if (!context.mounted) return;
                    Navigator.pop(context);
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('SOS Alert Dispatched'),
                        content: const Text(
                          'Our emergency response desk has been notified. Stay calm and stay in a secure area.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('OK'),
                          ),
                        ],
                      ),
                    );
                  },
            child: const Text('SEND SOS EMERGENCY ALERT'),
          ),
        ],
      ),
    );
  }
}
