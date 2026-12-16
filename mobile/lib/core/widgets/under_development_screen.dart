import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'soft_card.dart';
import 'waitless_logo.dart';

/// Reusable placeholder page for screens or modules not yet built.
/// Can be used standalone (with an AppBar) or embedded inside a tab/shell.
class UnderDevelopmentScreen extends StatelessWidget {
  const UnderDevelopmentScreen({
    super.key,
    required this.title,
    this.heading = 'Under Development',
    this.message =
        'This page is currently under development and will be available soon.',
    this.badgeLabel = 'UNDER DEVELOPMENT',
    this.icon = Icons.construction_rounded,
    this.showAppBar = true,
    this.extraContent,
    this.onLogout,
  });

  final String title;
  final String heading;
  final String message;
  final String badgeLabel;
  final IconData icon;
  final bool showAppBar;
  final Widget? extraContent;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final body = SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!showAppBar) ...[
                  const Center(child: WaitLessLogo(size: 44, wordmarkSize: 22)),
                  const SizedBox(height: 20),
                ],
                SoftCard(
                  borderRadius: 24,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: AppColors.accentSurface,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(
                          icon,
                          size: 34,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          badgeLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        heading,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.45,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (extraContent != null) ...[
                  const SizedBox(height: 16),
                  extraContent!,
                ],
                if (onLogout != null) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onLogout,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.errorSurface,
                      foregroundColor: AppColors.onErrorContainer,
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Log Out'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (!showAppBar) {
      return ColoredBox(color: AppColors.background, child: body);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (onLogout != null)
            IconButton(
              tooltip: 'Log Out',
              onPressed: onLogout,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: body,
    );
  }
}
