import 'package:flutter/material.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/error_view.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../data/models/provider_model.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<ProviderModel> _favorites = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final data = await sl<HomeRemoteSource>().getFavorites();
      if (mounted) setState(() { _favorites = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'Failed to load favorites.'; _loading = false; });
    }
  }

  Future<void> _remove(int providerId) async {
    try {
      await sl<HomeRemoteSource>().removeFavorite(providerId);
      setState(() => _favorites.removeWhere((p) => p.id == providerId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Removed from favorites')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to remove'), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Favorite Garages'), centerTitle: true, elevation: 0),
      body: _loading
          ? const SkeletonList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _favorites.isEmpty
                  ? const EmptyView(title: 'No favorites yet', icon: Icons.favorite_outline)
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(AppDimensions.md),
                        itemCount: _favorites.length,
                        itemBuilder: (_, i) => _buildCard(_favorites[i]),
                      ),
                    ),
    );
  }

  Widget _buildCard(ProviderModel p) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.md),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onTap: () => context.pushNamed(
          AppRoutes.garageProfile,
          extra: p,
        ),
        leading: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.store_outlined, color: AppColors.primary),
        ),
        title: Text(p.businessName, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(
          '${p.rating?.toStringAsFixed(1) ?? '0.0'} ★ • ${p.reviewCount ?? 0} reviews',
          style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.favorite, color: AppColors.error, size: 22),
          onPressed: () => _remove(p.id),
        ),
      ),
    );
  }
}
