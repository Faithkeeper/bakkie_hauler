import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/app_user.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';

class CreateBookingScreen extends ConsumerStatefulWidget {
  const CreateBookingScreen({super.key});

  @override
  ConsumerState<CreateBookingScreen> createState() =>
      _CreateBookingScreenState();
}

class _CreateBookingScreenState extends ConsumerState<CreateBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pickupController = TextEditingController();
  final _destinationController = TextEditingController();
  final _weightController = TextEditingController(text: '150');
  final _dimensionsController = TextEditingController(text: '1.2m x 0.8m');

  String _cargoType = 'Furniture / Household';
  String _preferredTime = 'Immediate (As soon as possible)';
  File? _cargoPhoto;
  bool _isSubmitting = false;

  final List<String> _cargoTypes = [
    'Furniture / Household',
    'Building & Hardware Materials',
    'Retail Stock & Goods',
    'Appliances (Fridge, Stove)',
    'Boxes & Luggage',
    'Other Freight',
  ];

  final List<String> _timeOptions = [
    'Immediate (As soon as possible)',
    'Scheduled for Later Today',
    'Scheduled for Tomorrow',
  ];

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1200,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _cargoPhoto = File(picked.path));
    }
  }

  Future<void> _submitBooking(AppUser customer) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final requestId = await ref.read(bookingServiceProvider).createRequest(
            customer: customer,
            pickup: _pickupController.text,
            destination: _destinationController.text,
            cargoType: _cargoType,
            weightKg: double.tryParse(_weightController.text) ?? 100.0,
            dimensions: _dimensionsController.text,
            preferredTime: _preferredTime,
            cargoPhoto: _cargoPhoto,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transport request submitted successfully!')),
      );
      // Navigate to tracking screen
      context.go('/track-booking/$requestId');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit request: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _pickupController.dispose();
    _destinationController.dispose();
    _weightController.dispose();
    _dimensionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Request Bakkie Transport')),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (customer) {
          if (customer == null) {
            return const Center(child: Text('Please sign in to book transport.'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Route & Locations (East London)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pickupController,
                    decoration: const InputDecoration(
                      labelText: 'Pickup Address / Location',
                      prefixIcon: Icon(Icons.trip_origin_rounded),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Pickup location required'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _destinationController,
                    decoration: const InputDecoration(
                      labelText: 'Destination Address / Location',
                      prefixIcon: Icon(Icons.location_on_rounded, color: Colors.red),
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Destination required'
                        : null,
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Cargo Details',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _cargoType,
                    decoration: const InputDecoration(
                      labelText: 'Cargo Type',
                      border: OutlineInputBorder(),
                    ),
                    items: _cargoTypes
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _cargoType = v);
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _weightController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Approx. Weight (kg)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || double.tryParse(v) == null)
                              ? 'Enter weight'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _dimensionsController,
                          decoration: const InputDecoration(
                            labelText: 'Dimensions (e.g., 2m x 1m)',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter dimensions'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _preferredTime,
                    decoration: const InputDecoration(
                      labelText: 'Preferred Collection Time',
                      border: OutlineInputBorder(),
                    ),
                    items: _timeOptions
                        .map((o) => DropdownMenuItem(value: o, child: Text(o)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _preferredTime = v);
                    },
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Cargo Photograph (Optional)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: _pickPhoto,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 140,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: _cargoPhoto != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(_cargoPhoto!, fit: BoxFit.cover),
                            )
                          : const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_a_photo_rounded, size: 36, color: AppTheme.darkSlate),
                                SizedBox(height: 8),
                                Text('Tap to snap cargo photo for driver'),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : () => _submitBooking(customer),
                    child: _isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Submit Transport Request'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}