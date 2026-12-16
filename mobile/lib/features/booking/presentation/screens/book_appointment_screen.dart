import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/appointment_models.dart';

/// Book a new appointment or reschedule an existing one (when [rescheduleTarget] is set).
class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({
    super.key,
    required this.state,
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.departmentName,
    this.rescheduleTarget,
  });

  final WaitLessState state;
  final String doctorId;
  final String doctorName;
  final String specialization;
  final String departmentName;
  final AppointmentItem? rescheduleTarget;

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  final _notesCtrl = TextEditingController();
  final _isoFmt = DateFormat('yyyy-MM-dd');
  final _dayShortFmt = DateFormat('EEE');
  final _dayNumFmt = DateFormat('d MMM');

  late DateTime _selectedDate;
  DoctorSlots? _slotsData;
  String? _selectedSlotTime;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  bool get _isReschedule => widget.rescheduleTarget != null;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // If it is already late evening (past last OPD slot 20:30), start on Tomorrow for convenience
    final afterOpdHours = now.hour > 20 || (now.hour == 20 && now.minute >= 30);
    _selectedDate = DateTime(
      now.year,
      now.month,
      now.day + (afterOpdHours ? 1 : 0),
    );
    _loadSlots();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  List<DateTime> get _quickDates {
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    final list = List.generate(7, (i) => base.add(Duration(days: i)));
    if (!list.any((d) => _isSameDay(d, _selectedDate))) {
      return [_selectedDate, ...list];
    }
    return list;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dateChipTitle(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (_isSameDay(d, today)) return 'Today';
    if (_isSameDay(d, today.add(const Duration(days: 1)))) return 'Tomorrow';
    return _dayShortFmt.format(d);
  }

  Future<void> _loadSlots() async {
    setState(() {
      _loading = true;
      _error = null;
      _selectedSlotTime = null;
    });
    try {
      final data = await widget.state.appointmentRepository.getDoctorSlots(
        widget.doctorId,
        _isoFmt.format(_selectedDate),
      );
      if (!mounted) return;
      setState(() => _slotsData = data);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickCustomDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 30)),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
    await _loadSlots();
  }

  Future<void> _submit() async {
    final slot = _selectedSlotTime;
    if (slot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please pick a time slot first.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final dateIso = _isoFmt.format(_selectedDate);
      final AppointmentItem result;
      if (_isReschedule) {
        result = await widget.state.appointmentRepository.rescheduleAppointment(
          appointmentId: widget.rescheduleTarget!.appointmentId,
          dateIso: dateIso,
          slotTime: slot,
        );
      } else {
        result = await widget.state.appointmentRepository.bookAppointment(
          doctorId: widget.doctorId,
          dateIso: dateIso,
          slotTime: slot,
          notes: _notesCtrl.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final slots = _slotsData?.slots ?? const <TimeSlot>[];
    final hasAnyAvailable = slots.any((s) => s.available);
    final now = DateTime.now();
    final isTodaySelected =
        _isSameDay(_selectedDate, DateTime(now.year, now.month, now.day));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isReschedule ? 'Reschedule Visit' : 'Book Appointment'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Doctor header card
          SoftCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primarySurface,
                  child: const Icon(
                    Icons.medical_services_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.doctorName,
                        style: const TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.departmentName} • ${widget.specialization}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Step 1: Choose Day
          Row(
            children: [
              const Text(
                '1. Pick a Day',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${_dateChipTitle(_selectedDate)}, ${_dayNumFmt.format(_selectedDate)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _pickCustomDate,
                icon: const Icon(Icons.calendar_month_outlined, size: 18),
                label: const Text('Calendar'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 70,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _quickDates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final d = _quickDates[idx];
                final selected = _isSameDay(d, _selectedDate);
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedDate = d);
                    _loadSlots();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 88,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppColors.cardShadow,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _dateChipTitle(d),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.accentLight
                                : AppColors.textSecondary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _dayNumFmt.format(d),
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: selected
                                ? Colors.white
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 18),

          // Wait-time preview (FR-06)
          if (!_loading && _slotsData != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primarySurface,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      isTodaySelected
                          ? 'Est. wait today: ~${_slotsData!.estimatedWaitMinutes} min (${_slotsData!.waitingCount} in queue). Booking for today puts you straight into the queue.'
                          : '${_slotsData!.waitingCount} booked on ${_dayNumFmt.format(_selectedDate)} (~${_slotsData!.estimatedWaitMinutes} min est. wait). Check in on the visit day.',
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Step 2: Pick a Time Slot
          const Text(
            '2. Pick a Time',
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (!hasAnyAvailable)
            SoftCard(
              borderRadius: 18,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Icon(
                    Icons.event_busy_outlined,
                    size: 34,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isTodaySelected
                        ? 'No more slots left for today'
                        : 'No open slots on this date',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Please select Tomorrow or another date above.',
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
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 2.35,
              ),
              itemCount: slots.length,
              itemBuilder: (context, idx) {
                final slot = slots[idx];
                final isSelected = _selectedSlotTime == slot.time;
                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: slot.available
                      ? () => setState(() => _selectedSlotTime = slot.time)
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: !slot.available
                          ? AppColors.surfaceVariant
                          : isSelected
                              ? AppColors.primary
                              : AppColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: !slot.available
                            ? Colors.transparent
                            : isSelected
                                ? AppColors.primary
                                : AppColors.border,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          slot.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: !slot.available
                                ? AppColors.textMuted
                                : isSelected
                                    ? Colors.white
                                    : AppColors.textPrimary,
                            decoration: !slot.available
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                        if (!slot.available && slot.reason != null)
                          Text(
                            slot.reason!,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),

          if (!_isReschedule) ...[
            const SizedBox(height: 18),
            const Text(
              '3. Reason for Visit (Optional)',
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            SoftCard(
              borderRadius: 16,
              padding: const EdgeInsets.all(4),
              child: TextField(
                controller: _notesCtrl,
                maxLines: 2,
                maxLength: 200,
                decoration: const InputDecoration(
                  hintText: 'e.g. Fever, routine checkup, follow-up...',
                  counterText: '',
                  fillColor: AppColors.surface,
                ),
              ),
            ),
          ],

          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.errorSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _error!,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onErrorContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: 22),
          FilledButton.icon(
            onPressed: (_loading || _submitting || _selectedSlotTime == null)
                ? null
                : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.event_available_rounded),
            label: Text(
              _submitting
                  ? 'Saving...'
                  : _isReschedule
                      ? 'Save New Time'
                      : 'Confirm Appointment',
            ),
          ),
        ],
      ),
    );
  }
}
