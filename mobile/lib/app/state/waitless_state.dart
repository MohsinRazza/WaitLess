import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/session_storage.dart';
import '../../features/auth/data/models/patient_user.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/booking/data/repositories/appointment_repository.dart';
import '../../features/home/data/models/directory_models.dart';
import '../../features/home/data/repositories/directory_repository.dart';
import '../../features/queue/data/repositories/queue_repository.dart';

class WaitLessState extends ChangeNotifier {
  WaitLessState({
    SessionStorage? storage,
    ApiClient? apiClient,
    AuthRepository? authRepository,
    DirectoryRepository? directoryRepository,
    QueueRepository? queueRepository,
    AppointmentRepository? appointmentRepository,
  }) : _storage = storage ?? SessionStorage(),
       _apiClient = apiClient ?? ApiClient() {
    _authRepository = authRepository ?? AuthRepository(_apiClient);
    _directoryRepository =
        directoryRepository ?? DirectoryRepository(_apiClient);
    _queueRepository = queueRepository ?? QueueRepository(_apiClient);
    _appointmentRepository =
        appointmentRepository ?? AppointmentRepository(_apiClient);
  }

  final SessionStorage _storage;
  final ApiClient _apiClient;
  late final AuthRepository _authRepository;
  late final DirectoryRepository _directoryRepository;
  late final QueueRepository _queueRepository;
  late final AppointmentRepository _appointmentRepository;

  QueueRepository get queueRepository => _queueRepository;
  AppointmentRepository get appointmentRepository => _appointmentRepository;
  String get apiBaseUrl => _apiClient.baseUrl;

  PatientUser? _user;
  bool _initialized = false;
  bool _loading = false;

  PatientUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitialized => _initialized;
  bool get isLoading => _loading;

  Future<void> init() async {
    // Load any custom saved server URL (e.g. Linux PC Wi-Fi IP)
    final savedUrl = await _storage.getApiBaseUrl();
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _apiClient.setBaseUrl(savedUrl);
    }
    // Always start on the login screen when the app launches.
    _user = null;
    _apiClient.setAuthToken(null);
    await _storage.clear();
    _initialized = true;
    notifyListeners();
  }

  Future<void> updateApiBaseUrl(String url) async {
    _apiClient.setBaseUrl(url);
    await _storage.saveApiBaseUrl(_apiClient.baseUrl);
    notifyListeners();
  }

  Future<void> testServerHealth([String? overrideUrl]) {
    return _apiClient.testServerHealth(overrideUrl);
  }

  Future<List<DirectoryHospital>> fetchDirectoryHospitals({
    String? query,
  }) async {
    if (AppConfig.useMockAuth) return const [];
    return _directoryRepository.fetchHospitals(query: query);
  }

  Future<List<DirectoryDepartment>> fetchDirectoryDepartments({
    String? query,
  }) async {
    if (AppConfig.useMockAuth) return const [];
    return _directoryRepository.fetchDepartments(query: query);
  }

  Future<List<DirectoryDoctor>> fetchDirectoryDoctors({
    String? departmentId,
    String? hospitalId,
    bool? solo,
    String? query,
  }) async {
    if (AppConfig.useMockAuth) return const [];
    return _directoryRepository.fetchDoctors(
      departmentId: departmentId,
      hospitalId: hospitalId,
      solo: solo,
      query: query,
    );
  }

  Future<void> login(String identifier, String password) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.login(
          identifier: identifier,
          password: password,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 400));
      final normalized = identifier.trim().toLowerCase();
      final isEmail = normalized.contains('@');
      final role = normalized.startsWith('admin')
          ? UserRole.admin
          : normalized.startsWith('doctor')
              ? UserRole.doctor
              : UserRole.patient;
      final user = PatientUser(
        id: '${role.apiValue.toLowerCase()}-001',
        name: switch (role) {
          UserRole.admin => 'Hospital Admin',
          UserRole.doctor => 'Dr. Usman Tariq',
          UserRole.patient => 'Ali Raza',
        },
        email: isEmail
            ? normalized
            : '${role.apiValue.toLowerCase()}@waitless.com',
        phone: isEmail ? '+923003333333' : identifier.trim(),
        role: role,
        dateOfBirth: role == UserRole.patient ? '1998-05-14' : null,
        specialization: role == UserRole.doctor ? 'Heart Specialist' : null,
        departmentName: role == UserRole.doctor ? 'Cardiology' : null,
        hospitalName: role == UserRole.patient
            ? null
            : 'Aziz Bhatti Shaheed Hospital',
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? dateOfBirth,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.registerPatient(
          name: name,
          email: email,
          phone: phone,
          password: password,
          dateOfBirth: dateOfBirth,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 400));
      final user = PatientUser(
        id: 'pat-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: UserRole.patient,
        dateOfBirth: dateOfBirth,
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> registerDoctor({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String specialization,
    DirectoryDepartment? department,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.registerDoctor(
          name: name,
          email: email,
          phone: phone,
          password: password,
          specialization: specialization,
          departmentId: department?.id,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 400));
      final user = PatientUser(
        id: 'doc-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: UserRole.doctor,
        specialization: specialization.trim(),
        departmentId: department?.id,
        departmentName: department?.name,
        hospitalName: 'Aziz Bhatti Shaheed Hospital',
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> registerAdmin({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String hospitalName,
    required String hospitalAddress,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.registerAdmin(
          name: name,
          email: email,
          phone: phone,
          password: password,
          hospitalName: hospitalName,
          hospitalAddress: hospitalAddress,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 400));
      final hospId = 'hosp-${DateTime.now().millisecondsSinceEpoch}';
      final user = PatientUser(
        id: 'adm-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: UserRole.admin,
        hospitalId: hospId,
        hospitalName: hospitalName.trim(),
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _user = null;
    _apiClient.setAuthToken(null);
    await _storage.clear();
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
    String? dateOfBirth,
  }) async {
    if (_user == null) return;
    if (!AppConfig.useMockAuth) {
      final updated = await _authRepository.updateProfile(
        name: name,
        phone: phone,
        dateOfBirth: dateOfBirth,
      );
      _user = updated;
      final token = await _storage.getToken();
      if (token != null) {
        await _storage.saveSession(token, updated.toJson());
      }
      notifyListeners();
      return;
    }

    _user = _user!.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      dateOfBirth: dateOfBirth,
    );
    await _storage.saveSession('demo-jwt-token', _user!.toJson());
    notifyListeners();
  }
}
