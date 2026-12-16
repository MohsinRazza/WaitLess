import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/under_development_screen.dart';
import '../../data/models/directory_models.dart';

class PatientHomeScreen extends StatefulWidget {
  const PatientHomeScreen({super.key, required this.state});

  final WaitLessState state;

  @override
  State<PatientHomeScreen> createState() => _PatientHomeScreenState();
}

class _PatientHomeScreenState extends State<PatientHomeScreen> {
  static const _filterNone = '__NONE__';
  static const _filterSolo = '__SOLO__';

  final _searchCtrl = TextEditingController();

  List<DirectoryHospital> _hospitals = const [];
  List<DirectoryDoctor> _doctors = const [];

  String _selectedHospitalFilter = _filterNone;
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
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hospitals = await widget.state.fetchDirectoryHospitals();
      if (!mounted) return;

      // Reset selected hospital if it no longer exists
      var filter = _selectedHospitalFilter;
      if (filter != _filterNone &&
          filter != _filterSolo &&
          !hospitals.any((h) => h.id == filter)) {
        filter = _filterNone;
      }

      final doctors = await _fetchDoctorsForFilter(filter);
      if (!mounted) return;
      setState(() {
        _hospitals = hospitals;
        _selectedHospitalFilter = filter;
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

  Future<List<DirectoryDoctor>> _fetchDoctorsForFilter(String filter) {
    final query = _searchCtrl.text.trim();
    if (filter == _filterSolo) {
      return widget.state.fetchDirectoryDoctors(solo: true, query: query);
    }
    if (filter == _filterNone) {
      return widget.state.fetchDirectoryDoctors(query: query);
    }
    return widget.state.fetchDirectoryDoctors(
      hospitalId: filter,
      query: query,
    );
  }

  Future<void> _applyFilter(String filter) async {
    setState(() {
      _selectedHospitalFilter = filter;
      _loadingDoctors = true;
      _error = null;
    });
    try {
      final doctors = await _fetchDoctorsForFilter(filter);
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

  void _openGetTicket(DirectoryDoctor doctor) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => UnderDevelopmentScreen(
          title: 'Get Queue Ticket',
          badgeLabel: 'UNDER DEVELOPMENT',
          icon: Icons.confirmation_number_outlined,
          heading: 'Queue Ticket Coming Soon',
          message:
              'You selected ${doctor.name} (${doctor.locationLabel}). Taking a queue ticket and seeing your waiting time will be ready here soon.',
          extraContent: SoftCard(
            borderRadius: 20,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doctor.name,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  doctor.specialization,
                  style: const TextStyle(
                    fontSize: 13.5,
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
                      Icons.local_hospital_outlined,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        doctor.hospitalAddress != null &&
                                doctor.hospitalAddress!.isNotEmpty
                            ? '${doctor.locationLabel} • ${doctor.hospitalAddress}'
                            : doctor.locationLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'About ${doctor.avgConsultMinutes.round()} min per patient',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String get _selectedHospitalLabel {
    if (_selectedHospitalFilter == _filterNone) {
      return 'All hospitals & private clinics';
    }
    if (_selectedHospitalFilter == _filterSolo) {
      return 'Private clinics';
    }
    for (final h in _hospitals) {
      if (h.id == _selectedHospitalFilter) return h.name;
    }
    return 'Selected hospital';
  }

  @override
  Widget build(BuildContext context) {
    final userName = widget.state.user?.name ?? 'Patient';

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
            _buildSearchAndHospitalCard(),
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
                      _selectedHospitalLabel,
                      style: const TextStyle(
                        fontSize: 15,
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
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndHospitalCard() {
    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Choose a hospital and doctor to get your queue ticket',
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
              onSubmitted: (_) => _applyFilter(_selectedHospitalFilter),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search doctor, specialty, or hospital',
                prefixIcon: const Icon(Icons.search_rounded),
                fillColor: AppColors.background,
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () {
                          _searchCtrl.clear();
                          _applyFilter(_selectedHospitalFilter);
                        },
                      )
                    : IconButton(
                        tooltip: 'Search',
                        icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                        onPressed: () => _applyFilter(_selectedHospitalFilter),
                      ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Hospital',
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
                  Icons.local_hospital_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _selectedHospitalFilter,
                      items: [
                        const DropdownMenuItem<String>(
                          value: _filterNone,
                          child: Text('None (Show all doctors)'),
                        ),
                        ..._hospitals.map(
                          (h) => DropdownMenuItem<String>(
                            value: h.id,
                            child: Text(
                              '${h.name} (${h.doctorCount})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const DropdownMenuItem<String>(
                          value: _filterSolo,
                          child: Text('Private Clinic (No Hospital)'),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          _applyFilter(val);
                        }
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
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
    final hasFilters = _selectedHospitalFilter != _filterNone ||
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
                ? 'Try choosing None in the hospital list or clearing your search.'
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
                _applyFilter(_filterNone);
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
  });

  final DirectoryDoctor doctor;
  final VoidCallback onGetTicket;

  @override
  Widget build(BuildContext context) {
    final initial =
        doctor.name.replaceFirst(RegExp(r'^Dr\.?\s*', caseSensitive: false), '');
    final avatarChar =
        initial.isNotEmpty ? initial[0].toUpperCase() : 'D';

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
              Icon(
                doctor.solo
                    ? Icons.storefront_outlined
                    : Icons.local_hospital_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  doctor.hospitalAddress != null &&
                          doctor.hospitalAddress!.isNotEmpty
                      ? '${doctor.locationLabel} • ${doctor.hospitalAddress}'
                      : doctor.locationLabel,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 8),
              Text(
                '~${doctor.avgConsultMinutes.round()} min per patient',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: doctor.available ? onGetTicket : null,
            icon: const Icon(Icons.confirmation_number_outlined, size: 18),
            label: Text(
              doctor.available ? 'Get Queue Ticket' : 'Currently Unavailable',
            ),
          ),
        ],
      ),
    );
  }
}
