import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';

/// Bottom sheet shown when a provider rejects a service request.
/// Offers the driver options to find another provider or rebook.
class RejectionRecoverySheet extends StatelessWidget {
  final String providerName;
  final String? reason;
  final VoidCallback onFindAnother;
  final VoidCallback onCancel;

  const RejectionRecoverySheet({
    super.key,
    required this.providerName,
    this.reason,
    required this.onFindAnother,
    required this.onCancel,
  });

  /// Show as a modal bottom sheet.
  static Future<void> show(
    BuildContext context, {
    required String providerName,
    String? reason,
    required VoidCallback onFindAnother,
    required VoidCallback onCancel,
  }) {
    return showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => RejectionRecoverySheet(
        providerName: providerName,
        reason: reason,
        onFindAnother: onFindAnother,
        onCancel: onCancel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Icon
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cancel_outlined,
              size: 40,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: AppDimensions.md),

          Text('Request Declined', style: AppTextStyles.h2),
          const SizedBox(height: AppDimensions.xs),

          Text(
            '$providerName is unable to accept your request.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),

          if (reason != null && reason!.isNotEmpty) ...[
            const SizedBox(height: AppDimensions.md),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppDimensions.md),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Reason',
                    style: AppTextStyles.caption.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    reason!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.black87,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: AppDimensions.xl),

          AppButton(
            label: 'Find Another Provider',
            icon: Icons.search,
            onPressed: () {
              Navigator.pop(context);
              onFindAnother();
            },
          ),
          const SizedBox(height: AppDimensions.sm),

          AppButton(
            label: 'Cancel Request',
            variant: AppButtonVariant.secondary,
            onPressed: () {
              Navigator.pop(context);
              onCancel();
            },
          ),
        ],
      ),
    );
  }
}
