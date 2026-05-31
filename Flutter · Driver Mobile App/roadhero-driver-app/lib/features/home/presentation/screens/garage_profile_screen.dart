import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/error_view.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/provider_model.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../bloc/provider_profile_cubit.dart';
import 'request_details_screen.dart';

class GarageProfileScreen extends StatelessWidget {
  final ProviderModel provider;
  const GarageProfileScreen({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ProviderProfileCubit(sl<HomeRemoteSource>())
        ..loadProfile(provider.id, preview: provider),
      child: _GarageProfileView(provider: provider),
    );
  }
}

class _GarageProfileView extends StatefulWidget {
  final ProviderModel provider;
  const _GarageProfileView({required this.provider});

  @override
  State<_GarageProfileView> createState() => _GarageProfileViewState();
}

class _GarageProfileViewState extends State<_GarageProfileView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isFavorite = false;
  bool _loadingFavorite = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_handleTabChange);
    _checkFavorite();
    
    // Load spare parts immediately for the first tab
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProviderProfileCubit>().loadSpareParts(widget.provider.id);
    });
  }

  Future<void> _checkFavorite() async {
    try {
      final faves = await sl<HomeRemoteSource>().getFavorites();
      if (mounted) {
        setState(() {
          _isFavorite = faves.any((p) => p.id == widget.provider.id);
          _loadingFavorite = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingFavorite = false);
    }
  }

  Future<void> _toggleFavorite() async {
    setState(() => _isFavorite = !_isFavorite);
    try {
      if (_isFavorite) {
        await sl<HomeRemoteSource>().addFavorite(widget.provider.id);
      } else {
        await sl<HomeRemoteSource>().removeFavorite(widget.provider.id);
      }
    } catch (_) {
      // Revert if failed
      if (mounted) setState(() => _isFavorite = !_isFavorite);
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    super.dispose();
  }

  void _handleTabChange() {
    if (_tabController.indexIsChanging) return;
    final cubit = context.read<ProviderProfileCubit>();
    if (_tabController.index == 0) {
      cubit.loadSpareParts(widget.provider.id);
    } else if (_tabController.index == 1) {
      cubit.loadReviews(widget.provider.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProviderProfileCubit, ProviderProfileState>(
      builder: (context, state) {
        final loaded = state.provider;
        final p = loaded != null 
          ? ProviderModel(
              id: loaded.id,
              businessName: loaded.businessName,
              rating: loaded.rating ?? widget.provider.rating,
              reviewCount: loaded.reviewCount ?? widget.provider.reviewCount,
              isOnline: loaded.isOnline,
              isVerified: loaded.isVerified,
              distanceKm: loaded.distanceKm ?? widget.provider.distanceKm,
              latitude: loaded.latitude ?? widget.provider.latitude,
              longitude: loaded.longitude ?? widget.provider.longitude,
              serviceTypes: loaded.serviceTypes.isNotEmpty ? loaded.serviceTypes : widget.provider.serviceTypes,
              specialties: loaded.specialties.isNotEmpty ? loaded.specialties : widget.provider.specialties,
              phone: loaded.phone ?? widget.provider.phone,
              address: loaded.address ?? widget.provider.address,
            )
          : widget.provider;
        return Scaffold(
          backgroundColor: Colors.white,
          body: Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverAppBar(
                    expandedHeight: 180,
                    pinned: true,
                    backgroundColor: AppColors.background,
                    elevation: 0,
                    flexibleSpace: _buildPremiumBanner(p),
                    leading: _buildCircleAction(
                      Icons.arrow_back,
                      () => context.pop(),
                    ),
                    actions: [
                      if (!_loadingFavorite)
                        Padding(
                          padding: const EdgeInsets.only(right: AppDimensions.screenPadding),
                          child: _buildCircleAction(
                            _isFavorite ? Icons.favorite : Icons.favorite_border,
                            _toggleFavorite,
                            color: _isFavorite ? AppColors.error : AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(32),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 140),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.businessName, style: AppTextStyles.h2),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _buildBadge(
                                Icons.verified,
                                "Verified",
                                AppColors.primary,
                              ),
                              const SizedBox(width: 8),
                              _buildBadge(
                                Icons.star,
                                "Expert",
                                Colors.grey.shade600,
                              ),
                            ],
                          ),
                          // Service chips displayed inline
                          if (p.serviceTypes.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: p.serviceTypes.map((svc) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: _serviceColor(svc).withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(_serviceIcon(svc), size: 13, color: _serviceColor(svc)),
                                      const SizedBox(width: 4),
                                      Text(svc, style: AppTextStyles.bodySM.copyWith(fontSize: 11, color: _serviceColor(svc), fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          const SizedBox(height: 24),
                          TabBar(
                            controller: _tabController,
                            isScrollable: true,
                            tabAlignment: TabAlignment.start,
                            indicatorColor: AppColors.primary,
                            labelColor: AppColors.primary,
                            unselectedLabelColor: Colors.grey,
                            tabs: const [
                              Tab(text: "Spare Parts"),
                              Tab(text: "Reviews"),
                              Tab(text: "Info"),
                            ],
                          ),
                          const SizedBox(height: 24),
                          AnimatedBuilder(
                            animation: _tabController,
                            builder: (context, _) =>
                                _buildTabContent(p, state),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: AppButton(
                            label: 'Book',
                            variant: AppButtonVariant.secondary,
                            onPressed: () => context.pushNamed(
                              AppRoutes.appointmentBooking,
                              extra: p,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: AppButton(
                            label: 'Emergency',
                            onPressed: () => context.pushNamed(
                              AppRoutes.requestDetails,
                              extra: p,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabContent(ProviderModel p, ProviderProfileState state) {
    switch (_tabController.index) {
      case 0:
        return state.loadingParts
            ? const Center(child: CircularProgressIndicator())
            : state.spareParts.isEmpty
                ? const EmptyView(title: "No parts listed")
                : Column(
                    children: state.spareParts
                        .map((part) => _buildSparePartItem(part))
                        .toList(),
                  );
      case 1:
        return _buildReviewsView(p, state);
      case 2:
        return Column(
          children: [
            AppCard(
              padding: const EdgeInsets.all(16),
              shadows: AppColors.elevatedShadows,
              child: Column(
                children: [
                  _infoRow(Icons.phone_outlined, 'Phone', p.phone ?? 'Not provided'),
                  const Divider(height: 24),
                  _infoRow(Icons.location_on_outlined, 'Address', p.address ?? 'Not listed'),
                  if (p.specialties.isNotEmpty) ...[
                    const Divider(height: 24),
                    _infoRow(Icons.auto_awesome, 'Specialties', p.specialties.join(', ')),
                  ],
                  const Divider(height: 24),
                  _infoRow(
                    p.isOnline ? Icons.wifi : Icons.wifi_off,
                    'Status',
                    p.isOnline ? 'Online Now' : 'Offline',
                  ),
                ],
              ),
            ),
          ],
        );
      default:
        return const SizedBox();
    }
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.bodySM.copyWith(color: AppColors.textHint, fontSize: 11)),
              const SizedBox(height: 2),
              Text(value, style: AppTextStyles.labelMD.copyWith(fontSize: 13)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSparePartItem(Map<String, dynamic> part) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        onTap: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: AppColors.surface,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            builder: (ctx) => _buildPartDetailSheet(part),
          );
        },
        padding: const EdgeInsets.all(16),
        shadows: AppColors.elevatedShadows,
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.settings_suggest, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    part['name'] ?? 'Part',
                    style: AppTextStyles.labelMD,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "${part['price'] ?? '0'} ETB",
                    style: AppTextStyles.bodySM.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            Icon(Icons.open_in_new, color: AppColors.primary.withValues(alpha: 0.5), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPartDetailSheet(Map<String, dynamic> part) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(4))),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Container(
                  width: 50, height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.settings_suggest, color: AppColors.primary, size: 26),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(part['name'] ?? 'Spare Part', style: AppTextStyles.h2),
                      Text("Available in inventory", style: AppTextStyles.bodySM.copyWith(color: AppColors.success)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.surfaceVariant, borderRadius: BorderRadius.circular(16)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Estimated Price", style: AppTextStyles.labelMD),
                  Text("${part['price'] ?? '0'} ETB", style: AppTextStyles.h3.copyWith(color: AppColors.primary)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Please inquire directly with the garage to confirm real-time stock availability, exact compatibility for your vehicle, and labor/fitting costs. Final price is subject to inspection.",
              style: AppTextStyles.bodySM.copyWith(color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Close Details',
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumBanner(ProviderModel provider) {
    if (provider.serviceTypes.isEmpty && provider.specialties.isEmpty) {
      return Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      );
    }

    final categories = provider.serviceTypes.isNotEmpty 
        ? provider.serviceTypes 
        : provider.specialties;
        
    final mainCategory = categories.first;
    final otherCategories = categories.skip(1).toList();

    return FlexibleSpaceBar(
      background: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 24),
            Container(
               padding: const EdgeInsets.all(12),
               decoration: BoxDecoration(
                 color: Colors.white.withValues(alpha: 0.1),
                 shape: BoxShape.circle,
               ),
               child: Icon(_serviceIcon(mainCategory), size: 32, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              mainCategory,
              style: AppTextStyles.h2.copyWith(color: Colors.white, fontSize: 20),
              textAlign: TextAlign.center,
            ),
            if (otherCategories.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6, runSpacing: 6,
                alignment: WrapAlignment.center,
                children: otherCategories.take(4).map((svc) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(svc, style: AppTextStyles.bodySM.copyWith(color: Colors.white, fontSize: 11)),
                )).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Helper: map service name to icon
  static IconData _serviceIcon(String service) {
    final s = service.toLowerCase();
    if (s.contains('tow')) return Icons.local_shipping;
    if (s.contains('tire') || s.contains('tyre')) return Icons.album_outlined;
    if (s.contains('fuel') || s.contains('gas')) return Icons.local_gas_station;
    if (s.contains('battery') || s.contains('jump')) return Icons.battery_charging_full;
    if (s.contains('paint') || s.contains('body')) return Icons.format_paint;
    if (s.contains('exhaust')) return Icons.air;
    if (s.contains('ac') || s.contains('air')) return Icons.ac_unit;
    if (s.contains('turbo')) return Icons.speed;
    if (s.contains('wash') || s.contains('clean')) return Icons.water_drop;
    return Icons.build;
  }

  // Helper: map service name to color
  static Color _serviceColor(String service) {
    final s = service.toLowerCase();
    if (s.contains('tow')) return AppColors.primaryDark;
    if (s.contains('tire') || s.contains('tyre')) return AppColors.primaryLight;
    if (s.contains('fuel') || s.contains('gas')) return AppColors.info;
    if (s.contains('battery') || s.contains('jump')) return AppColors.warning;
    if (s.contains('paint') || s.contains('body')) return const Color(0xFF8B5CF6);
    if (s.contains('ac') || s.contains('air')) return const Color(0xFF06B6D4);
    if (s.contains('turbo')) return const Color(0xFFEF4444);
    return AppColors.primary;
  }

  Widget _buildReviewsView(ProviderModel p, ProviderProfileState state) {
    if (state.loadingReviews) {
      return const Center(child: CircularProgressIndicator());
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.star, color: AppColors.warning, size: 40),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${p.rating?.toStringAsFixed(1) ?? '0.0'}/5.0",
                  style: AppTextStyles.h2,
                ),
                Text(
                  "Based on ${p.reviewCount ?? 0} ratings",
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ],
        ),
        const Divider(height: 40),
        if (state.reviews.isEmpty)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text("No detailed reviews yet."),
            ),
          )
        else
          ...state.reviews.map((rev) => _buildReviewItem(rev)),
      ],
    );
  }

  Widget _buildReviewItem(Map<String, dynamic> rev) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  (rev['user_name'] ?? 'U')[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                rev['user_name'] ?? 'Verified User',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              const Spacer(),
              Row(
                children: List.generate(
                  5,
                  (index) => Icon(
                    Icons.star,
                    size: 12,
                    color: index < (rev['rating'] ?? 0)
                        ? AppColors.warning
                        : Colors.grey.shade300,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            rev['comment'] ?? 'No comment.',
            style: AppTextStyles.bodySmall.copyWith(
              color: Colors.black87,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircleAction(IconData icon, VoidCallback onTap, {Color color = Colors.black}) => Padding(
        padding: const EdgeInsets.all(8),
        child: CircleAvatar(
          backgroundColor: Colors.white,
          child: IconButton(
            icon: Icon(icon, color: color, size: 20),
            onPressed: onTap,
          ),
        ),
      );

  Widget _buildBadge(IconData icon, String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      );

  Widget _buildPriceItem(String t, String d, String p) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(d,
                      style:
                          const TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
            ),
            Text(
              p,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      );
}
