import 'package:flutter/material.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/error_view.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/vehicle_model.dart';

class VehicleManagementScreen extends StatefulWidget {
  const VehicleManagementScreen({super.key});

  @override
  State<VehicleManagementScreen> createState() =>
      _VehicleManagementScreenState();
}

class _VehicleManagementScreenState extends State<VehicleManagementScreen> {
  List<VehicleModel> _vehicles = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await sl<HomeRemoteSource>().getVehicles();
      if (mounted) setState(() { _vehicles = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Failed to load vehicles.'; _loading = false; });
    }
  }

  Future<void> _delete(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Vehicle'),
        content: const Text('Are you sure you want to remove this vehicle?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await sl<HomeRemoteSource>().deleteVehicle(id);
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete vehicle'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Vehicles'), centerTitle: true, elevation: 0),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (ctx) => _AddVehicleSheet(onAdded: _load),
          );
        },
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Vehicle', style: TextStyle(color: Colors.white)),
      ),
      body: _loading
          ? const SkeletonList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _vehicles.isEmpty
                  ? const EmptyView(title: 'No vehicles yet', icon: Icons.directions_car_outlined)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppDimensions.md),
                        itemCount: _vehicles.length,
                        itemBuilder: (_, i) => _buildCard(_vehicles[i]),
                      ),
                    ),
    );
  }

  Widget _buildCard(VehicleModel v) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.md),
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
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.directions_car, color: AppColors.primary),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  v.displayName,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 4),
                Text(
                  v.plateNumber,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                if (v.year != null)
                  Text(
                    'Year: ${v.year}',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
                  ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: AppColors.error, size: 22),
            onPressed: () => _delete(v.id),
          ),
        ],
      ),
    );
  }
}

class _AddVehicleSheet extends StatefulWidget {
  final VoidCallback onAdded;
  const _AddVehicleSheet({required this.onAdded});

  @override
  State<_AddVehicleSheet> createState() => _AddVehicleSheetState();
}

class _AddVehicleSheetState extends State<_AddVehicleSheet> {
  List<Map<String, dynamic>> _makes = [];
  List<Map<String, dynamic>> _models = [];
  int? _selectedMakeId;
  int? _selectedModelId;
  final _plateCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadMakes();
  }

  @override
  void dispose() {
    _plateCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMakes() async {
    try {
      final list = await sl<HomeRemoteSource>().getVehicleMakes();
      if (mounted) setState(() => _makes = list);
    } catch (_) {}
  }

  Future<void> _loadModels(int makeId) async {
    if (!mounted) return;
    setState(() {
      _models = [];
      _selectedModelId = null;
    });
    try {
      final list = await sl<HomeRemoteSource>().getVehicleModels(makeId);
      if (mounted) setState(() => _models = list);
    } catch (_) {}
  }

  Future<void> _save() async {
    if (_plateCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Plate number is required')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await sl<HomeRemoteSource>().addVehicle({
        'plate_number': _plateCtrl.text.trim(),
        if (_selectedMakeId != null) 'make_id': _selectedMakeId,
        if (_selectedModelId != null) 'model_id': _selectedModelId,
        if (_yearCtrl.text.isNotEmpty) 'year': int.tryParse(_yearCtrl.text),
      });
      widget.onAdded();
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Vehicle added!'), backgroundColor: AppColors.success),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to add vehicle'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: AppDimensions.lg),
          Text('Add Vehicle', style: AppTextStyles.h2),
          const SizedBox(height: AppDimensions.lg),

          // Make Dropdown
          Text('Make', style: AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _selectedMakeId,
                isExpanded: true,
                hint: const Text('Select Make'),
                items: _makes.map((m) => DropdownMenuItem<int>(
                  value: m['id'] as int,
                  child: Text(m['name'] ?? ''),
                )).toList(),
                onChanged: (v) {
                  setState(() => _selectedMakeId = v);
                  if (v != null) _loadModels(v);
                },
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // Model Dropdown
          Text('Model', style: AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.inputFill,
              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
              border: Border.all(color: AppColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: _selectedModelId,
                isExpanded: true,
                hint: const Text('Select Model'),
                items: _models.map((m) => DropdownMenuItem<int>(
                  value: m['id'] as int,
                  child: Text(m['name'] ?? ''),
                )).toList(),
                onChanged: (v) => setState(() => _selectedModelId = v),
              ),
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          // Plate & Year
          TextField(
            controller: _plateCtrl,
            decoration: _inputDecor('Plate Number *'),
          ),
          const SizedBox(height: AppDimensions.md),
          TextField(
            controller: _yearCtrl,
            keyboardType: TextInputType.number,
            decoration: _inputDecor('Year (Optional)'),
          ),
          const SizedBox(height: AppDimensions.lg),
          
          AppButton(
            label: 'Save Vehicle',
            isLoading: _saving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecor(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
    filled: true,
    fillColor: AppColors.inputFill,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      borderSide: BorderSide(color: AppColors.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  );
}
