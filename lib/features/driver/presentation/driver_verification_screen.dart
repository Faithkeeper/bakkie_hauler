import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/app_user.dart';
import '../../../services/auth_service.dart';
import '../../../services/driver_service.dart';

class DriverVerificationScreen extends ConsumerStatefulWidget {
  const DriverVerificationScreen({super.key});

  @override
  ConsumerState<DriverVerificationScreen> createState() =>
      _DriverVerificationScreenState();
}

class _DriverVerificationScreenState
    extends ConsumerState<DriverVerificationScreen> {
  int _currentStep = 0;
  bool _isSubmitting = false;
  bool _initialized = false;

  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  // Step 1: Driver Identity & License
  final _idNumberController = TextEditingController();
  final _licenseNumberController = TextEditingController();
  String _licenseCode = 'B';
  File? _idDocFile;
  File? _licenseDocFile;
  String? _existingIdUrl;
  String? _existingLicenseUrl;

  // Step 2: Vehicle Registration & Specs
  VehicleCategory _vehicleCategory = VehicleCategory.oneTonBakkie;
  final _makeModelController = TextEditingController();
  final _yearController = TextEditingController(text: '2020');
  final _plateController = TextEditingController();
  final _payloadController = TextEditingController(text: '1000');
  final _dimensionsController = TextEditingController();
  bool _hasCanopy = false;
  bool _hasTowbar = false;
  File? _regDocFile;
  String? _existingRegUrl;

  // Step 3: Vehicle Photos
  final List<File> _newVehiclePhotos = [];
  List<String> _existingVehiclePhotoUrls = [];

  final ImagePicker _picker = ImagePicker();

  void _loadExistingData(AppUser user) {
    if (_initialized || user.driverDetails == null) return;
    final d = user.driverDetails!;
    _idNumberController.text = d.idNumber;
    _licenseNumberController.text = d.driversLicenseNumber;
    _licenseCode = d.licenseCode;
    _existingIdUrl = d.idDocumentUrl;
    _existingLicenseUrl = d.driversLicenseUrl;

    _vehicleCategory = d.vehicleCategory;
    _makeModelController.text = d.vehicleMakeModel;
    _yearController.text = d.vehicleYear.toString();
    _plateController.text = d.licensePlate;
    _payloadController.text = d.maxPayloadKg.toString();
    _dimensionsController.text = d.loadBedDimensions;
    _hasCanopy = d.hasCanopy;
    _hasTowbar = d.hasTowbar;
    _existingRegUrl = d.vehicleRegistrationUrl;
    _existingVehiclePhotoUrls = List<String>.from(d.vehiclePhotoUrls);
    _initialized = true;
  }

  Future<File?> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (picked == null) return null;
    return File(picked.path);
  }

  Future<void> _showSourcePicker(ValueChanged<File> onPicked) async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_rounded),
              title: const Text('Take Photo'),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await _pickImage(ImageSource.camera);
                if (file != null) onPicked(file);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from Gallery'),
              onTap: () async {
                Navigator.pop(ctx);
                final file = await _pickImage(ImageSource.gallery);
                if (file != null) onPicked(file);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitApplication(AppUser user) async {
    final hasId = _idDocFile != null || (_existingIdUrl?.isNotEmpty ?? false);
    final hasLicense =
        _licenseDocFile != null || (_existingLicenseUrl?.isNotEmpty ?? false);
    final hasReg =
        _regDocFile != null || (_existingRegUrl?.isNotEmpty ?? false);
    final totalPhotos =
        _newVehiclePhotos.length + _existingVehiclePhotoUrls.length;

    if (!hasId || !hasLicense || !hasReg) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please upload your ID document, driver\'s license, and vehicle registration.'),
        ),
      );
      return;
    }

    if (totalPhotos < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Please provide at least 2 vehicle photos (front/plate and load bed).'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final driverService = ref.read(driverServiceProvider);

      final idUrl = _idDocFile != null
          ? await driverService.uploadDriverFile(
              uid: user.uid, folder: 'id_doc', file: _idDocFile!)
          : _existingIdUrl;

      final licenseUrl = _licenseDocFile != null
          ? await driverService.uploadDriverFile(
              uid: user.uid, folder: 'license', file: _licenseDocFile!)
          : _existingLicenseUrl;

      final regUrl = _regDocFile != null
          ? await driverService.uploadDriverFile(
              uid: user.uid, folder: 'reg_disk', file: _regDocFile!)
          : _existingRegUrl;

      final uploadedPhotos = List<String>.from(_existingVehiclePhotoUrls);
      for (final photo in _newVehiclePhotos) {
        final url = await driverService.uploadDriverFile(
          uid: user.uid,
          folder: 'vehicle_photos',
          file: photo,
        );
        uploadedPhotos.add(url);
      }

      final details = DriverDetails(
        vehicleCategory: _vehicleCategory,
        vehicleMakeModel: _makeModelController.text.trim(),
        vehicleYear: int.tryParse(_yearController.text.trim()) ?? 2020,
        licensePlate: _plateController.text.trim().toUpperCase(),
        idNumber: _idNumberController.text.trim(),
        driversLicenseNumber: _licenseNumberController.text.trim().toUpperCase(),
        licenseCode: _licenseCode,
        maxPayloadKg: int.tryParse(_payloadController.text.trim()) ?? 1000,
        loadBedDimensions: _dimensionsController.text.trim(),
        hasCanopy: _hasCanopy,
        hasTowbar: _hasTowbar,
        idDocumentUrl: idUrl,
        driversLicenseUrl: licenseUrl,
        vehicleRegistrationUrl: regUrl,
        vehiclePhotoUrls: uploadedPhotos,
        verificationStatus: VerificationStatus.pending,
      );

      await driverService.submitDriverVerification(
        uid: user.uid,
        updatedDetails: details,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Application submitted! An administrator will verify your documents shortly.'),
        ),
      );
      context.go('/driver-home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submission error: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _idNumberController.dispose();
    _licenseNumberController.dispose();
    _makeModelController.dispose();
    _yearController.dispose();
    _plateController.dispose();
    _payloadController.dispose();
    _dimensionsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Driver & Vehicle Verification')),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('User session not found.'));
          }
          _loadExistingData(user);

          return Stepper(
            type: StepperType.horizontal,
            currentStep: _currentStep,
            onStepContinue: () {
              if (_currentStep == 0) {
                if (_step1Key.currentState!.validate()) {
                  setState(() => _currentStep = 1);
                }
              } else if (_currentStep == 1) {
                if (_step2Key.currentState!.validate()) {
                  setState(() => _currentStep = 2);
                }
              } else {
                _submitApplication(user);
              }
            },
            onStepCancel: () {
              if (_currentStep > 0) {
                setState(() => _currentStep -= 1);
              } else {
                context.pop();
              }
            },
            controlsBuilder: (context, details) {
              return Padding(
                padding: const EdgeInsets.only(top: 24.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed:
                            _isSubmitting ? null : details.onStepContinue,
                        child: _isSubmitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(_currentStep == 2
                                ? 'Submit for Approval'
                                : 'Next Step'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed: _isSubmitting ? null : details.onStepCancel,
                      child: Text(_currentStep == 0 ? 'Cancel' : 'Back'),
                    ),
                  ],
                ),
              );
            },
            steps: [
              Step(
                title: const Text('Identity'),
                isActive: _currentStep >= 0,
                content: Form(
                  key: _step1Key,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '1. Driver Identification & License',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _idNumberController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'SA ID / Passport Number',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().length < 6)
                            ? 'Enter a valid ID/Passport number'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      _DocumentUploadTile(
                        title: 'ID Document / Passport Photo',
                        hasFile: _idDocFile != null || _existingIdUrl != null,
                        fileName: _idDocFile?.uri.pathSegments.last ??
                            (_existingIdUrl != null ? 'Uploaded ID' : null),
                        onTap: () => _showSourcePicker(
                          (f) => setState(() => _idDocFile = f),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _licenseNumberController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: const InputDecoration(
                                labelText: 'Driver\'s License Number',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Required'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _licenseCode,
                              decoration: const InputDecoration(
                                labelText: 'Code',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'B', child: Text('B')),
                                DropdownMenuItem(
                                    value: 'EB', child: Text('EB')),
                                DropdownMenuItem(
                                    value: 'C1', child: Text('C1')),
                                DropdownMenuItem(
                                    value: 'EC', child: Text('EC')),
                              ],
                              onChanged: (v) {
                                if (v != null) setState(() => _licenseCode = v);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _DocumentUploadTile(
                        title: 'Driver\'s License Card (Front)',
                        hasFile: _licenseDocFile != null ||
                            _existingLicenseUrl != null,
                        fileName: _licenseDocFile?.uri.pathSegments.last ??
                            (_existingLicenseUrl != null
                                ? 'Uploaded License'
                                : null),
                        onTap: () => _showSourcePicker(
                          (f) => setState(() => _licenseDocFile = f),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Step(
                title: const Text('Vehicle'),
                isActive: _currentStep >= 1,
                content: Form(
                  key: _step2Key,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        '2. Vehicle Registration & Capacity',
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<VehicleCategory>(
                        initialValue: _vehicleCategory,
                        decoration: const InputDecoration(
                          labelText: 'Vehicle Category',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: VehicleCategory.halfTonBakkie,
                            child: Text('Half-Ton Bakkie (e.g., NP200)'),
                          ),
                          DropdownMenuItem(
                            value: VehicleCategory.oneTonBakkie,
                            child: Text('1-Ton Bakkie (e.g., Hilux / Ranger)'),
                          ),
                          DropdownMenuItem(
                            value: VehicleCategory.tipper,
                            child: Text('Drop-side / Tipper Bakkie'),
                          ),
                          DropdownMenuItem(
                            value: VehicleCategory.truck,
                            child: Text('Light Truck (4-Ton+)'),
                          ),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _vehicleCategory = val);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _makeModelController,
                              decoration: const InputDecoration(
                                labelText: 'Make & Model',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Required'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _yearController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Year',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().length != 4)
                                      ? '4-digit year'
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _plateController,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'Registration Plate (e.g., HJX 452 EC)',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Registration plate required'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _payloadController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Max Payload (kg)',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) => (v == null ||
                                      (int.tryParse(v) ?? 0) <= 0)
                                  ? 'Enter kg'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _dimensionsController,
                              decoration: const InputDecoration(
                                labelText: 'Load Bed (e.g. 2.2m x 1.5m)',
                                border: OutlineInputBorder(),
                              ),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty)
                                      ? 'Required'
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Enclosed Canopy Fitted'),
                        value: _hasCanopy,
                        onChanged: (v) =>
                            setState(() => _hasCanopy = v ?? false),
                      ),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Towbar Fitted (Trailer Capable)'),
                        value: _hasTowbar,
                        onChanged: (v) =>
                            setState(() => _hasTowbar = v ?? false),
                      ),
                      const SizedBox(height: 8),
                      _DocumentUploadTile(
                        title: 'Vehicle License Disk / Natis Registration',
                        hasFile:
                            _regDocFile != null || _existingRegUrl != null,
                        fileName: _regDocFile?.uri.pathSegments.last ??
                            (_existingRegUrl != null
                                ? 'Uploaded Registration'
                                : null),
                        onTap: () => _showSourcePicker(
                          (f) => setState(() => _regDocFile = f),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Step(
                title: const Text('Photos'),
                isActive: _currentStep >= 2,
                content: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      '3. Vehicle Photographs',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Upload at least 2 clear photos: (1) Front/side showing registration plate, and (2) Open load bed.',
                      style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => _showSourcePicker(
                        (f) => setState(() => _newVehiclePhotos.add(f)),
                      ),
                      icon: const Icon(Icons.add_a_photo_rounded),
                      label: const Text('Add Vehicle Photo'),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ..._existingVehiclePhotoUrls.map(
                          (url) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(url,
                                    width: 96, height: 96, fit: BoxFit.cover),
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
                                    onPressed: () => setState(() =>
                                        _existingVehiclePhotoUrls.remove(url)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        ..._newVehiclePhotos.map(
                          (file) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(file,
                                    width: 96, height: 96, fit: BoxFit.cover),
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
                                    onPressed: () => setState(
                                        () => _newVehiclePhotos.remove(file)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DocumentUploadTile extends StatelessWidget {
  final String title;
  final bool hasFile;
  final String? fileName;
  final VoidCallback onTap;

  const _DocumentUploadTile({
    required this.title,
    required this.hasFile,
    this.fileName,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: hasFile ? Colors.green.shade50 : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasFile ? Colors.green.shade400 : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            Icon(
              hasFile
                  ? Icons.check_circle_rounded
                  : Icons.upload_file_rounded,
              color: hasFile ? Colors.green.shade700 : AppTheme.darkSlate,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    fileName ?? 'Tap to upload photo or document',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.camera_alt_outlined, size: 20),
          ],
        ),
      ),
    );
  }
}