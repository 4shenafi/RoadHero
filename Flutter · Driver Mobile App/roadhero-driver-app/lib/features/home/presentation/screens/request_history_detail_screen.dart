import 'package:flutter/material.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/localization/app_localizations.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/service_request_model.dart';

class RequestHistoryDetailScreen extends StatefulWidget {
  final int requestId;
  final bool paidOnArrival;
  const RequestHistoryDetailScreen({super.key, required this.requestId, this.paidOnArrival = false});

  @override
  State<RequestHistoryDetailScreen> createState() =>
      _RequestHistoryDetailScreenState();
}

class _RequestHistoryDetailScreenState
    extends State<RequestHistoryDetailScreen> {
  ServiceRequestModel? _request;
  bool _loading = true;
  bool _payLoading = false;
  bool _rebookLoading = false;
  double _resolvedAmount = 0.0;
  bool _localPaid = false;
  bool _paymentChecked = false;

  // Review state
  int _selectedRating = 0;
  final _commentCtrl = TextEditingController();
  bool _reviewLoading = false;
  bool _reviewSubmitted = false;
  int _existingRating = 0;
  String _existingComment = '';

  static const _quickTags = ['Fast', 'Professional', 'Friendly', 'Clean', 'Affordable'];
  final Set<String> _selectedTags = {};

  @override
  void initState() {
    super.initState();
    if (widget.paidOnArrival) _localPaid = true;
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await sl<HomeRemoteSource>().getRequestDetail(widget.requestId);
      double amount = r.totalAmount;
      if (amount <= 0) {
        final quoteId = r.quoteId;
        if (quoteId != null) {
          try {
            final q = await sl<HomeRemoteSource>().getQuoteDetail(quoteId);
            amount = q.totalAmount;
          } catch (_) {}
        }
        if (amount <= 0) {
          try {
            final q = await sl<HomeRemoteSource>().fetchQuoteForRequest(widget.requestId);
            if (q != null) amount = q.totalAmount;
          } catch (_) {}
        }
      }

      bool paid = _localPaid ||
          r.paymentStatus?.toUpperCase() == 'COMPLETED' ||
          r.paymentStatus?.toUpperCase() == 'PAID';

      // For COMPLETED requests: always do a dedicated payment check
      if (r.status.toUpperCase() == 'COMPLETED' && !paid) {
        final ps = await sl<HomeRemoteSource>().checkPaymentStatus(widget.requestId);
        if (ps?.toUpperCase() == 'COMPLETED' || ps?.toUpperCase() == 'PAID') {
          paid = true;
        }
      }

      // Load existing review if COMPLETED
      bool reviewed = false;
      int existingRating = 0;
      String existingComment = '';
      if (r.status.toUpperCase() == 'COMPLETED') {
        try {
          final rev = await sl<HomeRemoteSource>().getReview(widget.requestId);
          if (rev['already_submitted'] == true) {
            reviewed = true;
            existingRating = (rev['rating'] ?? 0) as int;
            existingComment = (rev['comment'] ?? '') as String;
          }
        } catch (_) {}
      }

      if (mounted) setState(() {
        _request = r;
        _resolvedAmount = amount;
        _loading = false;
        _localPaid = paid;
        _paymentChecked = true;
        _reviewSubmitted = reviewed;
        _existingRating = existingRating;
        _existingComment = existingComment;
      });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _paymentChecked = true; });
    }
  }

  Future<void> _submitReview() async {
    if (_selectedRating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a star rating.')),
      );
      return;
    }
    setState(() => _reviewLoading = true);
    try {
      await sl<HomeRemoteSource>().submitReview(
        widget.requestId,
        rating: _selectedRating,
        comment: _commentCtrl.text.trim(),
        tags: _selectedTags.toList(),
      );
      if (mounted) {
        setState(() {
          _reviewSubmitted = true;
          _existingRating = _selectedRating;
          _existingComment = _commentCtrl.text.trim();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thank you for your review!'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _reviewLoading = false);
    }
  }

  Future<void> _payCash() async {
    setState(() => _payLoading = true);
    try {
      await sl<HomeRemoteSource>().confirmManualPayment(widget.requestId);
      if (mounted) {
        setState(() => _localPaid = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cash payment recorded.'), backgroundColor: Colors.green),
        );
        _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _payLoading = false);
    }
  }

  Future<void> _rebook() async {
    setState(() => _rebookLoading = true);
    try {
      final newReq = await sl<HomeRemoteSource>().rebookRequest(widget.requestId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request rebooked!'), backgroundColor: Colors.green),
        );
        context.pushReplacementNamed(
          AppRoutes.tracking,
          pathParameters: {'id': newReq.id.toString()},
          queryParameters: {'garageName': newReq.providerName ?? 'Provider'},
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rebook failed: $e'), backgroundColor: AppColors.error),
        );
      }
    } finally {
      if (mounted) setState(() => _rebookLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _request;
    final quote = r?.quote;
    // Use the resolved amount (fetched including quote fallback in _load)
    final finalPrice = _resolvedAmount > 0
        ? _resolvedAmount
        : (quote?.totalAmount ?? r?.totalAmount ?? 0.0);
    final items = quote?.items ?? [];
    final status = r?.status.toUpperCase() ?? '';
    final isPaymentDone = _localPaid ||
        r?.paymentStatus?.toUpperCase() == 'COMPLETED' ||
        r?.paymentStatus?.toUpperCase() == 'PAID';
    final isCancelledOrRejected = status == 'CANCELLED' || status == 'REJECTED';
    final isScheduledPending = (r?.isScheduled == true) && status == 'PENDING';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.tr('service_invoice')),
        elevation: 0,
        centerTitle: true,
      ),
      body: (_loading || !_paymentChecked)
          ? const Center(child: CircularProgressIndicator())
          : r == null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(AppLocalizations.tr('error_generic'),
                      style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () { setState(() => _loading = true); _load(); },
                    icon: const Icon(Icons.refresh),
                    label: Text(AppLocalizations.tr('retry')),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (isPaymentDone) ...[
                    // ── PAID STATE: badge + review, no invoice ──
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.check_circle, color: Colors.green.shade600, size: 16),
                              const SizedBox(width: 6),
                              Text('Payment Completed',
                                  style: TextStyle(color: Colors.green.shade700,
                                      fontWeight: FontWeight.w600, fontSize: 13)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(r.providerName ?? 'Garage',
                            style: AppTextStyles.caption.copyWith(color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildReviewSection(r),
                  ] else ...[
                    // ── UNPAID STATE: full invoice + payment buttons ──
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Text(r.providerName ?? "Garage", style: AppTextStyles.h2),
                          ),
                          Center(
                            child: Text(r.createdAt?.substring(0, 10) ?? "",
                                style: AppTextStyles.caption),
                          ),
                          const Divider(height: 40),
                          const Text("Request Details",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 12),
                          _row("Main Service", r.serviceType ?? "Repair"),
                          _row("Vehicle", r.vehicleName ?? "Car"),
                          _row("Status", r.status),
                          if (r.address != null && r.address!.isNotEmpty)
                            _row("Incident Location", r.address!),
                          if (r.description != null && r.description!.isNotEmpty)
                            _row("Issue Description", r.description!),
                          if (r.technicianName != null)
                            _row("Technician", r.technicianName!),
                          const Divider(height: 40),
                          const Text("Items & Labor",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          const SizedBox(height: 12),
                          if (items.isEmpty)
                            const Text("No itemized breakdown available.",
                                style: TextStyle(color: Colors.grey, fontSize: 13))
                          else
                            ...items.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text('${item.description} (x${item.quantity})',
                                        style: const TextStyle(fontSize: 13, color: Colors.black87)),
                                  ),
                                  Text("${item.lineTotal.toStringAsFixed(0)} ETB",
                                      style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            )),
                          const Divider(height: 40),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(AppLocalizations.tr('total'),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              Text("${finalPrice.toStringAsFixed(0)} ETB",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 22,
                                      color: AppColors.primary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // ─── Payment buttons (COMPLETED + unpaid only) ──
                    if (status == 'COMPLETED') ...[
                      const SizedBox(height: 32),
                      Text("Select Payment Method", style: AppTextStyles.label),
                      const SizedBox(height: 16),
                      AppButton(
                        label: AppLocalizations.tr('pay_with_chapa'),
                        icon: Icons.account_balance_wallet_outlined,
                        onPressed: () => context.pushNamed(
                          AppRoutes.chapaPayment,
                          pathParameters: {'id': widget.requestId.toString()},
                          queryParameters: {
                            'amount': finalPrice.toStringAsFixed(0),
                            'garageName': r.providerName ?? 'Garage',
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppButton(
                        label: AppLocalizations.tr('pay_with_cash'),
                        variant: AppButtonVariant.secondary,
                        isLoading: _payLoading,
                        onPressed: _payLoading ? null : _payCash,
                      ),
                    ],
                  ],

                  // ─── Rebook Button (CANCELLED/REJECTED) ────
                  if (isCancelledOrRejected) ...[
                    const SizedBox(height: 32),
                    AppButton(
                      label: AppLocalizations.tr('rebook'),
                      icon: Icons.replay,
                      isLoading: _rebookLoading,
                      onPressed: _rebookLoading ? null : _rebook,
                    ),
                  ],

                  // ─── Reschedule Button (Scheduled + PENDING) ──
                  if (isScheduledPending) ...[
                    const SizedBox(height: 32),
                    AppButton(
                      label: AppLocalizations.tr('reschedule'),
                      icon: Icons.calendar_month,
                      variant: AppButtonVariant.secondary,
                      onPressed: () async {
                        final newTime = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now().add(const Duration(hours: 3)),
                          firstDate: DateTime.now().add(const Duration(hours: 2)),
                          lastDate: DateTime.now().add(const Duration(days: 30)),
                        );
                        if (newTime == null || !mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.now(),
                        );
                        if (time == null || !mounted) return;
                        final dt = DateTime(newTime.year, newTime.month, newTime.day, time.hour, time.minute);
                        try {
                          await sl<HomeRemoteSource>().rescheduleRequest(
                            widget.requestId, dt.toIso8601String(),
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Rescheduled!'), backgroundColor: Colors.green),
                            );
                            _load();
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Reschedule failed: $e'), backgroundColor: AppColors.error),
                            );
                          }
                        }
                      },
                    ),
                  ],

                  const SizedBox(height: 40),
                  TextButton(
                    onPressed: () => context.goNamed(AppRoutes.home),
                    child: Text(
                      AppLocalizations.tr('back_to_home'),
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildReviewSection(ServiceRequestModel r) {
    if (_reviewSubmitted) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your Review', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            Row(
              children: List.generate(5, (i) => Icon(
                i < _existingRating ? Icons.star : Icons.star_border,
                color: Colors.amber, size: 28,
              )),
            ),
            if (_existingComment.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(_existingComment, style: const TextStyle(color: Colors.black87, fontSize: 13)),
            ],
            const SizedBox(height: 8),
            const Text('Thank you for your feedback!',
                style: TextStyle(color: Colors.green, fontSize: 12)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rate ${r.providerName ?? "the Service"}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 4),
          const Text('How was your experience?',
              style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 16),
          // Stars
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final star = i + 1;
              return GestureDetector(
                onTap: () => setState(() => _selectedRating = star),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Icon(
                    _selectedRating >= star ? Icons.star : Icons.star_border,
                    color: Colors.amber, size: 36,
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          // Quick tags
          Wrap(
            spacing: 8, runSpacing: 6,
            children: _quickTags.map((tag) {
              final selected = _selectedTags.contains(tag);
              return GestureDetector(
                onTap: () => setState(() =>
                    selected ? _selectedTags.remove(tag) : _selectedTags.add(tag)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary.withValues(alpha: 0.1) : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected ? AppColors.primary : Colors.grey.shade300,
                    ),
                  ),
                  child: Text(tag,
                      style: TextStyle(
                        fontSize: 12,
                        color: selected ? AppColors.primary : Colors.grey.shade600,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                      )),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          // Comment
          TextField(
            controller: _commentCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'Add a comment (optional)...',
              hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
              filled: true,
              fillColor: Colors.grey.shade50,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade200),
              ),
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              label: 'Submit Review',
              icon: Icons.send_rounded,
              isLoading: _reviewLoading,
              onPressed: _reviewLoading ? null : _submitReview,
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String l, String v) => Padding(
    padding: const EdgeInsets.only(bottom: 8.0),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l, style: const TextStyle(color: Colors.grey)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            v,
            style: const TextStyle(fontWeight: FontWeight.bold),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    ),
  );
}
