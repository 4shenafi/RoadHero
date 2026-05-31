import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Temporary floating OTP card — shows the OTP from the backend response
/// for 15 seconds with auto-dismiss. Used until SMS integration is complete.
class TempOtpOverlay {
  static OverlayEntry? _entry;
  static Timer? _timer;

  static void show(BuildContext context, String otp) {
    dismiss();
    _entry = OverlayEntry(
      builder: (_) => _TempOtpCard(
        otp: otp,
        onDismiss: dismiss,
      ),
    );
    Overlay.of(context).insert(_entry!);
    _timer = Timer(const Duration(seconds: 15), dismiss);
  }

  static void dismiss() {
    _timer?.cancel();
    _timer = null;
    _entry?.remove();
    _entry = null;
  }
}

class _TempOtpCard extends StatefulWidget {
  final String otp;
  final VoidCallback onDismiss;
  const _TempOtpCard({required this.otp, required this.onDismiss});

  @override
  State<_TempOtpCard> createState() => _TempOtpCardState();
}

class _TempOtpCardState extends State<_TempOtpCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;
  int _remaining = 15;
  Timer? _countdown;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slide = Tween(begin: const Offset(0, -1.2), end: Offset.zero).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();

    _countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining--);
      if (_remaining <= 0) _dismiss();
    });
  }

  void _dismiss() {
    _countdown?.cancel();
    _ctrl.reverse().then((_) => widget.onDismiss());
  }

  @override
  void dispose() {
    _countdown?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.of(context).padding.top + 12,
      left: 20,
      right: 20,
      child: FadeTransition(
        opacity: _fade,
        child: SlideTransition(
          position: _slide,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
              decoration: BoxDecoration(
                gradient: AppColors.darkCard,
                borderRadius: BorderRadius.circular(16),
                boxShadow: AppColors.elevatedShadows,
              ),
              child: Row(
                children: [
                  // Icon
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.sms_outlined, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  // Content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Your OTP: ',
                              style: AppTextStyles.bodySM.copyWith(
                                color: Colors.white.withValues(alpha: 0.6),
                                fontSize: 11,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: widget.otp));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('OTP copied!'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: Text(
                                widget.otp,
                                style: AppTextStyles.headlineMD.copyWith(
                                  color: Colors.white,
                                  letterSpacing: 4,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(Icons.copy, size: 14, color: Colors.white.withValues(alpha: 0.4)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Temp — until SMS is integrated  ·  ${_remaining}s',
                          style: AppTextStyles.bodySM.copyWith(
                            color: Colors.white.withValues(alpha: 0.35),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Close button
                  IconButton(
                    icon: Icon(Icons.close, size: 18, color: Colors.white.withValues(alpha: 0.5)),
                    onPressed: _dismiss,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
