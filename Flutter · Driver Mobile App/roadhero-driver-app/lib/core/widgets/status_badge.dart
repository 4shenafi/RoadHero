import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

class StatusBadge extends StatelessWidget {
  final String text;
  final StatusType type;

  const StatusBadge({
    super.key,
    required this.text,
    this.type = StatusType.neutral,
  });

  factory StatusBadge.fromRequestStatus(String status) {
    final type = switch (status.toUpperCase()) {
      'PENDING' => StatusType.warning,
      'ACCEPTED' => StatusType.info,
      'EN_ROUTE' => StatusType.info,
      'ARRIVED' => StatusType.success,
      'IN_PROGRESS' => StatusType.success,
      'COMPLETED' => StatusType.success,
      'CANCELLED' => StatusType.error,
      _ => StatusType.neutral,
    };
    return StatusBadge(text: _formatStatus(status), type: type);
  }

  factory StatusBadge.online(bool isOnline) {
    return StatusBadge(
      text: isOnline ? 'Open' : 'Closed',
      type: isOnline ? StatusType.success : StatusType.neutral,
    );
  }

  static String _formatStatus(String status) {
    return status.replaceAll('_', ' ').split(' ').map((w) {
      if (w.isEmpty) return w;
      return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final (bgColor, fgColor) = switch (type) {
      StatusType.success => (AppColors.success.withValues(alpha: 0.1), AppColors.success),
      StatusType.warning => (AppColors.warning.withValues(alpha: 0.1), AppColors.warning),
      StatusType.error => (AppColors.error.withValues(alpha: 0.1), AppColors.error),
      StatusType.info => (AppColors.primary.withValues(alpha: 0.1), AppColors.primary),
      StatusType.neutral => (AppColors.border, AppColors.textSecondary),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppDimensions.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Colored dot indicator
          Container(
            width: 6, height: 6,
            decoration: BoxDecoration(
              color: fgColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            text,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

enum StatusType { success, warning, error, info, neutral }
