import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../data/datasources/home_remote_source.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final data = await sl<HomeRemoteSource>().getNotifications();
      if (mounted) setState(() { _notifications = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = AppLocalizations.tr('error_generic'); _loading = false; });
    }
  }

  Future<void> _markRead(int id, int index) async {
    try {
      await sl<HomeRemoteSource>().markNotificationRead(id);
      if (mounted) {
        setState(() {
          _notifications[index] = { ..._notifications[index], 'is_read': true };
        });
      }
    } catch (_) {}
  }

  Future<void> _markAllRead() async {
    try {
      await sl<HomeRemoteSource>().markAllNotificationsRead();
      if (mounted) {
        setState(() {
          _notifications = _notifications.map((n) => {...n, 'is_read': true}).toList();
        });
      }
    } catch (_) {}
  }

  int get _unreadCount => _notifications.where((n) => n['is_read'] != true).length;

  void _onNotificationTap(Map<String, dynamic> n, int index) {
    if (n['is_read'] != true) _markRead(n['id'] as int? ?? 0, index);

    // Backend serializes as notification_type, not type
    final type = (n['notification_type'] as String?
            ?? n['type'] as String?
            ?? '').toUpperCase();
    final relatedId = n['related_object_id'] ?? n['request_id'];

    if (relatedId != null) {
      switch (type) {
        case 'REQUEST':
        case 'QUOTE':
        case 'JOB_UPDATE':
          context.pushNamed(AppRoutes.tracking,
            pathParameters: {'id': relatedId.toString()});
          break;
        case 'PAYMENT':
          context.pushNamed(AppRoutes.requestHistoryDetail,
            pathParameters: {'id': relatedId.toString()});
          break;
        default:
          break;
      }
    }
  }

  // ─── Day Grouping ──────────────────────────

  Map<String, List<MapEntry<int, Map<String, dynamic>>>> _groupByDay() {
    final grouped = <String, List<MapEntry<int, Map<String, dynamic>>>>{};
    for (var i = 0; i < _notifications.length; i++) {
      final iso = _notifications[i]['created_at'] as String? ?? '';
      final label = _dayLabel(iso);
      grouped.putIfAbsent(label, () => []);
      grouped[label]!.add(MapEntry(i, _notifications[i]));
    }
    return grouped;
  }

  String _dayLabel(String iso) {
    if (iso.isEmpty) return 'Earlier';
    try {
      final dt = DateTime.parse(iso);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final yesterday = today.subtract(const Duration(days: 1));
      final noteDay = DateTime(dt.year, dt.month, dt.day);

      if (noteDay == today) return 'Today';
      if (noteDay == yesterday) return 'Yesterday';
      if (now.difference(dt).inDays < 7) return 'This Week';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return 'Earlier';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.tr('notifications')),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (_unreadCount > 0)
            TextButton(
              onPressed: _markAllRead,
              child: Text(
                'Mark all read',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const SkeletonList()
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _notifications.isEmpty
                  ? const EmptyView(
                      title: 'You\'re all caught up!',
                      icon: Icons.notifications_none,
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: _buildGroupedList(),
                    ),
    );
  }

  Widget _buildGroupedList() {
    final groups = _groupByDay();
    final widgets = <Widget>[];

    for (final entry in groups.entries) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Text(
            entry.key,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.grey.shade500,
              letterSpacing: 0.5,
            ),
          ),
        ),
      );
      for (final item in entry.value) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: _buildNotificationCard(item.value, item.key),
          ),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: widgets,
    );
  }

  Widget _buildNotificationCard(Map<String, dynamic> n, int index) {
    final isRead = n['is_read'] == true;
    final title = n['title'] as String? ?? 'Notification';
    final body = n['message'] as String? ?? n['body'] as String? ?? '';
    final createdAt = n['created_at'] as String? ?? '';
    // Backend sends notification_type, not type
    final type = n['notification_type'] as String? ?? n['type'] as String? ?? '';

    return GestureDetector(
      onTap: () => _onNotificationTap(n, index),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.md),
        decoration: BoxDecoration(
          color: isRead ? Colors.white : AppColors.primary.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(
            color: isRead ? Colors.grey.shade100 : AppColors.primary.withValues(alpha: 0.15),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _iconColor(type).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              ),
              child: Icon(_icon(type), size: 20, color: _iconColor(type)),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (!isRead)
                        Container(
                          width: 8, height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatTime(createdAt),
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _icon(String type) {
    switch (type.toUpperCase()) {
      case 'REQUEST': return Icons.car_repair;
      case 'QUOTE': return Icons.receipt_long;
      case 'JOB_UPDATE': return Icons.receipt_long;
      case 'PAYMENT': return Icons.payment;
      case 'REVIEW': return Icons.star_outline;
      case 'APPOINTMENT': return Icons.calendar_today;
      default: return Icons.notifications_outlined;
    }
  }

  Color _iconColor(String type) {
    switch (type.toUpperCase()) {
      case 'REQUEST': return AppColors.primary;
      case 'QUOTE': return AppColors.warning;
      case 'JOB_UPDATE': return AppColors.warning;
      case 'PAYMENT': return Colors.green;
      case 'REVIEW': return AppColors.warning;
      case 'APPOINTMENT': return AppColors.primary;
      default: return Colors.grey;
    }
  }

  String _formatTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso);
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso.length >= 10 ? iso.substring(0, 10) : iso;
    }
  }
}
