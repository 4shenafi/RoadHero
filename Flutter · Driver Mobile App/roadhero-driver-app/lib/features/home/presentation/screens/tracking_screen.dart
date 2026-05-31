import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/service_request_model.dart';
import '../../data/models/quote_model.dart';
import '../bloc/tracking_cubit.dart';

class TrackingScreen extends StatelessWidget {
  final int requestId;
  final String garageName;
  const TrackingScreen({
    super.key,
    required this.requestId,
    required this.garageName,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TrackingCubit(
        requestId: requestId,
        remote: sl<HomeRemoteSource>(),
      )..startTracking(),
      child: _TrackingView(requestId: requestId, garageName: garageName),
    );
  }
}

class _TrackingView extends StatelessWidget {
  final int requestId;
  final String garageName;
  const _TrackingView({required this.requestId, required this.garageName});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Live Tracking'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<TrackingCubit>().refresh(),
          ),
        ],
      ),
      body: BlocConsumer<TrackingCubit, TrackingState>(
        listener: (context, state) {
          // No longer auto-navigate on completed — show Pay Now on screen
          if (state.status == TrackingStatus.cancelled) {
            context.goNamed(AppRoutes.home);
          }
          if (state.error != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.error!),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state.status == TrackingStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == TrackingStatus.error && state.request == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.error ?? 'Something went wrong'),
                  const SizedBox(height: 16),
                  AppButton(
                    label: 'Retry',
                    onPressed: () => context.read<TrackingCubit>().refresh(),
                  ),
                ],
              ),
            );
          }

          final req = state.request;
          if (req == null) return const SizedBox.shrink();
          final upperStatus = req.status.toUpperCase();

          return RefreshIndicator(
            onRefresh: () => context.read<TrackingCubit>().refresh(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _buildStatusHeader(req),
                  const SizedBox(height: 16),
                  _buildStatusMessage(upperStatus),

                  // ── ACTION CARDS (top, above timeline) ──
                  // Quote review — shown before timeline so it's immediately visible
                  if (_needsQuoteReview(upperStatus, req.quote?.status)) ...[
                    const SizedBox(height: 16),
                    if (req.quote != null)
                      _QuoteReviewCard(
                        quote: req.quote!,
                        isLoading: state.quoteActionLoading,
                        onApprove: () => context.read<TrackingCubit>().approveQuote(),
                        onReject: () => _showRejectSheet(context),
                      )
                    else
                      _buildQuoteLoadingCard(),
                  ],

                  // Payment due — shown before timeline when job is complete
                  if (upperStatus == 'COMPLETED') ...[
                    const SizedBox(height: 16),
                    _buildPaymentSection(context, req),
                  ],

                  const SizedBox(height: 20),
                  _buildStatusTimeline(upperStatus),
                  const SizedBox(height: 16),
                  _buildInfoSection(req),

                  // ETA display
                  if (req.etaMinutes != null &&
                      (upperStatus == 'ACCEPTED' || upperStatus == 'EN_ROUTE')) ...[
                    const SizedBox(height: 12),
                    _buildEtaCard(req.etaMinutes!),
                  ],

                  // Technician card
                  if (req.technicianName != null &&
                      upperStatus != 'PENDING') ...[
                    const SizedBox(height: 12),
                    _buildTechnicianCard(req),
                  ],

                  // Cancel button for PENDING
                  if (upperStatus == 'PENDING') ...[
                    const SizedBox(height: 24),
                    AppButton(
                      label: 'Cancel Request',
                      variant: AppButtonVariant.secondary,
                      icon: Icons.cancel_outlined,
                      onPressed: () => _showCancelConfirm(context),
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Quote review logic ────────────────────────
  static const _activeStatuses = {
    'PENDING', 'ACCEPTED', 'EN_ROUTE', 'ARRIVED',
    'DIAGNOSING', 'QUOTE_PENDING', 'QUOTE_ACCEPTED', 'IN_PROGRESS',
  };

  bool _needsQuoteReview(String upperStatus, String? quoteStatus) {
    if (!_activeStatuses.contains(upperStatus)) return false;
    if (upperStatus == 'QUOTE_PENDING') return true;
    final qs = quoteStatus?.toUpperCase();
    return qs == 'SENT' || qs == 'REVISED';
  }

  // ─── Status Header ─────────────────────────────
  Widget _buildStatusHeader(ServiceRequestModel req) {
    final iconData = _statusIcon(req.status.toUpperCase());
    final color = _statusColor(req.status.toUpperCase());

    return Column(
      children: [
        Container(
          width: 70,
          height: 70,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(iconData, color: color, size: 30),
        ),
        const SizedBox(height: 16),
        Text(
          req.status.replaceAll('_', ' '),
          style: AppTextStyles.h2.copyWith(color: color),
        ),
        Text("Garage: $garageName", style: AppTextStyles.bodySmall),
      ],
    );
  }

  Widget _buildStatusMessage(String status) {
    final msg = _statusDescription(status);
    return Text(
      msg,
      style: AppTextStyles.bodyMD.copyWith(color: AppColors.textSecondary),
      textAlign: TextAlign.center,
    );
  }

  // ─── Status Timeline ───────────────────────────
  static const _timelineStatuses = [
    'PENDING', 'ACCEPTED', 'EN_ROUTE', 'ARRIVED',
    'DIAGNOSING', 'QUOTE_PENDING', 'QUOTE_ACCEPTED', 'IN_PROGRESS', 'COMPLETED',
  ];

  /// Normalise statuses not directly in the list to the nearest equivalent index.
  static const _timelineAliases = <String, String>{
    'ON_THE_WAY': 'EN_ROUTE',
  };

  Widget _buildStatusTimeline(String currentStatus) {
    final resolved = _timelineAliases[currentStatus] ?? currentStatus;
    final currentIdx = _timelineStatuses.indexOf(resolved);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Timeline',
            style: AppTextStyles.labelMD.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),
          ...List.generate(_timelineStatuses.length, (i) {
            final s = _timelineStatuses[i];
            final isDone = i < currentIdx;
            final isCurrent = i == currentIdx;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    isDone
                        ? Icons.check_circle
                        : isCurrent
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                    size: 18,
                    color: isDone
                        ? AppColors.success
                        : isCurrent
                            ? AppColors.primary
                            : AppColors.disabled,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    s.replaceAll('_', ' '),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                      color: isDone || isCurrent ? AppColors.textPrimary : AppColors.textHint,
                    ),
                  ),
                  if (isCurrent) ...[
                    const SizedBox(width: 6),
                    const Text('← Current',
                        style: TextStyle(fontSize: 10, color: AppColors.primary)),
                  ],
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ─── Payment Section ─────────────────────────────
  Widget _buildPaymentSection(BuildContext context, ServiceRequestModel req) {
    final alreadyPaid = req.paymentStatus?.toUpperCase() == 'COMPLETED';
    final amount = req.totalAmount > 0
        ? req.totalAmount
        : (req.quote?.totalAmount ?? 0.0);

    if (alreadyPaid) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.success.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: 10),
            Text('Payment Completed',
                style: AppTextStyles.labelMD.copyWith(color: AppColors.success)),
          ],
        ),
      );
    }

    final items = req.quote?.items ?? [];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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

          // Itemized breakdown
          if (items.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: item.itemType == 'PART'
                          ? Colors.orange.withValues(alpha: 0.15)
                          : AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item.itemType,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: item.itemType == 'PART' ? Colors.orange.shade700 : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${item.quantity}x ${item.description}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Text(
                    '${item.lineTotal.toStringAsFixed(0)} ETB',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )),
            const Divider(height: 8),
          ],

          if (amount > 0) ...[
            const SizedBox(height: 6),
            Center(
              child: Text(
                '${amount.toStringAsFixed(0)} ETB',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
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
                'garageName': req.providerName ?? 'Garage',
              },
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => context.pushNamed(
                AppRoutes.requestHistoryDetail,
                pathParameters: {'id': req.id.toString()},
              ),
              child: const Text('View Invoice'),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Info Section ──────────────────────────────
  Widget _buildInfoSection(ServiceRequestModel req) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      children: [
        _row("Service", req.serviceType ?? "-"),
        const Divider(height: 24),
        _row("Vehicle", req.vehicleName ?? "-"),
        if (req.description != null && req.description!.isNotEmpty) ...[
          const Divider(height: 24),
          _row("Issue", req.description!),
        ],
      ],
    ),
  );

  Widget _buildEtaCard(double etaMinutes) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        const Icon(Icons.access_time, color: AppColors.primary, size: 20),
        const SizedBox(width: 12),
        Text(
          'ETA: ${etaMinutes.toInt()} minutes',
          style: AppTextStyles.labelMD,
        ),
      ],
    ),
  );

  Widget _buildQuoteLoadingCard() => Builder(
    builder: (context) => Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(Icons.description_outlined, color: AppColors.warning, size: 40),
          const SizedBox(height: 12),
          Text(
            'Quote Received',
            style: AppTextStyles.headlineMD.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 8),
          const Text(
            'The technician has submitted a quote for your review. '
            'Loading quote details...',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Refresh'),
            onPressed: () => context.read<TrackingCubit>().refresh(),
          ),
        ],
      ),
    ),
  );

  Widget _buildTechnicianCard(ServiceRequestModel req) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: Colors.grey.shade100),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.person, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Technician', style: TextStyle(color: Colors.grey, fontSize: 11)),
              Text(
                req.technicianName ?? 'Assigned',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
        if (req.technicianPhone != null)
          IconButton(
            icon: const Icon(Icons.phone, color: AppColors.primary),
            onPressed: () {},
          ),
      ],
    ),
  );

  Widget _row(String l, String v) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(l, style: const TextStyle(color: Colors.grey)),
      const SizedBox(width: 16),
      Flexible(
        child: Text(v, style: const TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.right),
      ),
    ],
  );

  // ─── Dialogs ───────────────────────────────────
  void _showCancelConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Request'),
        content: const Text('Are you sure you want to cancel this request?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<TrackingCubit>().cancelRequest();
            },
            child: const Text('Yes, Cancel', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showRejectSheet(BuildContext context) {
    final reasonCtrl = TextEditingController();
    final counterCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reject Quote', style: AppTextStyles.h2),
            const SizedBox(height: 16),
            TextField(
              controller: reasonCtrl,
              decoration: const InputDecoration(
                labelText: 'Reason for rejection *',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: counterCtrl,
              decoration: const InputDecoration(
                labelText: 'Counter offer (ETB, optional)',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Submit Rejection',
              onPressed: () {
                if (reasonCtrl.text.trim().isEmpty) return;
                Navigator.pop(ctx);
                context.read<TrackingCubit>().rejectQuote(
                  reason: reasonCtrl.text.trim(),
                  counterOffer: double.tryParse(counterCtrl.text.trim()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────
  IconData _statusIcon(String status) => switch (status) {
    'PENDING' => Icons.hourglass_empty,
    'ACCEPTED' => Icons.check_circle_outline,
    'EN_ROUTE' => Icons.directions_car,
    'ARRIVED' => Icons.location_on,
    'DIAGNOSING' => Icons.search,
    'QUOTE_PENDING' => Icons.receipt_long,
    'QUOTE_ACCEPTED' => Icons.thumb_up_alt_outlined,
    'IN_PROGRESS' => Icons.build,
    'COMPLETED' => Icons.check_circle,
    'CANCELLED' => Icons.cancel,
    'REJECTED' => Icons.block,
    _ => Icons.car_repair,
  };

  Color _statusColor(String status) => switch (status) {
    'PENDING' => AppColors.warning,
    'ACCEPTED' || 'EN_ROUTE' => AppColors.primary,
    'ARRIVED' || 'DIAGNOSING' => Colors.blue,
    'QUOTE_PENDING' => AppColors.warning,
    'QUOTE_ACCEPTED' || 'IN_PROGRESS' => AppColors.primary,
    'COMPLETED' => AppColors.success,
    'CANCELLED' || 'REJECTED' => Colors.red,
    _ => AppColors.primary,
  };

  String _statusDescription(String status) => switch (status) {
    'PENDING' => 'Searching for nearby providers...',
    'ACCEPTED' => 'A provider has accepted your request!',
    'EN_ROUTE' => 'Technician is on the way to your location.',
    'ARRIVED' => 'Technician has arrived. Inspecting your vehicle.',
    'DIAGNOSING' => 'Diagnosis in progress...',
    'QUOTE_PENDING' => 'A quote is ready for your review.',
    'QUOTE_ACCEPTED' => 'Quote approved. Work is about to begin.',
    'IN_PROGRESS' => 'Repair in progress...',
    'COMPLETED' => 'Job complete!',
    'CANCELLED' => 'This request was cancelled.',
    'REJECTED' => 'This request was rejected.',
    _ => 'Processing your request...',
  };
}

// ─── Quote Review Card ───────────────────────────
class _QuoteReviewCard extends StatelessWidget {
  final QuoteModel quote;
  final bool isLoading;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _QuoteReviewCard({
    required this.quote,
    required this.isLoading,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3), width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long, color: AppColors.warning),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Quote Ready for Review',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              if (quote.expiresAt != null)
                _ExpiryCountdown(expiresAt: quote.expiresAt!),
            ],
          ),
          if (quote.notes != null && quote.notes!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(quote.notes!, style: const TextStyle(color: Colors.grey, fontSize: 13)),
          ],
          const Divider(height: 24),

          // Parts section
          if (quote.parts.isNotEmpty) ...[
            _buildSectionHeader('Parts', Icons.settings),
            ...quote.parts.map(_buildLineItem),
            _buildSectionSubtotal(quote.partsTotal),
            const SizedBox(height: 12),
          ],

          // Labor section
          if (quote.labor.isNotEmpty) ...[
            _buildSectionHeader('Labor', Icons.build),
            ...quote.labor.map(_buildLineItem),
            _buildSectionSubtotal(quote.laborTotal),
            const SizedBox(height: 12),
          ],

          // Fees section
          if (quote.fees.isNotEmpty) ...[
            _buildSectionHeader('Fees', Icons.receipt),
            ...quote.fees.map(_buildLineItem),
            const SizedBox(height: 12),
          ],

          const Divider(height: 24),

          // Grand total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(
                '${quote.totalAmount.toStringAsFixed(0)} ETB',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Action buttons
          AppButton(
            label: 'Approve Quote',
            isLoading: isLoading,
            onPressed: isLoading ? null : onApprove,
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: isLoading ? null : onReject,
              child: const Text('Reject Quote', style: TextStyle(color: Colors.red)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 6),
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      ],
    ),
  );

  Widget _buildLineItem(QuoteItemModel item) => Padding(
    padding: const EdgeInsets.only(bottom: 6, left: 22),
    child: Row(
      children: [
        Expanded(
          child: Text(
            '${item.description} (x${item.quantity})',
            style: const TextStyle(fontSize: 13),
          ),
        ),
        Text(
          '${item.lineTotal.toStringAsFixed(0)} ETB',
          style: const TextStyle(fontSize: 13),
        ),
      ],
    ),
  );

  Widget _buildSectionSubtotal(double total) => Padding(
    padding: const EdgeInsets.only(left: 22, top: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          'Subtotal: ${total.toStringAsFixed(0)} ETB',
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: Colors.grey),
        ),
      ],
    ),
  );
}

// ─── Expiry Countdown ────────────────────────────
class _ExpiryCountdown extends StatefulWidget {
  final String expiresAt;
  const _ExpiryCountdown({required this.expiresAt});

  @override
  State<_ExpiryCountdown> createState() => _ExpiryCountdownState();
}

class _ExpiryCountdownState extends State<_ExpiryCountdown> {
  late final DateTime _expiry;

  @override
  void initState() {
    super.initState();
    _expiry = DateTime.tryParse(widget.expiresAt) ?? DateTime.now().add(const Duration(hours: 1));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: Stream.periodic(const Duration(seconds: 1)),
      builder: (context, _) {
        final remaining = _expiry.difference(DateTime.now());
        if (remaining.isNegative) {
          return const Text('Expired', style: TextStyle(color: Colors.red, fontSize: 11));
        }
        final mins = remaining.inMinutes;
        final secs = remaining.inSeconds % 60;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: remaining.inMinutes < 5 ? Colors.red.shade50 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${mins}m ${secs}s',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: remaining.inMinutes < 5 ? Colors.red : Colors.grey.shade700,
            ),
          ),
        );
      },
    );
  }
}
