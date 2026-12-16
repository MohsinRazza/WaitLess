import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/session_storage.dart';
import '../../features/auth/data/models/patient_user.dart';
import '../../features/auth/data/repositories/auth_repository.dart';

class WaitLessState extends ChangeNotifier {
  WaitLessState({
    SessionStorage? storage,
    ApiClient? apiClient,
    AuthRepository? authRepository,
  }) : _storage = storage ?? SessionStorage(),
       _apiClient = apiClient ?? ApiClient() {
    _authRepository = authRepository ?? AuthRepository(_apiClient);
  }

  final SessionStorage _storage;
  final ApiClient _apiClient;
  late final AuthRepository _authRepository;

  PatientUser? _user;
  bool _initialized = false;
  bool _loading = false;

  PatientUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitialized => _initialized;
  bool get isLoading => _loading;

  Future<void> init() async {
    final savedToken = await _storage.getToken();
    final savedUser = await _storage.getUser();
    if (savedToken != null && savedToken.isNotEmpty) {
      _apiClient.setAuthToken(savedToken);
      if (!AppConfig.useMockAuth) {
        try {
          final freshUser = await _authRepository.getCurrentUser();
          _user = freshUser;
          await _storage.saveSession(savedToken, freshUser.toJson());
        } on ApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            _apiClient.setAuthToken(null);
            await _storage.clear();
          } else if (savedUser != null) {
            _user = PatientUser.fromJson(savedUser);
          }
        }
      } else if (savedUser != null) {
        _user = PatientUser.fromJson(savedUser);
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<List<HospitalOption>> fetchRegisteredHospitals({String? query}) async {
    if (AppConfig.useMockAuth) {
      return const [];
    }
    return _authRepository.fetchHospitals(query: query);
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
      final isEmail = identifier.contains('@');
      final user = PatientUser(
        id: 'pat-001',
        name: 'Ali Raza',
        email: isEmail ? identifier.trim() : 'ali.raza@example.com',
        phone: isEmail ? '+92 300 1234567' : identifier.trim(),
        role: UserRole.patient,
        dateOfBirth: '1998-05-14',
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
    required bool solo,
    HospitalOption? hospital,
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
          solo: solo,
          hospitalId: hospital?.id,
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
        solo: solo,
        hospitalId: solo ? null : hospital?.id,
        hospitalName: solo ? null : hospital?.name,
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
