import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../booking/data/models/appointment_models.dart';
import '../../../booking/presentation/screens/book_appointment_screen.dart';
import '../../../queue/data/models/queue_models.dart';
import '../../data/models/directory_models.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({
    super.key,
    required this.state,
    this.activeTicket,
    this.onOpenMyTicket,
    this.onTicketIssued,
    this.onAppointmentBooked,
  });

  final WaitLessState state;
  final PatientTicket? activeTicket;
  final VoidCallback? onOpenMyTicket;
  final VoidCallback? onTicketIssued;
  final ValueChanged<AppointmentItem>? onAppointmentBooked;

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  static const _filterNone = '__NONE__';

  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  DirectoryHospital? _hospital;
  List<DirectoryDepartment> _departments = const [];
  List<DirectoryDoctor> _doctors = const [];

  String _selectedDepartmentId = _filterNone;
  bool _loading = true;
  bool _loadingDoctors = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        _applyDepartmentFilter(_selectedDepartmentId);
      }
    });
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hospitals = await widget.state.fetchDirectoryHospitals();
      final departments = await widget.state.fetchDirectoryDepartments();
      if (!mounted) return;

      var deptFilter = _selectedDepartmentId;
      if (deptFilter != _filterNone &&
          !departments.any((d) => d.id == deptFilter)) {
        deptFilter = _filterNone;
      }

      final doctors = await _fetchDoctorsForDepartment(deptFilter);
      if (!mounted) return;
      setState(() {
        _hospital = hospitals.isNotEmpty ? hospitals.first : null;
        _departments = departments;
        _selectedDepartmentId = deptFilter;
        _doctors = doctors;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<List<DirectoryDoctor>> _fetchDoctorsForDepartment(String deptFilter) {
    final query = _searchCtrl.text.trim();
    return widget.state.fetchDirectoryDoctors(
      departmentId: deptFilter == _filterNone ? null : deptFilter,
      query: query,
    );
  }

  Future<void> _applyDepartmentFilter(String deptFilter) async {
    setState(() {
      _selectedDepartmentId = deptFilter;
      _loadingDoctors = true;
      _error = null;
    });
    try {
      final doctors = await _fetchDoctorsForDepartment(deptFilter);
      if (!mounted) return;
      setState(() => _doctors = doctors);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loadingDoctors = false);
      }
    }
  }

  DirectoryDepartment? get _selectedDepartment {
    if (_selectedDepartmentId == _filterNone) return null;
    for (final dep in _departments) {
      if (dep.id == _selectedDepartmentId) return dep;
    }
    return null;
  }

  Future<void> _openBookAppointment(DirectoryDoctor doctor) async {
    final booked = await Navigator.of(context).push<AppointmentItem>(
      MaterialPageRoute(
        builder: (_) => BookAppointmentScreen(
          state: widget.state,
          doctorId: doctor.id,
          doctorName: doctor.name,
          specialization: doctor.specialization,
          departmentName: doctor.departmentLabel,
        ),
      ),
    );
    if (booked != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Booked with ${booked.doctorName} on ${booked.appointmentDate} (${booked.slotLabel})',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      widget.onAppointmentBooked?.call(booked);
    }
  }

  void _openGetTicket(DirectoryDoctor doctor) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _ConfirmTicketSheet(
        state: widget.state,
        doctor: doctor,
        onIssued: (ticket) {
          Navigator.of(ctx).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Ticket ${ticket.tokenNumber} issued for ${ticket.doctorName}',
              ),
              backgroundColor: AppColors.success,
            ),
          );
          widget.onTicketIssued?.call();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.state.user?.name ?? 'Patient';
    final selectedDept = _selectedDepartment;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Find a Doctor'),
            Text(
              'Hi, $userName',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadInitial,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (widget.activeTicket != null) ...[
              _buildActiveTicketBanner(widget.activeTicket!),
              const SizedBox(height: 12),
            ],
            if (_hospital != null) ...[
              _buildHospitalBanner(_hospital!),
              const SizedBox(height: 12),
            ],
            _buildSearchAndDepartmentCard(selectedDept),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              _buildErrorCard()
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      selectedDept != null
                          ? '${selectedDept.name} Doctors'
                          : 'All Departments',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_doctors.length} ${_doctors.length == 1 ? 'doctor' : 'doctors'}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loadingDoctors)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_doctors.isEmpty)
                _buildEmptyCard()
              else
                ..._doctors.map(
                  (doc) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _DoctorCard(
                      doctor: doc,
                      onGetTicket: () => _openGetTicket(doc),
                      onBookAppointment: () => _openBookAppointment(doc),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTicketBanner(PatientTicket ticket) {
    final isCalled = ticket.status == 'CALLED';
    final isInService = ticket.status == 'IN_SERVICE';
    final isGenerated = ticket.status == 'GENERATED';

    final bg = isCalled
        ? AppColors.accent
        : isInService
            ? AppColors.success
            : AppColors.accentSurface;
    final fg = (isCalled || isInService) ? Colors.white : AppColors.primary;

    final subtitle = isCalled
        ? 'It\'s your turn! Go to ${ticket.doctorName}\'s room'
        : isInService
            ? 'In consultation with ${ticket.doctorName}'
            : isGenerated
                ? 'Reserved with ${ticket.doctorName} • Tap to view'
                : '${ticket.patientsAhead} ahead • ~${ticket.estimatedWaitMinutes} min wait';

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: widget.onOpenMyTicket,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: (isCalled || isInService)
                    ? const Color(0x33FFFFFF)
                    : AppColors.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                ticket.tokenNumber,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isCalled ? 'Your Ticket Is Called!' : 'Your Active Ticket',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: (isCalled || isInService)
                          ? const Color(0xE6FFFFFF)
                          : AppColors.textSecondary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: fg),
          ],
        ),
      ),
    );
  }

  Widget _buildHospitalBanner(DirectoryHospital hospital) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.heroShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.local_hospital_rounded,
              color: AppColors.accentLight,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hospital.name,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (hospital.address.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    hospital.address,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.primarySurface,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndDepartmentCard(DirectoryDepartment? selectedDept) {
    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Pick a department and choose a doctor to get your queue ticket',
            style: TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: TextField(
              controller: _searchCtrl,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) {
                _searchDebounce?.cancel();
                _applyDepartmentFilter(_selectedDepartmentId);
              },
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search doctor or department',
                prefixIcon: const Icon(Icons.search_rounded),
                fillColor: AppColors.background,
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchDebounce?.cancel();
                          _searchCtrl.clear();
                          _applyDepartmentFilter(_selectedDepartmentId);
                        },
                      )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Department',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.category_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedDepartmentId,
                      items: [
                        const DropdownMenuItem<String>(
                          value: _filterNone,
                          child: Text('None (Show all doctors)'),
                        ),
                        ..._departments.map(
                          (d) => DropdownMenuItem<String>(
                            value: d.id,
                            child: Text(
                              '${d.name} (${d.doctorCount})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _applyDepartmentFilter(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (selectedDept != null && selectedDept.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              selectedDept.description,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return SoftCard(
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
          const Text(
            'Could not load doctors',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _error ?? 'Please check your connection and try again.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _loadInitial,
            child: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyCard() {
    final hasFilters = _selectedDepartmentId != _filterNone ||
        _searchCtrl.text.trim().isNotEmpty;
    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Icon(
            Icons.medical_services_outlined,
            size: 40,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 10),
          const Text(
            'No doctors found',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasFilters
                ? 'Try choosing None in the department list or clearing your search.'
                : 'No doctors are registered yet.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          if (hasFilters) ...[
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () {
                _searchCtrl.clear();
                _applyDepartmentFilter(_filterNone);
              },
              child: const Text('Show All Doctors'),
            ),
          ],
        ],
      ),
    );
  }
}

class _DoctorCard extends StatelessWidget {
  const _DoctorCard({
    required this.doctor,
    required this.onGetTicket,
    required this.onBookAppointment,
  });

  final DirectoryDoctor doctor;
  final VoidCallback onGetTicket;
  final VoidCallback onBookAppointment;

  @override
  Widget build(BuildContext context) {
    final initial =
        doctor.name.replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '');
    final avatarChar = initial.isNotEmpty ? initial[0].toUpperCase() : 'D';

    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: AppColors.primarySurface,
                child: Text(
                  avatarChar,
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
                      doctor.name,
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      doctor.specialization,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: doctor.available
                      ? AppColors.successSurface
                      : AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  doctor.available ? 'Available' : 'Not Available',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: doctor.available
                        ? AppColors.success
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.category_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  doctor.departmentLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 4),
              Text(
                '~${doctor.avgConsultMinutes.round()} min/patient',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!doctor.available)
            FilledButton.icon(
              onPressed: null,
              icon: const Icon(Icons.block_rounded, size: 18),
              label: const Text('Currently Unavailable'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onGetTicket,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(
                      Icons.confirmation_number_outlined,
                      size: 16,
                    ),
                    label: const Text(
                      'Get Ticket',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onBookAppointment,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.primarySurface,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(46),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.calendar_month_outlined, size: 16),
                    label: const Text(
                      'Book Slot',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _ConfirmTicketSheet extends StatefulWidget {
  const _ConfirmTicketSheet({
    required this.state,
    required this.doctor,
    required this.onIssued,
  });

  final WaitLessState state;
  final DirectoryDoctor doctor;
  final ValueChanged<PatientTicket> onIssued;

  @override
  State<_ConfirmTicketSheet> createState() => _ConfirmTicketSheetState();
}

class _ConfirmTicketSheetState extends State<_ConfirmTicketSheet> {
  QueuePreview? _preview;
  bool _loadingPreview = true;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPreview();
  }

  Future<void> _loadPreview() async {
    setState(() {
      _loadingPreview = true;
      _error = null;
    });
    try {
      final preview = await widget.state.queueRepository.getQueuePreview(
        widget.doctor.id,
      );
      if (!mounted) return;
      setState(() => _preview = preview);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loadingPreview = false);
    }
  }

  Future<void> _confirm() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final ticket = await widget.state.queueRepository.issueTicket(
        widget.doctor.id,
      );
      if (!mounted) return;
      widget.onIssued(ticket);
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
    final doc = widget.doctor;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Confirm Queue Ticket',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${doc.name} • ${doc.departmentLabel}',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 16),
            if (_loadingPreview)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_preview != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    _PreviewStat(
                      label: 'Now Serving',
                      value: _preview!.nowServing ?? 'None',
                    ),
                    _PreviewStat(
                      label: 'Ahead of You',
                      value: '${_preview!.waitingCount}',
                    ),
                    _PreviewStat(
                      label: 'Est. Wait',
                      value: _preview!.estimatedWaitMinutes == 0
                          ? 'Right away'
                          : '~${_preview!.estimatedWaitMinutes} min',
                    ),
                  ],
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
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
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: (_loadingPreview || _submitting) ? null : _confirm,
              icon: _submitting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.confirmation_number_outlined),
              label: Text(
                _submitting ? 'Getting Ticket...' : 'Confirm & Get Ticket',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewStat extends StatelessWidget {
  const _PreviewStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
