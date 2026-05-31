import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';

/// Premium reusable card with consistent shadows, radius, and press animation.
class AppCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? color;
  final List<BoxShadow>? shadows;
  final BorderRadius? borderRadius;
  final Border? border;

  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.color,
    this.shadows,
    this.borderRadius,
    this.border,
  });

  @override
  State<AppCard> createState() => _AppCardState();
}

class _AppCardState extends State<AppCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scale = Tween(begin: 1.0, end: 0.97).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: widget.margin ?? EdgeInsets.zero,
      child: ScaleTransition(
        scale: _scale,
        child: GestureDetector(
          onTapDown: widget.onTap != null ? (_) => _ctrl.forward() : null,
          onTapUp: widget.onTap != null
              ? (_) {
                  _ctrl.reverse();
                  widget.onTap!();
                }
              : null,
          onTapCancel: widget.onTap != null ? () => _ctrl.reverse() : null,
          child: Container(
            padding: widget.padding ?? const EdgeInsets.all(AppDimensions.md),
            decoration: BoxDecoration(
              color: widget.color ?? AppColors.surface,
              borderRadius:
                  widget.borderRadius ?? BorderRadius.circular(AppDimensions.cardRadius),
              border: widget.border ?? Border.all(color: AppColors.border.withValues(alpha: 0.5)),
              boxShadow: widget.shadows ?? AppColors.cardShadows,
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
