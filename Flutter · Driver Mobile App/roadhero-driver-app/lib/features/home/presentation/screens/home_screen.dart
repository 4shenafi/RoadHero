import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import 'home_tab.dart';
import 'explore_screen.dart';
import 'activity_tab.dart';
import 'profile_tab.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../data/datasources/home_remote_source.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int? _exploreFilterId;
  int _unreadNotifsCount = 0;
  bool _hasNewActivity = false;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    _startNotificationPolling();
  }

  void _startNotificationPolling() {
    _notificationTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _checkQuoteNotification();
    });
  }

  Future<void> _checkQuoteNotification() async {
    try {
      final notifs = await sl<HomeRemoteSource>().getNotifications();
      int unreadCount = 0;
      bool hasActivity = false;
      for (var n in notifs) {
        if (n['is_read'] == false) {
          unreadCount++;
          final type = n['notification_type'] as String? ?? '';
          if (type == 'QUOTE' || type == 'JOB_UPDATE' || type == 'REQUEST' || type == 'PAYMENT') {
            hasActivity = true;
          }
        }
      }
      if (mounted) {
        setState(() {
          _unreadNotifsCount = unreadCount;
          if (_currentIndex != 2) _hasNewActivity = hasActivity;
        });
      }
    } catch (_) {}
  }


  @override
  void dispose() {
    _notificationTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeTab(
            onExploreTap: () => setState(() { _currentIndex = 1; _exploreFilterId = null; }),
            onAiTap: () => context.pushNamed(AppRoutes.aiDiagnostic),
            onServiceTap: (id) => setState(() { _currentIndex = 1; _exploreFilterId = id; }),
            unreadCount: _unreadNotifsCount,
          ),
          ExploreScreen(key: ValueKey(_exploreFilterId), preFilterServiceTypeId: _exploreFilterId),
          const ActivityTab(),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _navItem(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
              _navItem(1, Icons.list_alt_outlined, Icons.list_alt_rounded, 'Explore'),
              _navItem(2, Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Activity', hasDot: _hasNewActivity),
              _navItem(3, Icons.person_outline, Icons.person_rounded, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, IconData activeIcon, String label, {bool hasDot = false}) {
    final isActive = _currentIndex == index;

    Widget iconWidget = Icon(
      isActive ? activeIcon : icon,
      size: 22,
      color: isActive ? AppColors.primary : AppColors.textHint,
    );

    if (hasDot) {
      iconWidget = Stack(
        clipBehavior: Clip.none,
        children: [
          iconWidget,
          Positioned(
            top: -2, right: -4,
            child: Container(
              width: 8, height: 8,
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      );
    }

    return GestureDetector(
      onTap: () => setState(() {
        _currentIndex = index;
        if (index == 1) _exploreFilterId = null;
        if (index == 2) _hasNewActivity = false;
      }),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 16 : 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isActive ? AppColors.primary.withValues(alpha: 0.08) : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            iconWidget,
            if (isActive) ...[
              const SizedBox(width: 6),
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
