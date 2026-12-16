import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../data/models/hospital_models.dart';

class BookAppointmentScreen extends StatefulWidget {
  const BookAppointmentScreen({
    super.key,
    required this.state,
    required this.onBooked,
  });

  final WaitLessState state;
  final VoidCallback onBooked;

  @override
  State<BookAppointmentScreen> createState() => _BookAppointmentScreenState();
}

class _BookAppointmentScreenState extends State<BookAppointmentScreen> {
  Hospital? _selectedHospital;
  Department? _selectedDepartment;
  Doctor? _selectedDoctor;
  int _slotIndex = 0;

  @override
  void initState() {
    super.initState();
    final hospitals = widget.state.hospitals;
    if (hospitals.isNotEmpty) {
      _selectedHospital = hospitals.first;
      final depts = widget.state.departmentsForHospital(hospitals.first.id);
      if (depts.isNotEmpty) {
        _selectedDepartment = depts.first;
        final docs = widget.state.doctorsForDepartment(depts.first.id);
        if (docs.isNotEmpty) _selectedDoctor = docs.first;
      }
    }
  }

  DateTime get _selectedDateTime {
    final now = DateTime.now();
    switch (_slotIndex) {
      case 1:
        return now.add(const Duration(hours: 2));
      case 2:
        return DateTime(now.year, now.month, now.day + 1, 10, 0);
      default:
        return now;
    }
  }

  Future<void> _confirmBooking() async {
    if (_selectedHospital == null ||
        _selectedDepartment == null ||
        _selectedDoctor == null) {
      return;
    }

    final token = await widget.state.bookAppointmentAndGetToken(
      hospital: _selectedHospital!,
      department: _selectedDepartment!,
      doctor: _selectedDoctor!,
      scheduledAt: _selectedDateTime,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Token ${token.tokenNumber} issued!'),
        backgroundColor: AppColors.success,
      ),
    );
    Navigator.of(context).pop();
    widget.onBooked();
  }

  @override
  Widget build(BuildContext context) {
    final hospitals = widget.state.hospitals;
    final departments = _selectedHospital != null
        ? widget.state.departmentsForHospital(_selectedHospital!.id)
        : <Department>[];
    final doctors = _selectedDepartment != null
        ? widget.state.doctorsForDepartment(_selectedDepartment!.id)
        : <Doctor>[];
    final estimate = _selectedDoctor != null
        ? widget.state.estimateWait(_selectedDoctor!)
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Book & Get Token')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const _SectionLabel('1. Select Hospital'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppColors.cardShadow,
            ),
            child: DropdownButtonFormField<Hospital>(
              initialValue: _selectedHospital,
              isExpanded: true,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.local_hospital_outlined),
              ),
              items: hospitals
                  .map(
                    (h) => DropdownMenuItem(
                      value: h,
                      child: Text(h.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (h) {
                if (h == null) return;
                final nextDepts = widget.state.departmentsForHospital(h.id);
                final nextDept = nextDepts.isNotEmpty ? nextDepts.first : null;
                final nextDocs = nextDept != null
                    ? widget.state.doctorsForDepartment(nextDept.id)
                    : <Doctor>[];
                setState(() {
                  _selectedHospital = h;
                  _selectedDepartment = nextDept;
                  _selectedDoctor = nextDocs.isNotEmpty ? nextDocs.first : null;
                });
              },
            ),
          ),
          const SizedBox(height: 20),
          const _SectionLabel('2. Select Department'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: departments.map((dept) {
              final selected = dept.id == _selectedDepartment?.id;
              return Container(
                decoration: BoxDecoration(
                  color: selected ? AppColors.primarySurface : AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: AppColors.cardShadow,
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      final nextDocs =
                          widget.state.doctorsForDepartment(dept.id);
                      setState(() {
                        _selectedDepartment = dept;
                        _selectedDoctor =
                            nextDocs.isNotEmpty ? nextDocs.first : null;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Text(
                        dept.name,
                        style: TextStyle(
                          fontSize: 13.5,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textPrimary,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          const _SectionLabel('3. Select Available Doctor'),
          const SizedBox(height: 8),
          if (doctors.isEmpty)
            const SoftCard(
              child: Text('No doctors available in this department.'),
            )
          else
            ...doctors.map((doc) {
              final selected = doc.id == _selectedDoctor?.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SoftCard(
                  isSelected: selected,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(14),
                  onTap: () => setState(() => _selectedDoctor = doc),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: selected
                            ? AppColors.primary
                            : AppColors.primarySurface,
                        foregroundColor:
                            selected ? Colors.white : AppColors.primary,
                        child: const Icon(Icons.person_outline),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              doc.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              '${doc.specialization} • ~${doc.avgConsultMinutes.round()} min/patient',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primarySurface
                              : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${doc.currentQueueLength} waiting',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          const _SectionLabel('4. Select Date / Slot'),
          const SizedBox(height: 8),
          Row(
            children: [
              _SlotOption(
                label: 'Now (Walk-in)',
                selected: _slotIndex == 0,
                onTap: () => setState(() => _slotIndex = 0),
              ),
              const SizedBox(width: 8),
              _SlotOption(
                label: 'Today +2h',
                selected: _slotIndex == 1,
                onTap: () => setState(() => _slotIndex = 1),
              ),
              const SizedBox(width: 8),
              _SlotOption(
                label: 'Tomorrow 10 AM',
                selected: _slotIndex == 2,
                onTap: () => setState(() => _slotIndex = 2),
              ),
            ],
          ),
          if (estimate != null) ...[
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppColors.heroShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: AppColors.accentLight,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'AI Wait Time Estimate',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _PreviewMetric(
                        label: 'Patients Ahead',
                        value: '${estimate.patientsAhead}',
                      ),
                      _PreviewMetric(
                        label: 'Predicted Wait',
                        value: '${estimate.waitMinutes} min',
                      ),
                      _PreviewMetric(
                        label: 'Est. Turn',
                        value: DateFormat('h:mm a').format(estimate.predictedStart),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 22),
          ListenableBuilder(
            listenable: widget.state,
            builder: (context, _) {
              return FilledButton.icon(
                onPressed: (_selectedDoctor == null || widget.state.isLoading)
                    ? null
                    : _confirmBooking,
                icon: const Icon(Icons.confirmation_number_outlined),
                label: Text(
                  widget.state.isLoading
                      ? 'Issuing Token...'
                      : 'Confirm & Get Digital Token',
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _SlotOption extends StatelessWidget {
  const _SlotOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppColors.cardShadow,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewMetric extends StatelessWidget {
  const _PreviewMetric({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: Colors.white70),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
