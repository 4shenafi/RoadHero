import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../bloc/home_cubit.dart';
import '../bloc/request_cubit.dart';

class HomeTab extends StatefulWidget {
  final VoidCallback onExploreTap;
  final VoidCallback onAiTap;
  final void Function(int serviceTypeId)? onServiceTap;
  final int unreadCount;

  const HomeTab({
    super.key,
    required this.onExploreTap,
    required this.onAiTap,
    this.onServiceTap,
    this.unreadCount = 0,
  });

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final MapController _mapController = MapController();
  LatLng _currentPosition = const LatLng(AppConfig.defaultLat, AppConfig.defaultLng);

  // Stagger animations
  late AnimationController _animCtrl;
  late Animation<double> _fadeMap;
  late Animation<Offset> _slideMap;
  late Animation<double> _fadeBanner;
  late Animation<Offset> _slideBanner;
  late Animation<double> _fadeGrid;
  late Animation<Offset> _slideGrid;
  late Animation<double> _fadeAi;
  late Animation<Offset> _slideAi;

  // Sparkle rotation for AI banner
  late AnimationController _sparkleCtrl;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    // Stagger: map → banner → grid → ai
    _fadeMap    = CurvedAnimation(parent: _animCtrl, curve: const Interval(0.0, 0.35, curve: Curves.easeOut));
    _slideMap   = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.0, 0.35, curve: Curves.easeOut)));
    _fadeBanner = CurvedAnimation(parent: _animCtrl, curve: const Interval(0.15, 0.50, curve: Curves.easeOut));
    _slideBanner= Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.15, 0.50, curve: Curves.easeOut)));
    _fadeGrid   = CurvedAnimation(parent: _animCtrl, curve: const Interval(0.30, 0.70, curve: Curves.easeOut));
    _slideGrid  = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.30, 0.70, curve: Curves.easeOut)));
    _fadeAi     = CurvedAnimation(parent: _animCtrl, curve: const Interval(0.50, 1.0, curve: Curves.easeOut));
    _slideAi    = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(CurvedAnimation(parent: _animCtrl, curve: const Interval(0.50, 1.0, curve: Curves.easeOut)));
    _animCtrl.forward();

    // Continuous sparkle spin
    _sparkleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _loadLocation();
    context.read<HomeCubit>().loadDashboard();
    context.read<RequestCubit>().loadRequests();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<RequestCubit>().refresh();
    }
  }

  Future<void> _onRefresh() async {
    await Future.wait([
      context.read<HomeCubit>().loadDashboard(),
      context.read<RequestCubit>().refresh(),
    ]);
  }

  Future<void> _loadLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
      final pos = await Geolocator.getCurrentPosition();
      setState(() => _currentPosition = LatLng(pos.latitude, pos.longitude));
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _animCtrl.dispose();
    _sparkleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        return RefreshIndicator(
          onRefresh: _onRefresh,
          color: AppColors.primary,
          child: Column(
            children: [
              // Header — fixed height
              _buildHeader(state),

              // Scrollable stub needed by RefreshIndicator — use LayoutBuilder
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      // NeverScrollable so content never actually scrolls;
                      // physics stays scrollable type so RefreshIndicator works.
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: Container(
                          color: AppColors.background,
                          child: Column(
                            children: [
                              // Map — flexible, takes remaining space after fixed widgets
                              Expanded(
                                flex: 5,
                                child: FadeTransition(
                                  opacity: _fadeMap,
                                  child: SlideTransition(position: _slideMap, child: _buildMapPreview()),
                                ),
                              ),
                              // Active request banner — intrinsic height
                              FadeTransition(
                                opacity: _fadeBanner,
                                child: SlideTransition(position: _slideBanner, child: _buildActiveRequestBanner()),
                              ),
                              // Service grid — fixed 2 rows
                              FadeTransition(
                                opacity: _fadeGrid,
                                child: SlideTransition(position: _slideGrid, child: _buildServicesSection(state)),
                              ),
                              // AI banner — intrinsic height
                              FadeTransition(
                                opacity: _fadeAi,
                                child: SlideTransition(position: _slideAi, child: _buildAiBanner()),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── HEADER ─────────────────────────────────────────
  Widget _buildHeader(HomeState state) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.xl, MediaQuery.of(context).padding.top + 20,
        AppDimensions.xl, AppDimensions.lg,
      ),
      decoration: const BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.read<HomeCubit>().greeting,
                      style: AppTextStyles.bodySM.copyWith(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      state.user?.fullName ?? 'Driver',
                      style: AppTextStyles.headlineMD.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              // Notification bell
              GestureDetector(
                onTap: () => context.pushNamed(AppRoutes.notifications),
                child: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.glassFill,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.glassBorder, width: 1),
                  ),
                  child: Center(
                    child: widget.unreadCount > 0
                        ? Badge(
                            label: Text(widget.unreadCount.toString()),
                            backgroundColor: AppColors.error,
                            child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
                          )
                        : const Icon(Icons.notifications_outlined, color: Colors.white, size: 20),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),
          // Frosted search bar
          GestureDetector(
            onTap: widget.onExploreTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.glassFill,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.glassBorder, width: 1),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: Colors.white.withValues(alpha: 0.6), size: 20),
                  const SizedBox(width: 12),
                  Text(
                    'Find a garage near you...',
                    style: AppTextStyles.bodyMD.copyWith(
                      color: Colors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── MAP PREVIEW ────────────────────────────────────
  Widget _buildMapPreview() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: AppCard(
        padding: EdgeInsets.zero,
        borderRadius: BorderRadius.circular(20),
        shadows: AppColors.elevatedShadows,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: double.infinity,
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _currentPosition,
                initialZoom: AppConfig.defaultZoom,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                TileLayer(
                  urlTemplate: AppConfig.mapTileUrl,
                  userAgentPackageName: AppConfig.mapUserAgent,
                ),
                MarkerLayer(markers: [
                  Marker(
                    point: _currentPosition,
                    width: 36, height: 36,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: AppColors.glowShadow,
                      ),
                      child: const Icon(Icons.my_location, color: Colors.white, size: 16),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── ACTIVE REQUEST STRIP ───────────────────────────
  Widget _buildActiveRequestBanner() {
    return BlocBuilder<RequestCubit, RequestState>(
      builder: (context, reqState) {
        final hasRequest = reqState.active.isNotEmpty;
        final req = hasRequest ? reqState.active.first : null;
        
        if (hasRequest) {
          // ── Active request banner
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: AppCard(
              onTap: () => context.pushNamed(
                AppRoutes.tracking,
                pathParameters: {'id': req!.id.toString()},
                queryParameters: {'garageName': req.providerName ?? 'Garage'},
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              color: AppColors.primaryDark,
              border: Border.all(color: Colors.transparent),
              shadows: AppColors.glowShadow,
              child: Row(
                children: [
                  // Pulsing green dot
                  Container(
                    width: 10, height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: AppColors.success.withValues(alpha: 0.5), blurRadius: 8),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          req!.providerName ?? 'Active Request',
                          style: AppTextStyles.labelMD.copyWith(color: Colors.white, fontSize: 13),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Provider is ${req.status.replaceAll("_", " ")}',
                          style: AppTextStyles.bodySM.copyWith(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: Colors.white70, size: 20),
                ],
              ),
            ),
          );
        }

        // ── No active request → friendly CTA
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: AppCard(
            onTap: widget.onExploreTap,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            color: AppColors.surfaceVariant,
            border: Border.all(color: AppColors.border),
            child: Row(
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.search, color: AppColors.primary, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No active request',
                        style: AppTextStyles.labelMD.copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Find a garage and request service',
                        style: AppTextStyles.bodySM.copyWith(color: AppColors.textHint, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Explore →',
                  style: AppTextStyles.bodySM.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── SERVICES 2x2 GRID OF CARDS ─────────────────────
  Widget _buildServicesSection(HomeState state) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _serviceCard(Icons.build_rounded, 'Repair', 'General Repair', AppColors.primary, state, 0),
              const SizedBox(width: 12),
              _serviceCard(Icons.local_shipping_rounded, 'Towing', 'Towing Service', AppColors.primaryDark, state, 1),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _serviceCard(Icons.album_rounded, 'Tire', 'Flat Tire Fix', AppColors.primaryLight, state, 2),
              const SizedBox(width: 12),
              _serviceCard(Icons.local_gas_station_rounded, 'Fuel', 'Fuel Delivery', AppColors.info, state, 3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _serviceCard(IconData icon, String name, String subtitle, Color color, HomeState state, int index) {
    return Expanded(
      child: AppCard(
        onTap: () {
          if (widget.onServiceTap != null && state.serviceTypes.isNotEmpty) {
            widget.onServiceTap!(state.serviceTypes.length > index
                ? state.serviceTypes[index]['id'] ?? (index + 1)
                : index + 1);
          } else {
            widget.onExploreTap();
          }
        },
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 32, height: 32,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 8),
                Text(name, style: AppTextStyles.labelMD.copyWith(fontSize: 14, fontWeight: FontWeight.bold)),
                const Spacer(),
                Icon(Icons.chevron_right, size: 16, color: color.withValues(alpha: 0.5)),
              ],
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(subtitle, style: AppTextStyles.bodySM.copyWith(fontSize: 11, color: AppColors.textPrimary.withValues(alpha: 0.6))),
            ),
          ],
        ),
      ),
    );
  }

  // ─── AI BANNER ──────────────────────────────────────
  Widget _buildAiBanner() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: AppCard(
        onTap: widget.onAiTap,
        color: AppColors.primaryDark,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: Border.all(color: Colors.transparent),
        shadows: AppColors.glowShadow,
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text('AI Virtual Mechanic', style: AppTextStyles.labelMD.copyWith(color: Colors.white, fontSize: 13)),
                      const SizedBox(width: 6),
                      RotationTransition(
                        turns: _sparkleCtrl,
                        child: Icon(Icons.auto_awesome, color: Colors.amberAccent.withValues(alpha: 0.9), size: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Get instant diagnosis & support',
                    style: AppTextStyles.bodySM.copyWith(color: Colors.white.withValues(alpha: 0.65), fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, color: Colors.white.withValues(alpha: 0.4), size: 14),
          ],
        ),
      ),
    );
  }
}
