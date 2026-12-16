import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// Standard WaitLess card: crisp white surface with subtle ambient shadow and
/// zero hairline outline, matching the WaitLess design system.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 16,
    this.color = AppColors.surface,
    this.onTap,
    this.isSelected = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color color;
  final VoidCallback? onTap;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final decoration = BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(borderRadius),
      border: isSelected
          ? Border.all(color: AppColors.primary, width: 2)
          : null,
      boxShadow: AppColors.cardShadow,
    );

    final content = Padding(padding: padding, child: child);

    return Container(
      decoration: decoration,
      child: onTap != null
          ? Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(borderRadius),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(borderRadius),
                child: content,
              ),
            )
          : content,
    );
  }
}
