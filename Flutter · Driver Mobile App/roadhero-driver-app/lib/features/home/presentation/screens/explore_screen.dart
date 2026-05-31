import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/models/provider_model.dart';
import '../bloc/home_cubit.dart';
import '../bloc/providers_cubit.dart';
import 'garage_profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  final int? preFilterServiceTypeId;
  const ExploreScreen({super.key, this.preFilterServiceTypeId});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  LatLng _position = const LatLng(9.02497, 38.74689);

  bool _preFilterApplied = false;

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_preFilterApplied && widget.preFilterServiceTypeId != null) {
      _preFilterApplied = true;
      // Apply the pre-filter from the Home screen service tap
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          context.read<ProvidersCubit>().filterByServiceType(widget.preFilterServiceTypeId);
        }
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLocation() async {
    try {
      final lastPos = await Geolocator.getLastKnownPosition();
      if (lastPos != null) {
        _position = LatLng(lastPos.latitude, lastPos.longitude);
      }
      _loadProviders();

      final currentPos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 3),
      );
      _position = LatLng(currentPos.latitude, currentPos.longitude);
      _loadProviders();
    } catch (_) {
      _loadProviders();
    }
  }

  void _loadProviders() {
    context.read<ProvidersCubit>().loadProviders(
          lat: _position.latitude,
          lng: _position.longitude,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Explore Garages'), elevation: 0),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterBar(),
          Expanded(
            child: BlocBuilder<ProvidersCubit, ProvidersState>(
              builder: (context, state) {
                if (state.status == ProvidersStatus.loading) {
                  return const SkeletonList();
                }
                if (state.status == ProvidersStatus.error) {
                  return ErrorView(
                    message: state.error ?? 'Connection slow. Tap to retry.',
                    onRetry: _loadProviders,
                  );
                }
                return _buildListView(state.filtered);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search garages...',
                hintStyle: AppTextStyles.bodySM.copyWith(color: AppColors.textHint),
                prefixIcon: const Icon(Icons.search, color: AppColors.textHint),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          context.read<ProvidersCubit>().search('');
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surfaceVariant,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (val) {
                context.read<ProvidersCubit>().search(val);
                setState(() {});
              },
            ),
          ),
          const SizedBox(width: 8),
          ActionChip(
            label: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.tune, size: 14, color: AppColors.textPrimary),
                const SizedBox(width: 4),
                const Text('Filters', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
              ],
            ),
            onPressed: () {
              final cubit = context.read<ProvidersCubit>();
              final homeState = context.read<HomeCubit>().state;
              _showFilterSheet(context, cubit, homeState);
            },
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: Colors.grey.shade300)),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context, ProvidersCubit cubit, HomeState homeState) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FilterSheet(cubit: cubit, homeState: homeState),
    );
  }

  Widget _buildFilterBar() {
    return BlocBuilder<ProvidersCubit, ProvidersState>(
      builder: (context, provState) {
        final cubit = context.read<ProvidersCubit>();
        final hasActiveFilters = provState.query.isNotEmpty ||
            provState.selectedServiceTypeId != null ||
            provState.onlineOnly != null ||
            (provState.sortBy.isNotEmpty && provState.sortBy != 'distance');

        if (!hasActiveFilters) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Selected Sort
                if (provState.sortBy.isNotEmpty && provState.sortBy != 'distance')
                   Padding(
                     padding: const EdgeInsets.only(right: 6),
                     child: Chip(
                       label: Text('Sort: ${provState.sortBy == 'rating' ? 'Highest Rated' : 'A-Z'}', style: const TextStyle(fontSize: 12)),
                       backgroundColor: AppColors.surfaceVariant,
                       visualDensity: VisualDensity.compact,
                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide.none),
                       deleteIcon: const Icon(Icons.close, size: 14),
                       onDeleted: () => cubit.setSortBy('distance'),
                     ),
                   ),

                // Selected Online
                if (provState.onlineOnly == true)
                   Padding(
                     padding: const EdgeInsets.only(right: 6),
                     child: Chip(
                       label: const Text('Online Only', style: TextStyle(fontSize: 12)),
                       backgroundColor: AppColors.success.withValues(alpha: 0.1),
                       visualDensity: VisualDensity.compact,
                       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.success)),
                       deleteIcon: const Icon(Icons.close, size: 14, color: AppColors.success),
                       onDeleted: () => cubit.toggleOnlineOnly(),
                     ),
                   ),

                // Selected Service
                BlocBuilder<HomeCubit, HomeState>(
                  builder: (context, homeState) {
                     if (provState.selectedServiceTypeId == null) return const SizedBox();
                     final svc = homeState.serviceTypes.firstWhere(
                       (s) => s['id'] == provState.selectedServiceTypeId, 
                       orElse: () => <String, dynamic>{}, // explicit cast to match Map<String,dynamic> default
                     );
                     if (svc.isEmpty) return const SizedBox();
                     return Padding(
                       padding: const EdgeInsets.only(right: 6),
                       child: Chip(
                         label: Text(svc['name'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
                         backgroundColor: AppColors.primary,
                         visualDensity: VisualDensity.compact,
                         shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide.none),
                         deleteIcon: const Icon(Icons.close, size: 14, color: Colors.white),
                         onDeleted: () => cubit.filterByServiceType(null),
                       ),
                     );
                  }
                ),

                if (hasActiveFilters)
                  ActionChip(
                    label: const Text('Clear Filters', style: TextStyle(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w600)),
                    onPressed: () {
                      _searchCtrl.clear();
                      cubit.clearFilters();
                    },
                    backgroundColor: AppColors.error.withValues(alpha: 0.1),
                    side: BorderSide.none,
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildListView(List<ProviderModel> providers) {
    if (providers.isEmpty) {
      return const EmptyView(title: 'No garages found');
    }
    return RefreshIndicator(
      onRefresh: () async => _loadProviders(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: providers.length,
        itemBuilder: (context, i) {
          final p = providers[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              onTap: () => context.pushNamed(AppRoutes.garageProfile, extra: p),
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48, height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.store_outlined, color: AppColors.primary, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                p.businessName,
                                style: AppTextStyles.labelMD.copyWith(fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (p.isVerified)
                              const Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(Icons.verified, color: AppColors.primary, size: 16),
                              ),
                            const SizedBox(width: 8),
                            StatusBadge.online(p.isOnline),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.star_rounded, size: 14, color: AppColors.warning),
                            const SizedBox(width: 3),
                            Text(
                              '${p.rating?.toStringAsFixed(1) ?? '0.0'} (${p.reviewCount ?? 0})',
                              style: AppTextStyles.bodySM.copyWith(fontSize: 12),
                            ),
                            const SizedBox(width: 14),
                            const Icon(Icons.place_outlined, size: 14, color: AppColors.textHint),
                            const SizedBox(width: 2),
                            Text(
                              '${p.distanceKm?.toStringAsFixed(1) ?? '?'} km',
                              style: AppTextStyles.bodySM.copyWith(fontSize: 12, color: AppColors.textHint),
                            ),
                          ],
                        ),
                        if (p.address != null && p.address!.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            p.address!,
                            style: AppTextStyles.bodySM.copyWith(fontSize: 11, color: AppColors.textHint),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        if (p.serviceTypes.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6, runSpacing: 4,
                            children: p.serviceTypes.take(3).map((s) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                s,
                                style: AppTextStyles.bodySM.copyWith(
                                  fontSize: 10,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final ProvidersCubit cubit;
  final HomeState homeState;
  const _FilterSheet({required this.cubit, required this.homeState});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
     return BlocBuilder<ProvidersCubit, ProvidersState>(
       bloc: widget.cubit,
       builder: (context, provState) {
         return Container(
           height: MediaQuery.of(context).size.height * 0.55,
           padding: const EdgeInsets.only(top: 20, left: 16, right: 16, bottom: 8),
           child: Column(
             children: [
               Text('Advanced Filters', style: AppTextStyles.h2),
               const SizedBox(height: 16),
               TabBar(
                 controller: _tabCtrl,
                 labelColor: AppColors.primary,
                 unselectedLabelColor: Colors.grey,
                 indicatorColor: AppColors.primary,
                 tabs: const [
                   Tab(text: 'Services'),
                   Tab(text: 'Sort By'),
                   Tab(text: 'Status'),
                 ]
               ),
               Expanded(
                 child: TabBarView(
                   controller: _tabCtrl,
                   children: [
                     // Services Tab
                     ListView(
                       padding: const EdgeInsets.symmetric(vertical: 8),
                       children: widget.homeState.serviceTypes.map((type) {
                         final isSelected = provState.selectedServiceTypeId == type['id'];
                         return ListTile(
                           title: Text(type['name'] ?? ''),
                           trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                           onTap: () {
                             widget.cubit.filterByServiceType(type['id'] as int?);
                             Navigator.pop(context);
                           },
                         );
                       }).toList(),
                     ),
                     // Sort By Tab
                     ListView(
                       padding: const EdgeInsets.symmetric(vertical: 8),
                       children: ['distance', 'rating', 'name'].map((sort) {
                         final isSelected = provState.sortBy == sort;
                         final label = sort == 'distance' ? 'Nearest First' : sort == 'rating' ? 'Highest Rated' : 'A-Z';
                         return ListTile(
                           title: Text(label),
                           trailing: isSelected ? const Icon(Icons.check_circle, color: AppColors.primary) : null,
                           shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                           onTap: () {
                             widget.cubit.setSortBy(sort);
                             Navigator.pop(context);
                           },
                         );
                       }).toList(),
                     ),
                     // Status Tab
                     ListView(
                       padding: const EdgeInsets.symmetric(vertical: 8),
                       children: [
                         SwitchListTile(
                           title: const Text('Online & Available Only', style: TextStyle(fontWeight: FontWeight.w600)),
                           subtitle: const Text('Show only garages accepting requests right now', style: TextStyle(fontSize: 12, color: Colors.grey)),
                           value: provState.onlineOnly == true,
                           activeColor: AppColors.primary,
                           onChanged: (val) {
                             widget.cubit.toggleOnlineOnly();
                             Navigator.pop(context);
                           },
                         ),
                       ],
                     ),
                   ],
                 ),
               ),
             ],
           ),
         );
       }
     );
  }
}