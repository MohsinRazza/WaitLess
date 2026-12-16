import '../../../../core/network/api_client.dart';
import '../models/queue_models.dart';

class QueueRepository {
  QueueRepository(this._apiClient);

  final ApiClient _apiClient;

  // --- Patient Queue Operations ---

  Future<QueuePreview> getQueuePreview(String doctorId) async {
    final data = await _apiClient.get('/queue/doctors/$doctorId/preview');
    return QueuePreview.fromJson(data as Map<String, dynamic>);
  }

  Future<PatientTicket> issueTicket(String doctorId) async {
    final data = await _apiClient.post(
      '/queue/tickets',
      body: {'doctorId': doctorId},
    );
    return PatientTicket.fromJson(data as Map<String, dynamic>);
  }

  Future<List<PatientTicket>> getMyTickets({bool includeHistory = true}) async {
    final path = includeHistory
        ? '/queue/tickets/my?includeHistory=true'
        : '/queue/tickets/my';
    final data = await _apiClient.get(path);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(PatientTicket.fromJson)
        .toList();
  }

  Future<PatientTicket> cancelTicket(String tokenId) async {
    final data = await _apiClient.post('/queue/tickets/$tokenId/cancel');
    return PatientTicket.fromJson(data as Map<String, dynamic>);
  }

  Future<PatientTicket> rejoinTicket(String tokenId) async {
    final data = await _apiClient.post('/queue/tickets/$tokenId/rejoin');
    return PatientTicket.fromJson(data as Map<String, dynamic>);
  }

  // --- Doctor Queue Operations ---

  Future<DoctorQueueBoard> getDoctorTodayQueue() async {
    final data = await _apiClient.get('/doctor/queue/today');
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }

  Future<DoctorQueueBoard> callNextPatient() async {
    final data = await _apiClient.post('/doctor/queue/call-next');
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }

  Future<DoctorQueueBoard> startConsultation(String tokenId) async {
    final data = await _apiClient.post('/doctor/queue/tokens/$tokenId/start');
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }

  Future<DoctorQueueBoard> completeConsultation(String tokenId) async {
    final data =
        await _apiClient.post('/doctor/queue/tokens/$tokenId/complete');
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }

  Future<DoctorQueueBoard> skipPatient(String tokenId) async {
    final data = await _apiClient.post('/doctor/queue/tokens/$tokenId/skip');
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }

  Future<DoctorQueueBoard> rejoinPatientAsDoctor(String tokenId) async {
    final data = await _apiClient.post('/doctor/queue/tokens/$tokenId/rejoin');
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }

  Future<DoctorQueueBoard> updateDoctorAvailability(bool available) async {
    final data = await _apiClient.patch(
      '/doctor/availability',
      body: {'available': available},
    );
    return DoctorQueueBoard.fromJson(data as Map<String, dynamic>);
  }
}
