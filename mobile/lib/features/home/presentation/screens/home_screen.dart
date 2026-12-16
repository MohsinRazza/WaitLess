import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/waitless_logo.dart';
import '../../../booking/data/models/hospital_models.dart';
import '../../../booking/presentation/screens/book_appointment_screen.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.state,
    required this.onNavigateTab,
  });

  final WaitLessState state;
  final void Function(int tabIndex) onNavigateTab;

  void _openBooking(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookAppointmentScreen(
          state: state,
          onBooked: () => onNavigateTab(1),
        ),
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationsScreen(state: state),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final user = state.user;
        final token = state.activeToken;
        final unread = state.unreadNotificationsCount;

        return Scaffold(
          appBar: AppBar(
            title: const WaitLessLogo(size: 32, wordmarkSize: 20),
            actions: [
              IconButton(
                tooltip: 'Notifications',
                onPressed: () => _openNotifications(context),
                icon: Badge(
                  isLabelVisible: unread > 0,
                  label: Text('$unread'),
                  backgroundColor: AppColors.accent,
                  child: const Icon(Icons.notifications_outlined),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Text(
                'Hello, ${user?.name.split(' ').first ?? 'Patient'}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Track your OPD queue and predicted consultation time',
                style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 18),
              if (token != null) ...[
                _ActiveTokenBanner(
                  tokenNumber: token.tokenNumber,
                  nowServing: token.nowServing,
                  patientsAhead: token.patientsAhead,
                  waitMinutes: token.waitMinutes,
                  predictedStart: token.predictedStart,
                  doctorName: token.doctorName,
                  departmentName: token.departmentName,
                  onTap: () => onNavigateTab(1),
                ),
              ] else ...[
                _EmptyTokenBanner(onBookTap: () => _openBooking(context)),
              ],
              const SizedBox(height: 22),
              const Text(
                'Quick Actions',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.add_circle_outline_rounded,
                      color: AppColors.primary,
                      bg: AppColors.primarySurface,
                      title: 'Book / Get Token',
                      subtitle: 'Select doctor & slot',
                      onTap: () => _openBooking(context),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.schedule_rounded,
                      color: AppColors.accent,
                      bg: AppColors.accentSurface,
                      title: 'Live Queue',
                      subtitle: token != null
                          ? '${token.patientsAhead} ahead'
                          : 'No active token',
                      onTap: () => onNavigateTab(1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.medication_outlined,
                      color: AppColors.success,
                      bg: AppColors.successSurface,
                      title: 'Prescriptions',
                      subtitle: '${state.prescriptions.length} records',
                      onTap: () => onNavigateTab(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _QuickActionCard(
                      icon: Icons.notifications_active_outlined,
                      color: AppColors.warning,
                      bg: AppColors.warningSurface,
                      title: 'Alerts',
                      subtitle: unread > 0 ? '$unread unread' : 'All caught up',
                      onTap: () => _openNotifications(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Appointments',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _openBooking(context),
                    child: const Text('+ New'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (state.appointments.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No appointments yet. Tap "Book / Get Token" to start.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...state.appointments.take(4).map(
                      (appt) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _AppointmentTile(appointment: appt),
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}

class _ActiveTokenBanner extends StatelessWidget {
  const _ActiveTokenBanner({
    required this.tokenNumber,
    required this.nowServing,
    required this.patientsAhead,
    required this.waitMinutes,
    required this.predictedStart,
    required this.doctorName,
    required this.departmentName,
    required this.onTap,
  });

  final String tokenNumber;
  final String nowServing;
  final int patientsAhead;
  final int waitMinutes;
  final DateTime predictedStart;
  final String doctorName;
  final String departmentName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final etaTime = DateFormat('h:mm a').format(predictedStart);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'LIVE TOKEN • $departmentName',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: Colors.white70,
                  size: 16,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  tokenNumber,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctorName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Now serving: $nowServing',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniStat(label: 'Ahead', value: '$patientsAhead'),
                  _MiniStat(label: 'Est. Wait', value: '$waitMinutes min'),
                  _MiniStat(label: 'Est. Time', value: etaTime),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.78),
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _EmptyTokenBanner extends StatelessWidget {
  const _EmptyTokenBanner({required this.onBookTap});

  final VoidCallback onBookTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'No Active Queue Token',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Book an OPD appointment or grab a digital token to see your AI-predicted waiting time.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onBookTap,
              icon: const Icon(Icons.confirmation_number_outlined),
              label: const Text('Book & Get Token'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.color,
    required this.bg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final Color bg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppointmentTile extends StatelessWidget {
  const _AppointmentTile({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final isCompleted = appointment.status == AppointmentStatus.completed;
    final isCancelled = appointment.status == AppointmentStatus.cancelled;
    final badgeColor = isCompleted
        ? AppColors.success
        : isCancelled
            ? AppColors.error
            : AppColors.primary;
    final badgeBg = isCompleted
        ? AppColors.successSurface
        : isCancelled
            ? AppColors.errorSurface
            : AppColors.primarySurface;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                appointment.tokenNumber ?? '—',
                style: TextStyle(
                  color: badgeColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 13.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appointment.doctorName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${appointment.departmentName} • ${DateFormat('MMM d, h:mm a').format(appointment.scheduledAt)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                appointment.status.name.toUpperCase(),
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
