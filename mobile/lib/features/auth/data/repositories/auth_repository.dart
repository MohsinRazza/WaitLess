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

  Future<AuthSession> registerDoctor({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String specialization,
    String? departmentId,
  }) async {
    final data = await _apiClient.post(
      '/auth/register/doctor',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'specialization': specialization.trim(),
        'solo': false,
        if (departmentId != null && departmentId.isNotEmpty)
          'departmentId': departmentId,
      },
    );
    return _parseAuthSession(data);
  }

  Future<AuthSession> registerAdmin({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String hospitalName,
    required String hospitalAddress,
  }) async {
    final data = await _apiClient.post(
      '/auth/register/admin',
      body: {
        'name': name.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'password': password,
        'hospitalName': hospitalName.trim(),
        'hospitalAddress': hospitalAddress.trim(),
      },
    );
    return _parseAuthSession(data);
  }

  Future<PatientUser> getCurrentUser() async {
    final data = await _apiClient.get('/auth/me');
    return _parseUser(data);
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
    return _parseUser(data);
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
    return AuthSession(token: token, user: _parseUser(userRaw));
  }

  PatientUser _parseUser(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw ApiException('Unexpected user profile response from server.');
    }
    return PatientUser.fromJson(data);
  }
}
