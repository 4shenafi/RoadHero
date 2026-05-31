import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/routes/app_router.dart';

class PaymentSuccessScreen extends StatefulWidget {
  final int requestId;
  final String amount;
  final String txRef;
  final String garageName;

  const PaymentSuccessScreen({
    super.key,
    required this.requestId,
    required this.amount,
    required this.txRef,
    required this.garageName,
  });

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleCtrl;
  late Animation<double> _scaleAnim;
  Timer? _autoNavTimer;
  int _countdown = 15;

  @override
  void initState() {
    super.initState();
    _scaleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnim = CurvedAnimation(parent: _scaleCtrl, curve: Curves.elasticOut);
    _scaleCtrl.forward();

    // Auto-navigate to home after countdown
    _autoNavTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() => _countdown--);
      if (_countdown <= 0) {
        t.cancel();
        context.goNamed(AppRoutes.home);
      }
    });
  }

  @override
  void dispose() {
    _scaleCtrl.dispose();
    _autoNavTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),

              // Animated success icon
              ScaleTransition(
                scale: _scaleAnim,
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle,
                    color: AppColors.success,
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 32),

              Text(
                'Payment Successful!',
                style: AppTextStyles.h2.copyWith(color: AppColors.success),
              ),
              const SizedBox(height: 8),
              Text(
                'Your payment to ${widget.garageName} has been processed.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 32),

              // Amount card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Amount Paid',
                      style: TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.amount} ETB',
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                    if (widget.txRef.isNotEmpty &&
                        widget.txRef != 'already-paid') ...[
                      const SizedBox(height: 8),
                      Text(
                        'Ref: ${widget.txRef}',
                        style: const TextStyle(color: Colors.grey, fontSize: 11),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Request #${widget.requestId}',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),

              const Spacer(),

              AppButton(
                label: 'Rate Service',
                icon: Icons.star_outline,
                onPressed: () {
                  _autoNavTimer?.cancel();
                  context.goNamed(
                    AppRoutes.requestHistoryDetail,
                    pathParameters: {'id': widget.requestId.toString()},
                    queryParameters: {'paid': 'true'},
                  );
                },
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  _autoNavTimer?.cancel();
                  context.goNamed(AppRoutes.home);
                },
                child: Text(
                  'Back to Home ($_countdown)',
                  style: const TextStyle(color: Colors.grey),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
