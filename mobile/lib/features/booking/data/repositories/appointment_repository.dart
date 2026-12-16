import '../../../../core/network/api_client.dart';
import '../models/appointment_models.dart';

class AppointmentRepository {
  AppointmentRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<DoctorSlots> getDoctorSlots(String doctorId, String dateIso) async {
    final data = await _apiClient.get(
      '/appointments/doctors/$doctorId/slots?date=$dateIso',
    );
    return DoctorSlots.fromJson(data as Map<String, dynamic>);
  }

  Future<AppointmentItem> bookAppointment({
    required String doctorId,
    required String dateIso,
    required String slotTime,
    String? notes,
  }) async {
    final data = await _apiClient.post(
      '/appointments',
      body: {
        'doctorId': doctorId,
        'date': dateIso,
        'slotTime': slotTime,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return AppointmentItem.fromJson(data as Map<String, dynamic>);
  }

  Future<List<AppointmentItem>> getMyAppointments() async {
    final data = await _apiClient.get('/appointments/my');
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(AppointmentItem.fromJson)
        .toList();
  }

  Future<AppointmentItem> rescheduleAppointment({
    required String appointmentId,
    required String dateIso,
    required String slotTime,
  }) async {
    final data = await _apiClient.put(
      '/appointments/$appointmentId/reschedule',
      body: {
        'date': dateIso,
        'slotTime': slotTime,
      },
    );
    return AppointmentItem.fromJson(data as Map<String, dynamic>);
  }

  Future<AppointmentItem> checkInAppointment(String appointmentId) async {
    final data = await _apiClient.post('/appointments/$appointmentId/check-in');
    return AppointmentItem.fromJson(data as Map<String, dynamic>);
  }

  Future<AppointmentItem> cancelAppointment(String appointmentId) async {
    final data = await _apiClient.post('/appointments/$appointmentId/cancel');
    return AppointmentItem.fromJson(data as Map<String, dynamic>);
  }

  Future<List<AppointmentItem>> getDoctorAppointments({String? dateIso}) async {
    final path = (dateIso != null && dateIso.isNotEmpty)
        ? '/doctor/appointments?date=$dateIso'
        : '/doctor/appointments';
    final data = await _apiClient.get(path);
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(AppointmentItem.fromJson)
        .toList();
  }
}
