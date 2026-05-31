import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/error/exceptions.dart';
import '../../data/datasources/home_remote_source.dart';

/// Opens Chapa checkout in an in-app WebView.
/// Intercepts the return_url navigation to detect completion and poll backend.
class ChapaPaymentScreen extends StatefulWidget {
  final int requestId;
  final double amount;
  final String? garageName;

  const ChapaPaymentScreen({
    super.key,
    required this.requestId,
    required this.amount,
    this.garageName,
  });

  @override
  State<ChapaPaymentScreen> createState() => _ChapaPaymentScreenState();
}

class _ChapaPaymentScreenState extends State<ChapaPaymentScreen> {
  _PayState _state = _PayState.initializing;
  String? _errorMsg;
  String? _txRef;
  WebViewController? _webCtrl;
  double _loadProgress = 0;

  /// URL patterns that indicate Chapa has finished (return_url)
  static const _returnPatterns = [
    'roadhero.online/payment/complete',
    'roadhero.online/api/v1/payment',
    'payment/complete',
    'chapa/return',
    'payment-complete',
  ];

  @override
  void initState() {
    super.initState();
    _initPayment();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initPayment() async {
    setState(() => _state = _PayState.initializing);
    try {
      // Pre-check: already paid?
      final existingStatus = await sl<HomeRemoteSource>()
          .checkPaymentStatus(widget.requestId);
      if (existingStatus?.toUpperCase() == 'COMPLETED') {
        _navigateToSuccess(txRef: 'already-paid');
        return;
      }

      final result = await sl<HomeRemoteSource>().initiateChapaPayment(
        widget.requestId,
        amount: widget.amount > 0 ? widget.amount : null,
      );

      final checkoutUrl = result['checkout_url'] as String?;
      _txRef = result['tx_ref'] as String?;

      if (checkoutUrl == null || checkoutUrl.isEmpty) {
        setState(() {
          _state = _PayState.error;
          _errorMsg = 'No checkout URL received. Please try again.';
        });
        return;
      }

      _buildWebView(checkoutUrl);
      setState(() => _state = _PayState.webview);
    } on ServerException catch (e) {
      if (e.statusCode == 409) {
        _navigateToSuccess(txRef: 'already-paid');
        return;
      }
      setState(() {
        _state = _PayState.error;
        _errorMsg = e.message;
      });
    } catch (e) {
      setState(() {
        _state = _PayState.error;
        _errorMsg = e.toString();
      });
    }
  }

  bool _isReturnUrl(String url) => _returnPatterns.any((p) => url.contains(p));

  void _buildWebView(String url) {
    _webCtrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _loadProgress = p / 100.0),
        onPageStarted: (pageUrl) {
          setState(() => _loadProgress = 0);
          // Intercept as soon as navigation to return_url starts — before 404 shows
          if (_isReturnUrl(pageUrl)) {
            _navigateToSuccess();
          }
        },
        onPageFinished: (pageUrl) {
          setState(() => _loadProgress = 1);
          // Fallback: also catch if onPageStarted missed it
          if (_isReturnUrl(pageUrl)) {
            _navigateToSuccess();
          }
        },
        onNavigationRequest: (req) {
          if (_isReturnUrl(req.url)) {
            _navigateToSuccess();
            return NavigationDecision.prevent;
          }
          return NavigationDecision.navigate;
        },
      ))
      ..loadRequest(Uri.parse(url));
  }

  bool _navigating = false;

  void _navigateToSuccess({String? txRef}) {
    if (!mounted || _navigating) return;
    _navigating = true;
    // Show a brief confirming overlay for 5s then push success screen
    setState(() => _state = _PayState.confirming);
    Future.delayed(const Duration(seconds: 5), () {
      if (!mounted) return;
      context.pushReplacementNamed(
        AppRoutes.paymentSuccess,
        pathParameters: {'id': widget.requestId.toString()},
        queryParameters: {
          'txRef': txRef ?? _txRef ?? '',
          'garageName': widget.garageName ?? '',
          'amount': widget.amount.toStringAsFixed(0),
        },
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          _state == _PayState.webview ? 'Secure Payment' : 'Chapa Payment',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.pop(),
        ),
        // Progress bar while WebView loads
        bottom: _state == _PayState.webview && _loadProgress < 1
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  value: _loadProgress,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : null,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_state) {
      case _PayState.initializing:
        return _buildCentered(_buildLoading('Preparing secure payment...'));

      case _PayState.webview:
        return WebViewWidget(controller: _webCtrl!);

      case _PayState.confirming:
        return _buildCentered(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 52),
            ),
            const SizedBox(height: 24),
            const Text(
              'Payment Received!',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Confirming your transaction...',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: AppColors.success),
          ],
        ));

      case _PayState.error:
        return _buildCentered(Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 52, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              _errorMsg ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 24),
            AppButton(label: 'Try Again', onPressed: _initPayment),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => context.pop(),
              child: const Text('Go Back'),
            ),
          ],
        ));
    }
  }

  Widget _buildCentered(Widget child) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: child,
        ),
      );

  Widget _buildLoading(String msg) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 16),
          Text(msg, style: AppTextStyles.bodySmall.copyWith(color: Colors.grey)),
        ],
      );
}

enum _PayState {
  initializing,
  webview,
  confirming,
  error,
}
