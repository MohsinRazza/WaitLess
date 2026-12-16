import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/logout_dialog.dart';
import '../../../../core/widgets/soft_card.dart';

class PatientAccountScreen extends StatelessWidget {
  const PatientAccountScreen({super.key, required this.state});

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

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Edit Details'),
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
                readOnly: true,
                onTap: () async {
                  final now = DateTime.now();
                  final initial = DateTime.tryParse(dobCtrl.text.trim()) ??
                      DateTime(now.year - 25, now.month, now.day);
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: initial,
                    firstDate: DateTime(1900),
                    lastDate: now,
                  );
                  if (picked == null) return;
                  final y = picked.year.toString().padLeft(4, '0');
                  final m = picked.month.toString().padLeft(2, '0');
                  final d = picked.day.toString().padLeft(2, '0');
                  setDialogState(() => dobCtrl.text = '$y-$m-$d');
                },
                decoration: InputDecoration(
                  labelText: 'Date of Birth (Optional)',
                  hintText: 'Tap to choose date',
                  fillColor: AppColors.background,
                  suffixIcon: dobCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear date',
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () =>
                              setDialogState(() => dobCtrl.clear()),
                        )
                      : const Icon(Icons.calendar_today_outlined, size: 18),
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
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text('My Account'),
            actions: [
              IconButton(
                tooltip: 'Edit Details',
                onPressed: () => _openEditDialog(context),
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
                              color: AppColors.textPrimary,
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
                child: ListTile(
                  leading: const Icon(Icons.cake_outlined),
                  title: const Text('Date of Birth'),
                  trailing: Text(
                    user?.dateOfBirth ?? 'Not set',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () async {
                  if (await showLogoutConfirmation(context)) {
                    await state.logout();
                  }
                },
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
