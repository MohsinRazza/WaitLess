import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/logout_dialog.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/under_development_screen.dart';
import '../../data/models/patient_user.dart';

/// Post-login landing screen embedding [UnderDevelopmentScreen] for each role
/// until its dedicated pages are built and reviewed.
class RolePlaceholderScreen extends StatelessWidget {
  const RolePlaceholderScreen({super.key, required this.state});

  final WaitLessState state;

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    if (user == null) {
      return const SizedBox.shrink();
    }

    final (title, badge, icon, heading, message) = switch (user.role) {
      UserRole.patient => (
        'Patient Home',
        'UNDER DEVELOPMENT',
        Icons.person_outline_rounded,
        'Patient Dashboard Under Development',
        'You are signed in as a Patient. Appointment booking, live queue tracking, and prescriptions are currently under development.',
      ),
      UserRole.doctor => (
        'Doctor Workspace',
        'UNDER DEVELOPMENT',
        Icons.medical_services_outlined,
        'Doctor Workspace Under Development',
        'Your Doctor account is signed in and ready. Live queue controls, consultations, and digital prescriptions are currently under development.',
      ),
      UserRole.admin => (
        'Hospital Admin',
        'WEB PORTAL • UNDER DEVELOPMENT',
        Icons.admin_panel_settings_outlined,
        'Admin Portal Under Development',
        'Your Hospital Admin account and hospital have been registered. Full administrative controls will be available on the web portal, which is currently under development.',
      ),
    };

    return UnderDevelopmentScreen(
      title: title,
      badgeLabel: badge,
      icon: icon,
      heading: heading,
      message: message,
      onLogout: () async {
        if (await showLogoutConfirmation(context)) {
          await state.logout();
        }
      },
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
            if (user.role == UserRole.patient &&
                user.dateOfBirth != null &&
                user.dateOfBirth!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _DetailRow(label: 'Date of Birth', value: user.dateOfBirth!),
            ],
            if (user.specialization != null &&
                user.specialization!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _DetailRow(label: 'Specialization', value: user.specialization!),
            ],
            if (user.departmentName != null &&
                user.departmentName!.isNotEmpty) ...[
              const SizedBox(height: 8),
              _DetailRow(label: 'Department', value: user.departmentName!),
            ],
            if (user.hospitalName != null &&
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
