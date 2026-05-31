import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/models/provider_model.dart';
import '../../data/datasources/home_remote_source.dart';

class RequestDetailsScreen extends StatefulWidget {
  final ProviderModel provider;
  final int? preSelectedServiceType;
  const RequestDetailsScreen({
    super.key,
    required this.provider,
    this.preSelectedServiceType,
  });

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  final _descCtrl = TextEditingController();
  File? _image;
  String? _uploadedPhotoUrl;
  bool _isUploading = false;
  int? _selectedVehicleId;
  int? _selectedServiceTypeId;
  bool _isGettingLocation = false;
  bool _isLoadingData = true;

  List<Map<String, dynamic>> _vehicles = [];
  List<Map<String, dynamic>> _serviceTypes = [];
  List<Map<String, dynamic>> _spareParts = [];
  final Map<int, int> _partQuantities = {};

  @override
  void initState() {
    super.initState();
    _selectedServiceTypeId = widget.preSelectedServiceType;
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final remote = sl<HomeRemoteSource>();
      final results = await Future.wait([
        remote.getVehicles(),
        remote.getServiceTypes(),
        remote.getProviderSpareParts(widget.provider.id),
      ]);
      if (mounted) {
        setState(() {
          _vehicles = (results[0] as List)
              .map((v) => {'id': v.id, 'name': v.displayName})
              .toList();
          _serviceTypes = results[1] as List<Map<String, dynamic>>;
          _spareParts = results[2] as List<Map<String, dynamic>>;
          _isLoadingData = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingData = false);
    }
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.camera,
      imageQuality: 70,
    );
    if (picked != null) {
      setState(() {
        _image = File(picked.path);
        _uploadedPhotoUrl = null;
        _isUploading = true;
      });
      try {
        final url = await sl<HomeRemoteSource>().uploadPhoto(picked.path);
        if (mounted) setState(() { _uploadedPhotoUrl = url; _isUploading = false; });
      } catch (_) {
        if (mounted) {
          setState(() => _isUploading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Photo upload failed. You can still proceed without it.')),
          );
        }
      }
    }
  }

  Future<void> _proceed() async {
    if (_selectedVehicleId == null ||
        _selectedServiceTypeId == null ||
        _descCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all required fields")),
      );
      return;
    }

    setState(() => _isGettingLocation = true);

    try {
      Position? pos = await Geolocator.getLastKnownPosition();
      pos ??= await Geolocator.getCurrentPosition(
        timeLimit: const Duration(seconds: 5),
      );
      
      // Inject spare parts into description
      String finalDescription = _descCtrl.text.trim();
      if (_partQuantities.isNotEmpty) {
        finalDescription += '\n\n--- Requested Spare Parts ---\n';
        _partQuantities.forEach((id, qty) {
          final part = _spareParts.firstWhere((p) => p['id'] == id);
          finalDescription += '${qty}x ${part['name']} (${part['price']} ETB)\n';
        });
      }

      if (mounted) {
        context.pushNamed(
          AppRoutes.confirmRequest,
          extra: {
            'provider': widget.provider,
            'description': finalDescription,
            'vehicleId': _selectedVehicleId!,
            'serviceTypeId': _selectedServiceTypeId!,
            'photoUrl': _uploadedPhotoUrl,
            'location': LatLng(pos.latitude, pos.longitude),
          },
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Could not get GPS location")),
        );
      }
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingData) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Emergency Details'), elevation: 0.5),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Garage Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  const Icon(Icons.store_outlined, color: AppColors.primary),
                  const SizedBox(width: 12),
                  Text(
                    widget.provider.businessName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Vehicle Selection
            Text('Select Vehicle *', style: AppTextStyles.label),
            _buildDropdown(
              value: _selectedVehicleId,
              hint: "Choose your vehicle",
              items: _vehicles,
              onChanged: (v) => setState(() => _selectedVehicleId = v),
            ),
            const SizedBox(height: 20),

            // Service Selection
            Text('Service Type *', style: AppTextStyles.label),
            _buildDropdown(
              value: _selectedServiceTypeId,
              hint: "What help do you need?",
              items: _serviceTypes,
              onChanged: (v) => setState(() => _selectedServiceTypeId = v),
            ),
            const SizedBox(height: 20),

            // Optional Spare Parts
            if (_spareParts.isNotEmpty) ...[
              Text('Spare Parts (Optional)', style: AppTextStyles.label),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 350),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      children: _spareParts.map((part) {
                    final int partId = part['id'];
                    final int qty = _partQuantities[partId] ?? 0;
                    
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(part['name'] ?? 'Unknown part', style: const TextStyle(fontWeight: FontWeight.w600)),
                                Text('${part['price'] ?? 0} ETB', style: const TextStyle(color: AppColors.primary, fontSize: 13)),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                color: qty > 0 ? AppColors.primary : Colors.grey,
                                onPressed: qty > 0 ? () {
                                  setState(() {
                                    if (qty == 1) _partQuantities.remove(partId);
                                    else _partQuantities[partId] = qty - 1;
                                  });
                                } : null,
                              ),
                              Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                color: AppColors.primary,
                                onPressed: () {
                                  setState(() => _partQuantities[partId] = qty + 1);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // Photo Upload
            Text('Photo of the issue', style: AppTextStyles.label),
            const SizedBox(height: 8),
            _buildPhotoPicker(),
            const SizedBox(height: 20),

            // Description
            AppTextField(
              controller: _descCtrl,
              label: 'Issue Description *',
              hint: 'Describe the noise or problem...',
              maxLines: 3,
            ),
            const SizedBox(height: 30),

            AppButton(
              label: 'Review Request',
              isLoading: _isGettingLocation,
              onPressed: _proceed,
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required int? value,
    required String hint,
    required List<Map<String, dynamic>> items,
    required ValueChanged<int?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          hint: Text(
            hint,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
          ),
          isExpanded: true,
          items: items
              .map((item) => DropdownMenuItem<int>(
                    value: item['id'] as int,
                    child: Text(item['name'] as String? ?? 'Unknown'),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }



  Widget _buildPhotoPicker() => GestureDetector(
    onTap: _pickImage,
    child: Container(
      height: 120,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: _image != null
          ? ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.file(_image!, fit: BoxFit.cover),
            )
          : const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.camera_alt, color: Colors.grey),
                Text(
                  "Take a photo",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
    ),
  );
}
