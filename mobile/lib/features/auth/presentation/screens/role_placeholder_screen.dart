import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/under_development_screen.dart';
import '../../data/models/patient_user.dart';

/// Post-login landing screen for roles whose full workspaces are not yet built
/// (Doctor mobile workspace & Admin web portal).
class RolePlaceholderScreen extends StatelessWidget {
  const RolePlaceholderScreen({super.key, required this.state});

  final WaitLessState state;

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    if (user == null) {
      return const SizedBox.shrink();
    }

    final isAdmin = user.role == UserRole.admin;

    return UnderDevelopmentScreen(
      title: isAdmin ? 'Hospital Admin' : 'Doctor Workspace',
      badgeLabel: isAdmin ? 'WEB PORTAL • UNDER DEVELOPMENT' : 'UNDER DEVELOPMENT',
      icon: isAdmin
          ? Icons.admin_panel_settings_outlined
          : Icons.medical_services_outlined,
      heading: isAdmin
          ? 'Admin Portal Under Development'
          : 'Doctor Workspace Under Development',
      message: isAdmin
          ? 'Your Hospital Admin account and hospital have been registered. Full administrative controls will be available on the web portal, which is currently under development.'
          : 'Your Doctor account is signed in and ready. Live queue controls, consultations, and digital prescriptions are currently under development.',
      onLogout: state.logout,
      extraContent: SoftCard(
        borderRadius: 20,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.primarySurface,
                  child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        user.role.label,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            _DetailRow(label: 'Email', value: user.email),
            const SizedBox(height: 8),
            _DetailRow(label: 'Phone', value: user.phone),
            if (user.specialization != null &&
                user.specialization!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _DetailRow(label: 'Specialization', value: user.specialization!),
            ],
            if (user.role == UserRole.doctor) ...[
              const SizedBox(height: 8),
              _DetailRow(
                label: 'Practice',
                value: user.solo == true
                    ? 'Solo Practice'
                    : (user.hospitalName ?? 'Assigned Hospital'),
              ),
            ],
            if (isAdmin &&
                user.hospitalName != null &&
                user.hospitalName!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _DetailRow(label: 'Hospital', value: user.hospitalName!),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
