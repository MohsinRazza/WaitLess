import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.state});

  final WaitLessState state;

  void _openEditDialog(BuildContext context) {
    final user = state.user;
    if (user == null) return;
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final dobCtrl = TextEditingController(text: user.dateOfBirth ?? '');
    final messenger = ScaffoldMessenger.of(context);
    var saving = false;
    String? errorText;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Profile'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  fillColor: AppColors.background,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone',
                  fillColor: AppColors.background,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: dobCtrl,
                decoration: const InputDecoration(
                  labelText: 'Date of Birth (YYYY-MM-DD)',
                  fillColor: AppColors.background,
                ),
              ),
              if (errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorText!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.error,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim();
                      final phone = phoneCtrl.text.trim();
                      final dob = dobCtrl.text.trim();
                      if (name.length < 2) {
                        setDialogState(
                          () => errorText = 'Enter your full name.',
                        );
                        return;
                      }
                      if (phone.length < 7) {
                        setDialogState(
                          () => errorText = 'Enter a valid phone number.',
                        );
                        return;
                      }
                      if (dob.isNotEmpty &&
                          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dob)) {
                        setDialogState(
                          () => errorText = 'Use YYYY-MM-DD for date of birth.',
                        );
                        return;
                      }

                      setDialogState(() {
                        saving = true;
                        errorText = null;
                      });
                      try {
                        await state.updateProfile(
                          name: name,
                          phone: phone,
                          dateOfBirth: dob.isEmpty ? null : dob,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        messenger.showSnackBar(
                          const SnackBar(content: Text('Profile updated')),
                        );
                      } catch (e) {
                        setDialogState(() {
                          saving = false;
                          errorText = e.toString();
                        });
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final user = state.user;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Profile'),
            actions: [
              IconButton(
                tooltip: 'Edit Profile',
                onPressed: () => _openEditDialog(context),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              SoftCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: AppColors.primarySurface,
                      child: Text(
                        (user?.name.isNotEmpty == true)
                            ? user!.name[0].toUpperCase()
                            : 'P',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Patient',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            user?.email ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          Text(
                            user?.phone ?? '',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SoftCard(
                borderRadius: 20,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.cake_outlined),
                      title: const Text('Date of Birth'),
                      trailing: Text(
                        user?.dateOfBirth ?? 'Not set',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    ListTile(
                      leading: const Icon(Icons.history_rounded),
                      title: const Text('Total Visits / Appointments'),
                      trailing: Text(
                        '${state.appointments.length}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const Divider(height: 1, color: AppColors.border),
                    ListTile(
                      leading: const Icon(Icons.medication_outlined),
                      title: const Text('Prescriptions'),
                      trailing: Text(
                        '${state.prescriptions.length}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: state.logout,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.errorSurface,
                  foregroundColor: AppColors.onErrorContainer,
                ),
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Log Out'),
              ),
            ],
          ),
        );
      },
    );
  }
}
