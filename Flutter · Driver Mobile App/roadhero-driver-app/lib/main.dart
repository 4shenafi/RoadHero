import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import 'core/di/injection_container.dart';
import 'core/localization/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_text_styles.dart';
import 'core/routes/app_router.dart';
import 'core/services/deep_link_service.dart';
import 'core/widgets/app_button.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/home/presentation/bloc/home_cubit.dart';
import 'features/home/presentation/bloc/providers_cubit.dart';
import 'features/home/presentation/bloc/request_cubit.dart';
import 'features/home/data/datasources/home_remote_source.dart';
import 'features/home/data/models/service_request_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  await DeepLinkService.instance.init();
  runApp(const RoadHeroApp());
}

class RoadHeroApp extends StatefulWidget {
  const RoadHeroApp({super.key});

  @override
  State<RoadHeroApp> createState() => _RoadHeroAppState();
}

class _RoadHeroAppState extends State<RoadHeroApp> with WidgetsBindingObserver {
  late final GoRouter _router;
  Timer? _enforcementTimer;
  bool _modalShowing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _router = AppRouter.buildRouter(sl<AuthBloc>());

    sl<AuthBloc>().stream.listen((state) {
      if (state is Authenticated) {
        _startPolling();
      } else if (state is Unauthenticated) {
        _stopPolling();
      }
    });

    if (sl<AuthBloc>().state is Authenticated) {
      _startPolling();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        sl<AuthBloc>().state is Authenticated) {
      _checkAndEnforce();
    }
  }

  void _startPolling() {
    _enforcementTimer?.cancel();
    _enforcementTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _checkAndEnforce(),
    );
    // Immediate first check
    Future.delayed(const Duration(seconds: 2), _checkAndEnforce);
  }

  void _stopPolling() {
    _enforcementTimer?.cancel();
    _enforcementTimer = null;
    _modalShowing = false;
  }

  Future<void> _checkAndEnforce() async {
    if (_modalShowing) return;
    try {
      // Check active requests for pending quotes
      final active = await sl<HomeRemoteSource>().getRequests(statusGroup: 'active');
      for (final listReq in active) {
        final req = await sl<HomeRemoteSource>().getRequestDetail(listReq.id);
        final upper = req.status.toUpperCase();
        final hasQuote = req.quote != null;
        final quoteStatus = req.quote?.status.toUpperCase();
        final quotePending = upper == 'QUOTE_PENDING' ||
            (hasQuote && (quoteStatus == 'SENT' || quoteStatus == 'REVISED'));
        if (quotePending && hasQuote) {
          _showEnforcementModal(_EnforcementType.quote, req);
          return;
        }
      }

      // Check recent history for unpaid completed requests (last 5 only)
      final history = await sl<HomeRemoteSource>().getRequests(statusGroup: 'history');
      for (final listReq in history.take(5)) {
        if (listReq.status.toUpperCase() != 'COMPLETED') continue;
        final ps = listReq.paymentStatus?.toUpperCase();
        // Already paid — skip
        if (ps == 'COMPLETED') continue;
        // No payment or still pending — enforce
        if (ps == null || ps == 'PENDING' || ps.isEmpty) {
          final req = await sl<HomeRemoteSource>().getRequestDetail(listReq.id);
          final reqPs = req.paymentStatus?.toUpperCase();
          if (reqPs != 'COMPLETED') {
            _showEnforcementModal(_EnforcementType.payment, req);
            return;
          }
        }
      }
    } catch (_) {}
  }

  void _showEnforcementModal(_EnforcementType type, ServiceRequestModel req) {
    final ctx = _router.routerDelegate.navigatorKey.currentContext;
    if (ctx == null || _modalShowing) return;

    // Don't show if already on tracking/payment screen for this request
    final uri = GoRouterState.of(ctx).uri.toString();
    if (uri.contains('/tracking/${req.id}') ||
        uri.contains('/pay/${req.id}') ||
        uri.contains('/payment-success/${req.id}')) return;

    _modalShowing = true;
    showModalBottomSheet(
      context: ctx,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EnforcementSheet(
        type: type,
        request: req,
        onAction: () {
          _modalShowing = false;
          if (type == _EnforcementType.quote) {
            _router.pushNamed(
              AppRoutes.tracking,
              pathParameters: {'id': req.id.toString()},
              queryParameters: {'garageName': req.providerName ?? 'Garage'},
            );
          } else {
            final amount = (req.totalAmount > 0
                    ? req.totalAmount
                    : req.quote?.totalAmount ?? 0.0)
                .toStringAsFixed(0);
            _router.pushNamed(
              'chapaPayment',
              pathParameters: {'id': req.id.toString()},
              queryParameters: {
                'amount': amount,
                'garageName': req.providerName ?? 'Garage',
              },
            );
          }
        },
        onDismiss: () => _modalShowing = false,
      ),
    ).whenComplete(() => _modalShowing = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _enforcementTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AuthBloc>()),
        BlocProvider(create: (_) => sl<HomeCubit>()),
        BlocProvider(
          create: (_) => sl<RequestCubit>()..startPolling(),
        ),
        BlocProvider(create: (_) => sl<ProvidersCubit>()),
      ],
      child: ValueListenableBuilder<String>(
        valueListenable: LanguageNotifier(),
        builder: (context, lang, child) {
          return MaterialApp.router(
            key: ValueKey(lang),
            title: 'RoadHero',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            routerConfig: _router,
          );
        },
      ),
    );
  }
}

// ─── Enforcement types ──────────────────────────────
enum _EnforcementType { quote, payment }

// ─── Blocking enforcement sheet ─────────────────────
class _EnforcementSheet extends StatelessWidget {
  final _EnforcementType type;
  final ServiceRequestModel request;
  final VoidCallback onAction;
  final VoidCallback onDismiss;

  const _EnforcementSheet({
    required this.type,
    required this.request,
    required this.onAction,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isQuote = type == _EnforcementType.quote;
    final quote = request.quote;
    final amount = request.totalAmount > 0
        ? request.totalAmount
        : (quote?.totalAmount ?? 0.0);

    return PopScope(
      canPop: false,
      child: Container(
        margin: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.25),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              child: Column(
                children: [
                  // Icon
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: (isQuote ? AppColors.warning : AppColors.primary)
                          .withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isQuote ? Icons.receipt_long : Icons.payment,
                      size: 36,
                      color: isQuote ? AppColors.warning : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Title
                  Text(
                    isQuote ? 'Quote Awaiting Approval' : 'Payment Required',
                    style: AppTextStyles.h2.copyWith(fontSize: 20),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),

                  // Description
                  Text(
                    isQuote
                        ? 'The technician at ${request.providerName ?? "Garage"} has submitted a quote for your review.\n\nPlease approve or reject to continue.'
                        : 'Your service with ${request.providerName ?? "Garage"} is complete.\n\nPlease complete payment to close the job.',
                    style: AppTextStyles.bodyMD
                        .copyWith(color: AppColors.textSecondary, height: 1.5),
                    textAlign: TextAlign.center,
                  ),

                  // Amount pill
                  if (amount > 0) ...[
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${amount.toStringAsFixed(0)} ETB',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 32),

                  // CTA button
                  AppButton(
                    label: isQuote ? 'Review Quote' : 'Pay Now',
                    icon: isQuote ? Icons.visibility : Icons.payment,
                    onPressed: () {
                      Navigator.of(context).pop();
                      onAction();
                    },
                  ),
                  const SizedBox(height: 12),

                  // Snooze — only allowed for payment, not quote
                  if (!isQuote)
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onDismiss();
                      },
                      child: Text(
                        'Remind me later',
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
