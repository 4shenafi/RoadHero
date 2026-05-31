import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/service_request_model.dart';

class AppointmentTrackingScreen extends StatefulWidget {
  final int requestId;
  final String garageName;
  const AppointmentTrackingScreen({
    super.key,
    required this.requestId,
    required this.garageName,
  });

  @override
  State<AppointmentTrackingScreen> createState() =>
      _AppointmentTrackingScreenState();
}

class _AppointmentTrackingScreenState
    extends State<AppointmentTrackingScreen> {
  ServiceRequestModel? _request;
  bool _loading = true;
  Timer? _pollTimer;

  static const _pollInterval = Duration(seconds: 10);

  @override
  void initState() {
    super.initState();
    _poll();
    _pollTimer = Timer.periodic(_pollInterval, (_) => _poll());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final r = await sl<HomeRemoteSource>().getRequestDetail(widget.requestId);
      if (!mounted) return;
      setState(() {
        _request = r;
        _loading = false;
      });
      final s = r.status.toUpperCase();
      if (s == 'CANCELLED' || s == 'REJECTED') _pollTimer?.cancel();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Appointment'),
        content: const Text('Are you sure you want to cancel this appointment?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await sl<HomeRemoteSource>().cancelRequest(widget.requestId);
      if (mounted) context.goNamed(AppRoutes.home);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to cancel. Try again.')),
        );
      }
    }
  }

  Future<void> _reschedule() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _RescheduleSheet(
        requestId: widget.requestId,
        onSuccess: () {
          Navigator.pop(ctx);
          _poll();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Appointment rescheduled successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final req = _request;
    final status = req?.status.toUpperCase() ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Appointment Status'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _poll,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : req == null
              ? _buildError()
              : RefreshIndicator(
                  onRefresh: _poll,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        // ── Status Header ──
                        _buildHeader(req),
                        const SizedBox(height: 20),

                        // ── 3-step Timeline ──
                        _buildTimeline(status),
                        const SizedBox(height: 20),

                        // ── Appointment info card ──
                        _buildInfoCard(req),
                        const SizedBox(height: 20),

                        // ── Payment card when COMPLETED ──
                        if (status == 'COMPLETED') ...[
                          _buildPaymentSection(req),
                          const SizedBox(height: 20),
                        ],

                        // ── Actions ──
                        if (status == 'PENDING' || status == 'ACCEPTED') ...[
                          AppButton(
                            label: 'Reschedule',
                            icon: Icons.calendar_month,
                            variant: AppButtonVariant.secondary,
                            onPressed: _reschedule,
                          ),
                          const SizedBox(height: 12),
                          AppButton(
                            label: 'Cancel Appointment',
                            icon: Icons.cancel_outlined,
                            variant: AppButtonVariant.secondary,
                            onPressed: _cancel,
                          ),
                        ],

                        if (status == 'CANCELLED' || status == 'REJECTED') ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.cancel, color: Colors.red.shade400),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    status == 'CANCELLED'
                                        ? 'This appointment was cancelled.'
                                        : 'This appointment was rejected.',
                                    style: TextStyle(color: Colors.red.shade700),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppButton(
                            label: 'Back to Home',
                            onPressed: () => context.goNamed(AppRoutes.home),
                          ),
                        ],

                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildError() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, size: 48, color: Colors.grey),
        const SizedBox(height: 12),
        const Text('Failed to load appointment', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 16),
        AppButton(label: 'Retry', onPressed: _poll),
      ],
    ),
  );

  Widget _buildHeader(ServiceRequestModel req) {
    final status = req.status.toUpperCase();
    final color = _statusColor(status);
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(_statusIcon(status), color: color, size: 32),
        ),
        const SizedBox(height: 12),
        Text(
          _statusLabel(status),
          style: AppTextStyles.h2.copyWith(color: color),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          _statusDescription(status),
          style: AppTextStyles.bodyMD.copyWith(color: AppColors.textSecondary),
          textAlign: TextAlign.center,
        ),
        if (req.scheduledTime != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_today, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  _formatDateTime(req.scheduledTime!),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ── 3-step appointment timeline ──
  static const _steps = ['ACCEPTED', 'IN_PROGRESS', 'COMPLETED'];
  static const _stepLabels = ['Confirmed', 'In Progress', 'Completed'];
  static const _stepIcons = [
    Icons.check_circle_outline,
    Icons.build_outlined,
    Icons.task_alt,
  ];

  Widget _buildTimeline(String status) {
    int currentStep = -1;
    if (status == 'PENDING') currentStep = -1;
    else if (status == 'ACCEPTED') currentStep = 0;
    else if (status == 'IN_PROGRESS') currentStep = 1;
    else if (status == 'COMPLETED') currentStep = 2;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: List.generate(_steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            // Connector line
            final stepIdx = i ~/ 2;
            final done = stepIdx < currentStep;
            return Expanded(
              child: Container(
                height: 3,
                color: done ? AppColors.success : Colors.grey.shade200,
              ),
            );
          }
          final stepIdx = i ~/ 2;
          final isDone = stepIdx < currentStep;
          final isCurrent = stepIdx == currentStep;
          final color = isDone
              ? AppColors.success
              : isCurrent
                  ? AppColors.primary
                  : Colors.grey.shade300;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDone || isCurrent ? 0.12 : 0.06),
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: isCurrent ? 2 : 1.5),
                ),
                child: Icon(
                  isDone ? Icons.check : _stepIcons[stepIdx],
                  size: 20,
                  color: color,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _stepLabels[stepIdx],
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                  color: isDone || isCurrent ? AppColors.textPrimary : AppColors.textHint,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildInfoCard(ServiceRequestModel req) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      children: [
        _row(Icons.store_outlined, 'Garage', widget.garageName),
        const Divider(height: 24),
        _row(Icons.build_outlined, 'Service', req.serviceType ?? '-'),
        const Divider(height: 24),
        _row(Icons.directions_car_outlined, 'Vehicle', req.vehicleName ?? '-'),
        if (req.description != null && req.description!.isNotEmpty) ...[
          const Divider(height: 24),
          _row(Icons.notes_outlined, 'Notes', req.description!),
        ],
        if (req.technicianName != null) ...[
          const Divider(height: 24),
          _row(Icons.person_outline, 'Technician', req.technicianName!),
        ],
      ],
    ),
  );

  Widget _buildPaymentSection(ServiceRequestModel req) {
    final alreadyPaid = req.paymentStatus?.toUpperCase() == 'COMPLETED';
    final amount = req.totalAmount;

    if (alreadyPaid) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.green.shade200),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, color: Colors.green.shade600),
            const SizedBox(width: 10),
            Text('Payment Completed',
                style: TextStyle(
                    color: Colors.green.shade700, fontWeight: FontWeight.w600)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.payment, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text('Payment Due',
                  style: AppTextStyles.labelMD.copyWith(color: AppColors.primary)),
            ],
          ),
          if (amount > 0) ...[
            const SizedBox(height: 12),
            Text(
              '${amount.toStringAsFixed(0)} ETB',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
          const SizedBox(height: 16),
          AppButton(
            label: 'Pay Now',
            icon: Icons.payment,
            onPressed: () => context.pushNamed(
              AppRoutes.chapaPayment,
              pathParameters: {'id': req.id.toString()},
              queryParameters: {
                'amount': amount.toStringAsFixed(0),
                'garageName': widget.garageName,
              },
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => _showCashPaymentDialog(req, amount),
              child: const Text('Pay with Cash'),
            ),
          ),
        ],
      ),
    );
  }

  void _showCashPaymentDialog(ServiceRequestModel req, double amount) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Cash Payment'),
        content: Text('Confirm cash payment of ${amount.toStringAsFixed(0)} ETB?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await sl<HomeRemoteSource>()
                    .confirmManualPayment(req.id, amount: amount);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Cash payment recorded.'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _poll();
                }
              } catch (_) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Failed to record payment.')),
                  );
                }
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: Colors.grey),
      const SizedBox(width: 10),
      Text(label,
          style: const TextStyle(color: Colors.grey, fontSize: 13)),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          textAlign: TextAlign.right,
        ),
      ),
    ],
  );

  String _formatDateTime(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final h = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final m = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}  $h:$m $ampm';
    } catch (_) {
      return iso;
    }
  }

  IconData _statusIcon(String s) => switch (s) {
    'PENDING' => Icons.hourglass_empty,
    'ACCEPTED' => Icons.check_circle_outline,
    'IN_PROGRESS' => Icons.build,
    'COMPLETED' => Icons.task_alt,
    'CANCELLED' => Icons.cancel,
    'REJECTED' => Icons.block,
    _ => Icons.calendar_today,
  };

  Color _statusColor(String s) => switch (s) {
    'PENDING' => AppColors.warning,
    'ACCEPTED' => AppColors.primary,
    'IN_PROGRESS' => Colors.blue,
    'COMPLETED' => AppColors.success,
    'CANCELLED' || 'REJECTED' => Colors.red,
    _ => AppColors.primary,
  };

  String _statusLabel(String s) => switch (s) {
    'PENDING' => 'Awaiting Confirmation',
    'ACCEPTED' => 'Appointment Confirmed',
    'IN_PROGRESS' => 'Service In Progress',
    'COMPLETED' => 'Service Completed',
    'CANCELLED' => 'Appointment Cancelled',
    'REJECTED' => 'Appointment Rejected',
    _ => s.replaceAll('_', ' '),
  };

  String _statusDescription(String s) => switch (s) {
    'PENDING' => 'Waiting for the garage to confirm your booking.',
    'ACCEPTED' => 'Your appointment is confirmed. Head to the garage on time.',
    'IN_PROGRESS' => 'Your vehicle is currently being serviced at the garage.',
    'COMPLETED' => 'Service is complete. Please proceed with payment.',
    'CANCELLED' => 'This appointment has been cancelled.',
    'REJECTED' => 'This appointment was rejected by the provider.',
    _ => '',
  };
}

// ── Reschedule Bottom Sheet ──────────────────────
class _RescheduleSheet extends StatefulWidget {
  final int requestId;
  final VoidCallback onSuccess;
  const _RescheduleSheet({required this.requestId, required this.onSuccess});

  @override
  State<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends State<_RescheduleSheet> {
  DateTime? _date;
  TimeOfDay? _time;
  bool _loading = false;

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 60)),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
            colorScheme:
                Theme.of(c).colorScheme.copyWith(primary: AppColors.primary)),
        child: child!,
      ),
    );
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
      builder: (c, child) => Theme(
        data: Theme.of(c).copyWith(
            colorScheme:
                Theme.of(c).colorScheme.copyWith(primary: AppColors.primary)),
        child: child!,
      ),
    );
    if (t != null && mounted) setState(() => _time = t);
  }

  Future<void> _submit() async {
    if (_date == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please pick a date')));
      return;
    }
    final time = _time ?? const TimeOfDay(hour: 9, minute: 0);
    final dt = DateTime(_date!.year, _date!.month, _date!.day, time.hour, time.minute);
    if (dt.isBefore(DateTime.now().add(const Duration(hours: 2)))) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Time must be at least 2 hours from now')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await sl<HomeRemoteSource>()
          .rescheduleRequest(widget.requestId, dt.toIso8601String());
      widget.onSuccess();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to reschedule. Try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Reschedule Appointment', style: AppTextStyles.h2),
          const SizedBox(height: 20),
          _selector(
            icon: Icons.calendar_today_outlined,
            label: _date != null
                ? '${_date!.day}/${_date!.month}/${_date!.year}'
                : 'Select new date',
            selected: _date != null,
            onTap: _pickDate,
          ),
          const SizedBox(height: 12),
          _selector(
            icon: Icons.access_time_outlined,
            label: _time != null ? _time!.format(context) : 'Select time (optional)',
            selected: _time != null,
            onTap: _pickTime,
          ),
          const SizedBox(height: 24),
          AppButton(
            label: 'Confirm Reschedule',
            isLoading: _loading,
            onPressed: _loading ? null : _submit,
          ),
        ],
      ),
    );
  }

  Widget _selector({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool selected,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected ? AppColors.primary : Colors.grey.shade300),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: selected ? AppColors.primary : Colors.grey),
              const SizedBox(width: 12),
              Text(label,
                  style: TextStyle(
                      color: selected ? Colors.black : Colors.grey.shade500,
                      fontSize: 14)),
            ],
          ),
        ),
      );
}
