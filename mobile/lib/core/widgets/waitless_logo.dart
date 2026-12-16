import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../config/app_config.dart';

class WaitLessLogo extends StatelessWidget {
  const WaitLessLogo({
    super.key,
    this.size = 48,
    this.showWordmark = true,
    this.wordmarkSize = 22,
  });

  final double size;
  final bool showWordmark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.24),
      child: Image.asset(
        AppConfig.logoAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
      ),
    );

    if (!showWordmark) return image;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        image,
        SizedBox(width: size * 0.22),
        RichText(
          text: TextSpan(
            style: TextStyle(
              fontSize: wordmarkSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
            ),
            children: const [
              TextSpan(
                text: 'Wait',
                style: TextStyle(color: AppColors.primaryDark),
              ),
              TextSpan(
                text: 'Less',
                style: TextStyle(color: AppColors.accent),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
