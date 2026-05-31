import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/provider_model.dart';

/// Screen for booking a service appointment with a selected provider.
/// Supports date/time selection, vehicle choice, and service type.
class AppointmentBookingScreen extends StatefulWidget {
  final ProviderModel provider;
  const AppointmentBookingScreen({super.key, required this.provider});

  @override
  State<AppointmentBookingScreen> createState() =>
      _AppointmentBookingScreenState();
}

class _AppointmentBookingScreenState extends State<AppointmentBookingScreen> {
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  int? _selectedVehicleId;
  int? _selectedServiceTypeId;
  final _descCtrl = TextEditingController();
  bool _submitting = false;

  // Loaded from HomeCubit / remote
  List<Map<String, dynamic>> _vehicles = [];
  List<Map<String, dynamic>> _serviceTypes = [];
  List<Map<String, dynamic>> _spareParts = [];
  final Map<int, int> _partQuantities = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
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
        });
      }
    } catch (_) {}
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (date != null && mounted) setState(() => _selectedDate = date);
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: Theme.of(context).colorScheme.copyWith(
                primary: AppColors.primary,
              ),
        ),
        child: child!,
      ),
    );
    if (time != null && mounted) setState(() => _selectedTime = time);
  }

  Future<void> _submit() async {
    if (_selectedVehicleId == null ||
        _selectedServiceTypeId == null ||
        _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields')),
      );
      return;
    }

    setState(() => _submitting = true);
    
    String finalDescription = _descCtrl.text.isEmpty
        ? 'Appointment booking'
        : _descCtrl.text.trim();

    if (_partQuantities.isNotEmpty) {
      finalDescription += '\n\n--- Requested Spare Parts ---\n';
      _partQuantities.forEach((id, qty) {
        final part = _spareParts.firstWhere((p) => p['id'] == id);
        finalDescription += '${qty}x ${part['name']} (${part['price']} ETB)\n';
      });
    }

    // Build scheduled_time ISO string
    final scheduledDt = _selectedTime != null
        ? DateTime(
            _selectedDate!.year, _selectedDate!.month, _selectedDate!.day,
            _selectedTime!.hour, _selectedTime!.minute)
        : DateTime(
            _selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 9, 0);
    final scheduledTimeIso = scheduledDt.toIso8601String();

    try {
      final created = await sl<HomeRemoteSource>().createRequest(
        providerId: widget.provider.id,
        serviceTypeId: _selectedServiceTypeId!,
        vehicleId: _selectedVehicleId!,
        description: finalDescription,
        lat: widget.provider.latitude ?? 0,
        lng: widget.provider.longitude ?? 0,
        isScheduled: true,
        scheduledTime: scheduledTimeIso,
      );
      if (mounted) {
        context.pushReplacementNamed(
          AppRoutes.appointmentTracking,
          pathParameters: {'id': created.id.toString()},
          queryParameters: {'garageName': widget.provider.businessName},
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to book appointment. Try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Book Appointment'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Provider info
            Container(
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: Colors.grey.shade100),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.store, color: AppColors.primary),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.provider.businessName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '${widget.provider.rating?.toStringAsFixed(1) ?? '0.0'} ★',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Date picker
            Text('Date *', style: AppTextStyles.label),
            const SizedBox(height: AppDimensions.sm),
            _buildSelector(
              icon: Icons.calendar_today_outlined,
              label: _selectedDate != null
                  ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                  : 'Select date',
              onTap: _pickDate,
              selected: _selectedDate != null,
            ),
            const SizedBox(height: AppDimensions.md),

            // Time picker
            Text('Time (optional)', style: AppTextStyles.label),
            const SizedBox(height: AppDimensions.sm),
            _buildSelector(
              icon: Icons.access_time_outlined,
              label: _selectedTime != null
                  ? _selectedTime!.format(context)
                  : 'Select time',
              onTap: _pickTime,
              selected: _selectedTime != null,
            ),
            const SizedBox(height: AppDimensions.md),

            // Vehicle dropdown
            Text('Vehicle *', style: AppTextStyles.label),
            const SizedBox(height: AppDimensions.sm),
            _buildDropdown(
              value: _selectedVehicleId,
              hint: 'Select vehicle',
              items: _vehicles,
              onChanged: (v) => setState(() => _selectedVehicleId = v),
            ),
            const SizedBox(height: AppDimensions.md),

            // Service type dropdown
            Text('Service Type *', style: AppTextStyles.label),
            const SizedBox(height: AppDimensions.sm),
            _buildDropdown(
              value: _selectedServiceTypeId,
              hint: 'Select service',
              items: _serviceTypes,
              onChanged: (v) => setState(() => _selectedServiceTypeId = v),
            ),
            const SizedBox(height: AppDimensions.md),

            // Optional Spare Parts
            if (_spareParts.isNotEmpty) ...[
              Text('Spare Parts (Optional)', style: AppTextStyles.label),
              const SizedBox(height: AppDimensions.sm),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 350),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    border: Border.all(color: AppColors.border),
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
              const SizedBox(height: AppDimensions.md),
            ],

            // Description
            Text('Notes (optional)', style: AppTextStyles.label),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Describe the issue or what you need...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            AppButton(
              label: 'Confirm Booking',
              icon: Icons.check_circle_outline,
              isLoading: _submitting,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelector({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.md,
          vertical: 14,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? AppColors.primary : Colors.grey,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.black : Colors.grey.shade500,
                fontSize: 14,
              ),
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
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
}
