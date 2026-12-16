import 'package:flutter/material.dart';

import '../../../../app/state/waitless_state.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../core/widgets/waitless_logo.dart';
import '../../data/models/patient_user.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.state});

  final WaitLessState state;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _dobCtrl = TextEditingController();
  final _specializationCtrl = TextEditingController();
  final _hospitalNameCtrl = TextEditingController();
  final _hospitalAddressCtrl = TextEditingController();

  static const _testAccounts = [
    (
      role: UserRole.patient,
      shortLabel: 'Patient',
      email: 'patient@waitless.com',
      password: 'password123',
      icon: Icons.person_outline_rounded,
    ),
    (
      role: UserRole.doctor,
      shortLabel: 'Doctor',
      email: 'doctor@waitless.com',
      password: 'password123',
      icon: Icons.medical_services_outlined,
    ),
    (
      role: UserRole.admin,
      shortLabel: 'Admin',
      email: 'admin@waitless.com',
      password: 'password123',
      icon: Icons.admin_panel_settings_outlined,
    ),
  ];

  void _fillTestCredentials(String email, String password) {
    setState(() {
      _isRegister = false;
      _emailCtrl.text = email;
      _passwordCtrl.text = password;
    });
  }

  bool _isRegister = false;
  bool _obscurePassword = true;
  UserRole _selectedRole = UserRole.patient;

  // Doctor registration state
  bool _isSolo = false;
  bool _loadingHospitals = false;
  String? _hospitalLoadError;
  List<HospitalOption> _hospitals = const [];
  HospitalOption? _selectedHospital;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _dobCtrl.dispose();
    _specializationCtrl.dispose();
    _hospitalNameCtrl.dispose();
    _hospitalAddressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadHospitals() async {
    setState(() {
      _loadingHospitals = true;
      _hospitalLoadError = null;
    });
    try {
      final list = await widget.state.fetchRegisteredHospitals();
      if (!mounted) return;
      setState(() {
        _hospitals = list;
        if (_selectedHospital != null &&
            !list.any((h) => h.id == _selectedHospital!.id)) {
          _selectedHospital = null;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _hospitalLoadError = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loadingHospitals = false);
      }
    }
  }

  void _onSelectRole(UserRole role) {
    if (_selectedRole == role) return;
    setState(() => _selectedRole = role);
    if (role == UserRole.doctor && !_isSolo && _hospitals.isEmpty) {
      _loadHospitals();
    }
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    final y = picked.year.toString().padLeft(4, '0');
    final m = picked.month.toString().padLeft(2, '0');
    final d = picked.day.toString().padLeft(2, '0');
    _dobCtrl.text = '$y-$m-$d';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    if (_isRegister &&
        _selectedRole == UserRole.doctor &&
        !_isSolo &&
        _selectedHospital == null) {
      _showError('Please select a hospital or enable Solo Practice.');
      return;
    }

    try {
      if (!_isRegister) {
        await widget.state.login(_emailCtrl.text, _passwordCtrl.text);
        return;
      }

      switch (_selectedRole) {
        case UserRole.patient:
          await widget.state.register(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            password: _passwordCtrl.text,
            dateOfBirth:
                _dobCtrl.text.trim().isEmpty ? null : _dobCtrl.text.trim(),
          );
        case UserRole.doctor:
          await widget.state.registerDoctor(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            password: _passwordCtrl.text,
            specialization: _specializationCtrl.text,
            solo: _isSolo,
            hospital: _isSolo ? null : _selectedHospital,
          );
        case UserRole.admin:
          await widget.state.registerAdmin(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            phone: _phoneCtrl.text,
            password: _passwordCtrl.text,
            hospitalName: _hospitalNameCtrl.text,
            hospitalAddress: _hospitalAddressCtrl.text,
          );
      }
    } catch (e) {
      if (!mounted) return;
      _showError(e.toString());
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.error,
      ),
    );
  }

  String get _headingText {
    if (!_isRegister) return 'Welcome Back';
    return switch (_selectedRole) {
      UserRole.patient => 'Create Patient Account',
      UserRole.doctor => 'Create Doctor Account',
      UserRole.admin => 'Create Hospital Admin',
    };
  }

  String get _subtitleText {
    if (!_isRegister) {
      return 'Sign in as a Patient, Doctor, or Hospital Admin';
    }
    return switch (_selectedRole) {
      UserRole.patient => 'Register to book appointments & track live queues',
      UserRole.doctor =>
        'Join a registered hospital or register your solo practice',
      UserRole.admin =>
        'Register your hospital & admin account (full admin controls are on the web portal)',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: WaitLessLogo(size: 56, wordmarkSize: 28)),
                  const SizedBox(height: 10),
                  const Text(
                    AppConfig.appTagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  SoftCard(
                    borderRadius: 24,
                    padding: const EdgeInsets.all(22),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_isRegister) ...[
                            _RoleSelector(
                              selected: _selectedRole,
                              onSelected: _onSelectRole,
                            ),
                            const SizedBox(height: 18),
                          ],
                          Text(
                            _headingText,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: -0.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _subtitleText,
                            style: const TextStyle(
                              fontSize: 13.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_isRegister) ...[
                            _FieldShell(
                              child: TextFormField(
                                controller: _nameCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  labelText: _selectedRole == UserRole.admin
                                      ? 'Admin Full Name'
                                      : 'Full Name',
                                  prefixIcon: const Icon(Icons.person_outline),
                                  fillColor: AppColors.background,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 2)
                                        ? 'Enter your full name'
                                        : null,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _FieldShell(
                              child: TextFormField(
                                controller: _phoneCtrl,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Phone Number',
                                  prefixIcon: Icon(Icons.phone_outlined),
                                  fillColor: AppColors.background,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 7)
                                        ? 'Enter a valid phone number'
                                        : null,
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          _FieldShell(
                            child: TextFormField(
                              controller: _emailCtrl,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              decoration: InputDecoration(
                                labelText:
                                    _isRegister ? 'Email' : 'Email or Phone',
                                prefixIcon: const Icon(Icons.alternate_email),
                                fillColor: AppColors.background,
                              ),
                              validator: (v) {
                                final text = v?.trim() ?? '';
                                if (text.isEmpty) return 'Required';
                                if (_isRegister && !text.contains('@')) {
                                  return 'Enter a valid email address';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          _FieldShell(
                            child: TextFormField(
                              controller: _passwordCtrl,
                              obscureText: _obscurePassword,
                              textInputAction: _isRegister
                                  ? TextInputAction.next
                                  : TextInputAction.done,
                              decoration: InputDecoration(
                                labelText: 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                fillColor: AppColors.background,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                ),
                              ),
                              validator: (v) => (v == null || v.length < 6)
                                  ? 'Minimum 6 characters'
                                  : null,
                            ),
                          ),
                          if (_isRegister &&
                              _selectedRole == UserRole.patient) ...[
                            const SizedBox(height: 14),
                            _FieldShell(
                              child: TextFormField(
                                controller: _dobCtrl,
                                readOnly: true,
                                onTap: _pickDateOfBirth,
                                decoration: InputDecoration(
                                  labelText: 'Date of Birth (Optional)',
                                  hintText: 'YYYY-MM-DD',
                                  prefixIcon: const Icon(Icons.cake_outlined),
                                  fillColor: AppColors.background,
                                  suffixIcon: IconButton(
                                    icon: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 20,
                                    ),
                                    onPressed: _pickDateOfBirth,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (_isRegister &&
                              _selectedRole == UserRole.doctor) ...[
                            const SizedBox(height: 14),
                            _FieldShell(
                              child: TextFormField(
                                controller: _specializationCtrl,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: 'Specialization',
                                  hintText: 'e.g. Cardiology, General Medicine',
                                  prefixIcon: Icon(
                                    Icons.medical_services_outlined,
                                  ),
                                  fillColor: AppColors.background,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 2)
                                        ? 'Enter your specialization'
                                        : null,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              decoration: BoxDecoration(
                                color: AppColors.background,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: SwitchListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 2,
                                ),
                                title: const Text(
                                  'Solo Practice',
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Independent clinic (not attached to a hospital)',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                value: _isSolo,
                                onChanged: (val) {
                                  setState(() => _isSolo = val);
                                  if (!val && _hospitals.isEmpty) {
                                    _loadHospitals();
                                  }
                                },
                              ),
                            ),
                            if (!_isSolo) ...[
                              const SizedBox(height: 14),
                              _buildHospitalPicker(),
                            ],
                          ],
                          if (_isRegister &&
                              _selectedRole == UserRole.admin) ...[
                            const SizedBox(height: 14),
                            _FieldShell(
                              child: TextFormField(
                                controller: _hospitalNameCtrl,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(
                                  labelText: 'Hospital Name',
                                  prefixIcon: Icon(
                                    Icons.local_hospital_outlined,
                                  ),
                                  fillColor: AppColors.background,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 2)
                                        ? 'Enter hospital name'
                                        : null,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _FieldShell(
                              child: TextFormField(
                                controller: _hospitalAddressCtrl,
                                textInputAction: TextInputAction.done,
                                decoration: const InputDecoration(
                                  labelText: 'Hospital Address',
                                  prefixIcon: Icon(Icons.location_on_outlined),
                                  fillColor: AppColors.background,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().length < 3)
                                        ? 'Enter hospital address'
                                        : null,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.primarySurface,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.info_outline_rounded,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Admin accounts created here register your hospital. Full administrative tools will be accessed on the web portal.',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.35,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          ListenableBuilder(
                            listenable: widget.state,
                            builder: (context, _) {
                              return FilledButton(
                                onPressed:
                                    widget.state.isLoading ? null : _submit,
                                child: widget.state.isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _isRegister
                                            ? 'Register as ${_selectedRole.label}'
                                            : 'Log In',
                                      ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isRegister = !_isRegister;
                      });
                      if (_isRegister &&
                          _selectedRole == UserRole.doctor &&
                          !_isSolo &&
                          _hospitals.isEmpty) {
                        _loadHospitals();
                      }
                    },
                    child: Text(
                      _isRegister
                          ? 'Already have an account? Log In'
                          : 'New to WaitLess? Create an account',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (!_isRegister) ...[
                    const SizedBox(height: 8),
                    _buildTestCredentialsCard(),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTestCredentialsCard() {
    return SoftCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(
                Icons.science_outlined,
                size: 18,
                color: AppColors.accent,
              ),
              SizedBox(width: 8),
              Text(
                'Test Credentials (Tap to Auto-Fill)',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: _testAccounts.map((acc) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: acc.role == UserRole.admin ? 0 : 8,
                  ),
                  child: OutlinedButton(
                    onPressed: () =>
                        _fillTestCredentials(acc.email, acc.password),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.background,
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(42),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(acc.icon, size: 16),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            acc.shortLabel,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 10),
          ..._testAccounts.map(
            (acc) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 60,
                    child: Text(
                      acc.shortLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${acc.email}  /  ${acc.password}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHospitalPicker() {
    if (_loadingHospitals) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Row(
          children: [
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text(
              'Loading registered hospitals...',
              style: TextStyle(fontSize: 13.5, color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    if (_hospitalLoadError != null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.onErrorContainer,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _hospitalLoadError!,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.onErrorContainer,
                ),
              ),
            ),
            TextButton(
              onPressed: _loadHospitals,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_hospitals.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.warningSurface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: AppColors.warning,
              size: 18,
            ),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'No hospitals registered yet. Register a hospital as Admin first, or enable Solo Practice.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Refresh hospitals',
              onPressed: _loadHospitals,
              icon: const Icon(Icons.refresh_rounded, size: 18),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.local_hospital_outlined,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<HospitalOption>(
                isExpanded: true,
                hint: const Text(
                  'Select Hospital',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                value: _selectedHospital,
                items: _hospitals
                    .map(
                      (h) => DropdownMenuItem<HospitalOption>(
                        value: h,
                        child: Text(
                          h.address.isNotEmpty
                              ? '${h.name} — ${h.address}'
                              : h.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setState(() => _selectedHospital = val),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Refresh hospitals',
            onPressed: _loadHospitals,
            icon: const Icon(Icons.refresh_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _RoleSelector extends StatelessWidget {
  const _RoleSelector({
    required this.selected,
    required this.onSelected,
  });

  final UserRole selected;
  final ValueChanged<UserRole> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: UserRole.values.map((role) {
          final isSelected = role == selected;
          final shortLabel = switch (role) {
            UserRole.patient => 'Patient',
            UserRole.doctor => 'Doctor',
            UserRole.admin => 'Admin',
          };
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelected(role),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  shortLabel,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FieldShell extends StatelessWidget {
  const _FieldShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: child,
    );
  }
}
