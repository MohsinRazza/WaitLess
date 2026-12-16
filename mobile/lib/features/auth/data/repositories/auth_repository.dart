import '../../../../core/network/api_client.dart';
import '../models/patient_user.dart';

class AuthSession {
  const AuthSession({
    required this.token,
    required this.user,
  });

  final String token;
  final PatientUser user;
}

class AuthRepository {
  AuthRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<AuthSession> login({
    required String identifier,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/auth/login',
      body: {
        'identifier': identifier.trim(),
        'password': password,
      },
    );
    return _parseAuthSession(data);
  }

  Future<AuthSession> registerPatient({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? dateOfBirth,
  }) async {
    final data = await _apiClient.post(
      '/auth/register/patient',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        if (dateOfBirth != null && dateOfBirth.trim().isNotEmpty)
          'dateOfBirth': dateOfBirth.trim(),
      },
    );
    return _parseAuthSession(data);
  }

  Future<PatientUser> getCurrentUser() async {
    final data = await _apiClient.get('/auth/me');
    return _parsePatientUser(data);
  }

  Future<PatientUser> updateProfile({
    required String name,
    required String phone,
    String? dateOfBirth,
  }) async {
    final data = await _apiClient.put(
      '/auth/me',
      body: {
        'name': name.trim(),
        'phone': phone.trim(),
        'dateOfBirth':
            (dateOfBirth != null && dateOfBirth.trim().isNotEmpty)
                ? dateOfBirth.trim()
                : null,
      },
    );
    return _parsePatientUser(data);
  }

  AuthSession _parseAuthSession(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw ApiException('Unexpected authentication response from server.');
    }
    final token = data['token'] as String?;
    final userRaw = data['user'];
    if (token == null || token.isEmpty || userRaw is! Map<String, dynamic>) {
      throw ApiException('Invalid authentication payload from server.');
    }
    final user = _parsePatientUser(userRaw);
    return AuthSession(token: token, user: user);
  }

  PatientUser _parsePatientUser(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw ApiException('Unexpected user profile response from server.');
    }
    final role = data['role'] as String?;
    if (role != null && role != 'PATIENT') {
      throw ApiException(
        'This mobile app is for patients only. Please sign in on the web portal.',
      );
    }
    return PatientUser.fromJson(data);
  }
}
