import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../models/app_user.dart';
import '../../../services/auth_service.dart';
import '../../../services/booking_service.dart';
import '../../../services/pricing_service.dart';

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
  VehicleCategory _selectedVehicleCategory = VehicleCategory.oneTonBakkie;
  String _timeMode = 'Immediate';
  DateTime? _scheduledDateTime;
  final List<File> _cargoPhotos = [];
  bool _isSubmitting = false;

  final ImagePicker _picker = ImagePicker();
  static const double _estimatedDistanceKm = 8.5;

  double get _currentWeightKg =>
      double.tryParse(_weightController.text) ?? 150.0;

  PricingDetails _calculatePricing() {
    return PricingService.calculatePrice(
      vehicleCategory: _selectedVehicleCategory,
      distanceKm: _estimatedDistanceKm,
      weightKg: _currentWeightKg,
    );
  }

  String _vehicleCategoryLabel(VehicleCategory category) {
    switch (category) {
      case VehicleCategory.halfTonBakkie:
        return 'Half-ton bakkie';
      case VehicleCategory.oneTonBakkie:
        return 'One-ton bakkie';
      case VehicleCategory.tipper:
        return 'Tipper';
      case VehicleCategory.truck:
        return 'Truck';
    }
  }

  final List<String> _cargoTypes = [
    'Furniture / Household',
    'Building & Hardware Materials',
    'Retail Stock & Goods',
    'Appliances (Fridge, Stove)',
    'Boxes & Luggage',
    'Other Freight',
  ];

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1400,
      imageQuality: 80,
    );
    if (picked != null) {
      setState(() => _cargoPhotos.add(File(picked.path)));
    }
  }

  Future<void> _showPhotoSourcePicker() async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take Cargo Photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledDateTime ?? now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_scheduledDateTime ?? now),
    );
    if (time == null) return;

    setState(() {
      _scheduledDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  String _formatPreferredTime() {
    if (_timeMode == 'Immediate') {
      return 'Immediate (As soon as possible)';
    }
    if (_scheduledDateTime == null) {
      return 'Scheduled (Date/Time not selected)';
    }
    final dt = _scheduledDateTime!;
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} at $hh:$mm';
  }

  Future<void> _submitBooking(AppUser customer) async {
    if (!_formKey.currentState!.validate()) return;
    if (_timeMode == 'Scheduled' && _scheduledDateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a collection date and time.')),
      );
      return;
    }

    final weightKg = _currentWeightKg;
    final pricing = _calculatePricing();
    setState(() => _isSubmitting = true);

    try {
      final requestId = await ref.read(bookingServiceProvider).createRequest(
            customer: customer,
            pickup: _pickupController.text,
            destination: _destinationController.text,
            cargoType: _cargoType,
            weightKg: weightKg,
            dimensions: _dimensionsController.text,
            preferredTime: _formatPreferredTime(),
            scheduledDateTime:
                _timeMode == 'Scheduled' ? _scheduledDateTime : null,
            cargoPhotos: _cargoPhotos,
            totalAmount: pricing.totalAmount,
            platformCommission: pricing.platformCommission,
            driverEarnings: pricing.driverEarnings,
          );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transport request submitted!')),
      );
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
                  Text(
                    'Route & Locations (${customer.city})',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _pickupController,
                    decoration: const InputDecoration(
                      labelText: 'Pickup Address / Suburb',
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
                      labelText: 'Destination Address / Suburb',
                      prefixIcon:
                          Icon(Icons.location_on_rounded, color: Colors.red),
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
                  DropdownButtonFormField<VehicleCategory>(
                    initialValue: _selectedVehicleCategory,
                    decoration: const InputDecoration(
                      labelText: 'Vehicle Type',
                      border: OutlineInputBorder(),
                    ),
                    items: VehicleCategory.values
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(_vehicleCategoryLabel(category)),
                          ),
                        )
                        .toList(),
                    onChanged: (category) {
                      if (category != null) {
                        setState(() => _selectedVehicleCategory = category);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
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
                          validator: (v) {
                            final parsed = double.tryParse(v ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Enter valid kg';
                            }
                            return null;
                          },
                          onChanged: (_) => setState(() {}),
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
                  const SizedBox(height: 20),
                  Builder(
                    builder: (context) {
                      final pricing = _calculatePricing();
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimated Fare (${_estimatedDistanceKm.toStringAsFixed(1)} km)',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Total: R ${pricing.totalAmount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Platform commission (15%): R ${pricing.platformCommission.toStringAsFixed(2)}',
                            ),
                            Text(
                              'Driver earnings (85%): R ${pricing.driverEarnings.toStringAsFixed(2)}',
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Collection Schedule',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'Immediate',
                        label: Text('Immediate'),
                        icon: Icon(Icons.flash_on_rounded),
                      ),
                      ButtonSegment(
                        value: 'Scheduled',
                        label: Text('Schedule Date/Time'),
                        icon: Icon(Icons.calendar_today_rounded),
                      ),
                    ],
                    selected: {_timeMode},
                    onSelectionChanged: (sel) {
                      setState(() => _timeMode = sel.first);
                      if (sel.first == 'Scheduled' &&
                          _scheduledDateTime == null) {
                        _pickDateTime();
                      }
                    },
                  ),
                  if (_timeMode == 'Scheduled') ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _pickDateTime,
                      icon: const Icon(Icons.access_time_rounded),
                      label: Text(
                        _scheduledDateTime == null
                            ? 'Select Date & Time'
                            : _formatPreferredTime(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  const Text(
                    'Cargo Photographs (Optional)',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _showPhotoSourcePicker,
                    icon: const Icon(Icons.add_a_photo_rounded),
                    label: const Text('Add Photo (Camera or Gallery)'),
                  ),
                  if (_cargoPhotos.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _cargoPhotos.map((file) {
                        return Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.file(
                                file,
                                width: 92,
                                height: 92,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              right: 2,
                              top: 2,
                              child: CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.black54,
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.close,
                                      size: 14, color: Colors.white),
                                  onPressed: () =>
                                      setState(() => _cargoPhotos.remove(file)),
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 32),
                  ElevatedButton(
                    onPressed:
                        _isSubmitting ? null : () => _submitBooking(customer),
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