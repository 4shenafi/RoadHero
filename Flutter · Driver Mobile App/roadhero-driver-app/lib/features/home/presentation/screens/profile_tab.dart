import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/datasources/home_remote_source.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/home_cubit.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        final user = state.user;
        return CustomScrollView(
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  MediaQuery.of(context).padding.top + 20,
                  AppDimensions.screenPadding,
                  AppDimensions.xl,
                ),
                decoration: const BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
                ),
                child: Column(
                  children: [
                    // Gradient ring avatar
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Colors.white.withValues(alpha: 0.6), AppColors.primaryLight],
                        ),
                      ),
                      child: Container(
                        width: 76, height: 76,
                        decoration: BoxDecoration(
                          color: AppColors.glassFill,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person_outline, color: Colors.white, size: 34),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      user?.fullName ?? 'Driver',
                      style: AppTextStyles.headlineMD.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user?.phoneNumber ?? '',
                      style: AppTextStyles.bodySM.copyWith(color: Colors.white.withValues(alpha: 0.6)),
                    ),
                  ],
                ),
              ),
            ),
            // Menu items
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppDimensions.screenPadding),
                child: Column(
                  children: [
                    _MenuSection(
                      title: 'Account',
                      items: [
                        _MenuItem(
                          icon: Icons.person_outline,
                          label: 'Edit Profile',
                          onTap: () async {
                            final user = state.user;
                            if (user != null) {
                              final changed = await context.pushNamed(AppRoutes.editProfile, extra: user);
                              if (changed == true) context.read<HomeCubit>().refreshProfile();
                            }
                          },
                        ),
                        _MenuItem(
                          icon: Icons.directions_car_outlined,
                          label: 'My Vehicles',
                          subtitle: '${state.vehicles.length} vehicles',
                          onTap: () => context.pushNamed(AppRoutes.vehicleMgmt),
                        ),
                        _MenuItem(
                          icon: Icons.favorite_border,
                          label: 'Favorite Garages',
                          onTap: () => context.pushNamed(AppRoutes.favorites),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    _MenuSection(
                      title: 'Settings',
                      items: [
                        _MenuItem(
                          icon: Icons.notifications_outlined,
                          label: 'Notifications',
                          onTap: () => context.pushNamed(AppRoutes.notifications),
                        ),
                        _MenuItem(
                          icon: Icons.support_agent_outlined,
                          label: 'Support & Help',
                          subtitle: 'Tickets, disputes',
                          onTap: () => context.pushNamed(AppRoutes.supportList),
                        ),
                        _MenuItem(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          subtitle: 'Language, preferences',
                          onTap: () => context.pushNamed(AppRoutes.settings),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),
                    _MenuSection(
                      title: '',
                      items: [
                        _MenuItem(
                          icon: Icons.logout,
                          label: 'Sign Out',
                          color: AppColors.error,
                          onTap: () {
                            context.read<AuthBloc>().add(LogoutRequested());
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.xxl),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuItem> items;
  const _MenuSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title.isNotEmpty) ...[
          Text(title, style: AppTextStyles.bodySM.copyWith(fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
          const SizedBox(height: AppDimensions.sm),
        ],
        AppCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: items.asMap().entries.map((e) {
              final isLast = e.key == items.length - 1;
              final item = e.value;
              return Column(
                children: [
                  ListTile(
                    leading: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: (item.color ?? AppColors.primary).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: item.color ?? AppColors.primary, size: 20),
                    ),
                    title: Text(item.label,
                        style: AppTextStyles.bodyMD.copyWith(
                          color: item.color ?? AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        )),
                    subtitle: item.subtitle != null
                        ? Text(item.subtitle!, style: AppTextStyles.bodySM.copyWith(fontSize: 11))
                        : null,
                    trailing: Icon(Icons.chevron_right, color: item.color ?? AppColors.textHint, size: 20),
                    onTap: item.onTap,
                  ),
                  if (!isLast) Divider(height: 1, indent: 60, color: AppColors.border.withValues(alpha: 0.5)),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final String? subtitle;
  final Color? color;
  final VoidCallback? onTap;
  const _MenuItem({required this.icon, required this.label, this.subtitle, this.color, this.onTap});
}

// ─── Sub-screens ─────────────────────────────────────
class _EditProfileScreen extends StatefulWidget {
  final UserModel? user;
  const _EditProfileScreen({this.user});

  @override
  State<_EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<_EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _emailCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user?.fullName ?? '');
    _emailCtrl = TextEditingController(text: widget.user?.email ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await sl<HomeRemoteSource>().updateProfile({
        'full_name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
      });
      if (mounted) {
        context.read<HomeCubit>().refreshProfile();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated'), backgroundColor: AppColors.success),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: Padding(
        padding: const EdgeInsets.all(AppDimensions.screenPadding),
        child: Column(
          children: [
            AppTextField(controller: _nameCtrl, label: 'Full Name'),
            const SizedBox(height: AppDimensions.md),
            AppTextField(controller: _emailCtrl, label: 'Email', keyboardType: TextInputType.emailAddress),
            const SizedBox(height: AppDimensions.lg),
            AppButton(label: 'Save', isLoading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
