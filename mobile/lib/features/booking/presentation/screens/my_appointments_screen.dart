import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/appointment_models.dart';
import 'book_appointment_screen.dart';

class MyAppointmentsScreen extends StatefulWidget {
  const MyAppointmentsScreen({
    super.key,
    required this.state,
    required this.onFindDoctor,
    required this.onCheckedIn,
    this.refreshSignal,
  });

  final WaitLessState state;
  final VoidCallback onFindDoctor;
  final VoidCallback onCheckedIn;
  final ValueNotifier<int>? refreshSignal;

  @override
  State<MyAppointmentsScreen> createState() => _MyAppointmentsScreenState();
}

class _MyAppointmentsScreenState extends State<MyAppointmentsScreen> {
  List<AppointmentItem> _appointments = const [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAppointments();
    widget.refreshSignal?.addListener(_loadAppointments);
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_loadAppointments);
    super.dispose();
  }

  Future<void> _loadAppointments() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list =
          await widget.state.appointmentRepository.getMyAppointments();
      if (!mounted) return;
      setState(() => _appointments = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _checkIn(AppointmentItem appt) async {
    setState(() => _busy = true);
    try {
      await widget.state.appointmentRepository
          .checkInAppointment(appt.appointmentId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Checked in! Your token ${appt.tokenNumber ?? ''} is now in the live queue.',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      await _loadAppointments();
      widget.onCheckedIn();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reschedule(AppointmentItem appt) async {
    final updated = await Navigator.of(context).push<AppointmentItem>(
      MaterialPageRoute(
        builder: (_) => BookAppointmentScreen(
          state: widget.state,
          doctorId: appt.doctorId,
          doctorName: appt.doctorName,
          specialization: appt.specialization,
          departmentName: appt.departmentName,
          rescheduleTarget: appt,
        ),
      ),
    );
    if (updated != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Rescheduled to ${updated.appointmentDate} at ${updated.slotLabel}',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      await _loadAppointments();
    }
  }

  Future<void> _cancel(AppointmentItem appt) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Appointment?'),
        content: Text(
          'Cancel your appointment with ${appt.doctorName} on ${appt.appointmentDate} (${appt.slotLabel})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.state.appointmentRepository
          .cancelAppointment(appt.appointmentId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment cancelled')),
      );
      await _loadAppointments();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = _appointments.where((a) => a.isUpcoming).toList();
    final past = _appointments.where((a) => !a.isUpcoming).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Bookings'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadAppointments,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadAppointments,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              SoftCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 36,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: 10),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _loadAppointments,
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              )
            else if (_appointments.isEmpty)
              SoftCard(
                borderRadius: 24,
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: AppColors.primarySurface,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.calendar_month_outlined,
                        size: 32,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'No Appointments Yet',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Book a time slot with a doctor to reserve your visit.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: widget.onFindDoctor,
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('Find a Doctor'),
                    ),
                  ],
                ),
              )
            else ...[
              if (upcoming.isNotEmpty) ...[
                const Text(
                  'Upcoming & Active',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...upcoming.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AppointmentCard(
                      item: a,
                      busy: _busy,
                      onCheckIn: () => _checkIn(a),
                      onReschedule: () => _reschedule(a),
                      onCancel: () => _cancel(a),
                    ),
                  ),
                ),
              ],
              if (past.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  'Past Visits',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                ...past.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _AppointmentCard(
                      item: a,
                      busy: _busy,
                      onCheckIn: () {},
                      onReschedule: () {},
                      onCancel: () {},
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.item,
    required this.busy,
    required this.onCheckIn,
    required this.onReschedule,
    required this.onCancel,
  });

  final AppointmentItem item;
  final bool busy;
  final VoidCallback onCheckIn;
  final VoidCallback onReschedule;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg, statusLabel) = switch (item.status) {
      'CONFIRMED' => (
        AppColors.primarySurface,
        AppColors.primary,
        'Confirmed',
      ),
      'WAITING' => (
        AppColors.accentSurface,
        AppColors.accentDeep,
        'In Queue',
      ),
      'IN_CONSULTATION' => (
        AppColors.successSurface,
        AppColors.success,
        'In Consultation',
      ),
      'COMPLETED' => (
        AppColors.successSurface,
        AppColors.success,
        'Completed',
      ),
      'CANCELLED' => (
        AppColors.errorSurface,
        AppColors.onErrorContainer,
        'Cancelled',
      ),
      'NO_SHOW' => (
        AppColors.warningSurface,
        AppColors.warning,
        'No Show',
      ),
      _ => (
        AppColors.surfaceVariant,
        AppColors.textSecondary,
        item.status,
      ),
    };

    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
              const Spacer(),
              if (item.tokenNumber != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    item.tokenNumber!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.doctorName,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${item.departmentName} • ${item.specialization}',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                DateFormatters.friendlyIsoDate(item.appointmentDate),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 14),
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.slotLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (item.notes != null && item.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Note: ${item.notes}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (item.canCheckIn || item.canReschedule || item.canCancel) ...[
            const SizedBox(height: 14),
            if (item.canCheckIn) ...[
              FilledButton.icon(
                onPressed: busy ? null : onCheckIn,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.success,
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.how_to_reg_rounded, size: 18),
                label: const Text('Check In Now'),
              ),
              const SizedBox(height: 8),
            ],
            if (item.canReschedule || item.canCancel)
              Row(
                children: [
                  if (item.canReschedule)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : onReschedule,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.background,
                        ),
                        icon: const Icon(Icons.edit_calendar_outlined, size: 17),
                        label: const Text('Reschedule'),
                      ),
                    ),
                  if (item.canReschedule && item.canCancel)
                    const SizedBox(width: 8),
                  if (item.canCancel)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : onCancel,
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.errorSurface,
                          foregroundColor: AppColors.onErrorContainer,
                        ),
                        icon: const Icon(Icons.cancel_outlined, size: 17),
                        label: const Text('Cancel'),
                      ),
                    ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
