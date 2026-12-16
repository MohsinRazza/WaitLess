import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/date_formatters.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/appointment_models.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  const DoctorAppointmentsScreen({
    super.key,
    required this.state,
    this.refreshSignal,
  });

  final WaitLessState state;
  final ValueNotifier<int>? refreshSignal;

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen> {
  final _isoFmt = DateFormat('yyyy-MM-dd');

  List<AppointmentItem> _appointments = const [];
  String? _selectedDateIso; // null = All Upcoming
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
    widget.refreshSignal?.addListener(_load);
  }

  @override
  void dispose() {
    widget.refreshSignal?.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.state.appointmentRepository
          .getDoctorAppointments(dateIso: _selectedDateIso);
      if (!mounted) return;
      setState(() => _appointments = list);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectFilter(String? dateIso) {
    setState(() => _selectedDateIso = dateIso);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayIso = _isoFmt.format(now);
    final tomorrowIso = _isoFmt.format(now.add(const Duration(days: 1)));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Appointments'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(
              children: [
                _FilterChip(
                  label: 'All Upcoming',
                  selected: _selectedDateIso == null,
                  onTap: () => _selectFilter(null),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Today',
                  selected: _selectedDateIso == todayIso,
                  onTap: () => _selectFilter(todayIso),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: 'Tomorrow',
                  selected: _selectedDateIso == tomorrowIso,
                  onTap: () => _selectFilter(tomorrowIso),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              )
            else if (_appointments.isEmpty)
              SoftCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(24),
                child: const Column(
                  children: [
                    Icon(
                      Icons.event_available_outlined,
                      size: 38,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'No appointments scheduled',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Patient bookings for your OPD will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._appointments.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DoctorAppointmentRow(item: a),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          boxShadow: AppColors.cardShadow,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _DoctorAppointmentRow extends StatelessWidget {
  const _DoctorAppointmentRow({required this.item});

  final AppointmentItem item;

  @override
  Widget build(BuildContext context) {
    final (badgeBg, badgeFg) = switch (item.status) {
      'CONFIRMED' => (AppColors.primarySurface, AppColors.primary),
      'WAITING' => (AppColors.accentSurface, AppColors.accentDeep),
      'IN_CONSULTATION' => (AppColors.successSurface, AppColors.success),
      'COMPLETED' => (AppColors.successSurface, AppColors.success),
      'CANCELLED' => (AppColors.errorSurface, AppColors.onErrorContainer),
      _ => (AppColors.surfaceVariant, AppColors.textSecondary),
    };

    return SoftCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (item.tokenNumber != null) ...[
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
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  '${DateFormatters.friendlyIsoDate(item.appointmentDate)} • ${item.slotLabel}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  DateFormatters.friendlyAppointmentStatus(item.status),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.patientName,
            style: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          if (item.patientPhone.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              item.patientPhone,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (item.notes != null && item.notes!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Note: ${item.notes}',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
