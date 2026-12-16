import '../../../../core/network/api_client.dart';
import '../models/directory_models.dart';

class DirectoryRepository {
  DirectoryRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<List<DirectoryHospital>> fetchHospitals({String? query}) async {
    final q = query?.trim();
    final path = (q != null && q.isNotEmpty)
        ? '/hospitals?q=${Uri.encodeQueryComponent(q)}'
        : '/hospitals';
    final data = await _apiClient.get(path);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(DirectoryHospital.fromJson)
        .toList();
  }

  Future<List<DirectoryDepartment>> fetchDepartments({String? query}) async {
    final q = query?.trim();
    final path = (q != null && q.isNotEmpty)
        ? '/departments?q=${Uri.encodeQueryComponent(q)}'
        : '/departments';
    final data = await _apiClient.get(path);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(DirectoryDepartment.fromJson)
        .toList();
  }

  Future<List<DirectoryDoctor>> fetchDoctors({
    String? departmentId,
    String? hospitalId,
    bool? solo,
    String? query,
    bool availableOnly = false,
  }) async {
    final params = <String>[];
    if (departmentId != null && departmentId.isNotEmpty) {
      params.add('departmentId=${Uri.encodeQueryComponent(departmentId)}');
    }
    if (hospitalId != null && hospitalId.isNotEmpty) {
      params.add('hospitalId=${Uri.encodeQueryComponent(hospitalId)}');
    }
    if (solo != null) {
      params.add('solo=$solo');
    }
    if (query != null && query.trim().isNotEmpty) {
      params.add('q=${Uri.encodeQueryComponent(query.trim())}');
    }
    if (availableOnly) {
      params.add('availableOnly=true');
    }
    final path = params.isEmpty ? '/doctors' : '/doctors?${params.join('&')}';
    final data = await _apiClient.get(path);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(DirectoryDoctor.fromJson)
        .toList();
  }
}
