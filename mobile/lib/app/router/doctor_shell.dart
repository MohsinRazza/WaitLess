import 'package:flutter/material.dart';

import '../../core/widgets/logout_dialog.dart';
import '../../core/widgets/soft_card.dart';
import '../../core/widgets/under_development_screen.dart';
import '../../features/booking/presentation/screens/doctor_appointments_screen.dart';
import '../../features/queue/presentation/screens/doctor_queue_screen.dart';
import '../state/waitless_state.dart';
import '../theme/app_colors.dart';

class DoctorShell extends StatefulWidget {
  const DoctorShell({super.key, required this.state});

  final WaitLessState state;

  @override
  State<DoctorShell> createState() => _DoctorShellState();
}

class _DoctorShellState extends State<DoctorShell> {
  int _index = 0;
  int _waitingCount = 0;
  final _appointmentsRefreshSignal = ValueNotifier<int>(0);

  @override
  void dispose() {
    _appointmentsRefreshSignal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DoctorQueueScreen(
        state: widget.state,
        onWaitingCountChanged: (count) {
          if (mounted && _waitingCount != count) {
            setState(() => _waitingCount = count);
          }
        },
      ),
      DoctorAppointmentsScreen(
        state: widget.state,
        refreshSignal: _appointmentsRefreshSignal,
      ),
      const UnderDevelopmentScreen(
        title: 'Prescriptions',
        badgeLabel: 'UNDER DEVELOPMENT',
        icon: Icons.medication_outlined,
        heading: 'Digital Prescriptions',
        message:
            'Creating and revising patient prescriptions after consultation is currently under development.',
      ),
      _DoctorAccountTab(state: widget.state),
    ];

    Widget queueIcon(IconData icon) {
      if (_waitingCount <= 0) return Icon(icon);
      return Badge.count(
        count: _waitingCount,
        backgroundColor: AppColors.accent,
        child: Icon(icon),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) {
          setState(() => _index = i);
          if (i == 1) _appointmentsRefreshSignal.value++;
        },
        destinations: [
          NavigationDestination(
            icon: queueIcon(Icons.queue_outlined),
            selectedIcon: queueIcon(Icons.queue_rounded),
            label: 'Queue',
          ),
          const NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Bookings',
          ),
          const NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'Rx',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}

class _DoctorAccountTab extends StatelessWidget {
  const _DoctorAccountTab({required this.state});

  final WaitLessState state;

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Doctor Account')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          SoftCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? 'Doctor',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${user?.departmentName ?? 'OPD'} • ${user?.specialization ?? ''}',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                Text(
                  user?.email ?? '',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user?.phone ?? '',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (user?.hospitalName != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    user!.hospitalName!,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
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
  }
}
