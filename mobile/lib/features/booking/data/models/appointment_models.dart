class TimeSlot {
  const TimeSlot({
    required this.time,
    required this.label,
    required this.available,
    this.reason,
  });

  final String time;
  final String label;
  final bool available;
  final String? reason;

  factory TimeSlot.fromJson(Map<String, dynamic> json) => TimeSlot(
        time: json['time'] as String,
        label: (json['label'] as String?) ?? (json['time'] as String),
        available: (json['available'] as bool?) ?? false,
        reason: json['reason'] as String?,
      );
}

class DoctorSlots {
  const DoctorSlots({
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.departmentName,
    required this.doctorAvailable,
    required this.avgConsultMinutes,
    required this.date,
    required this.waitingCount,
    required this.estimatedWaitMinutes,
    required this.slots,
    this.hospitalName,
  });

  final String doctorId;
  final String doctorName;
  final String specialization;
  final String departmentName;
  final String? hospitalName;
  final bool doctorAvailable;
  final double avgConsultMinutes;
  final String date;
  final int waitingCount;
  final int estimatedWaitMinutes;
  final List<TimeSlot> slots;

  factory DoctorSlots.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['slots'];
    return DoctorSlots(
      doctorId: json['doctorId'] as String,
      doctorName: json['doctorName'] as String,
      specialization: (json['specialization'] as String?) ?? '',
      departmentName: (json['departmentName'] as String?) ?? 'General OPD',
      hospitalName: json['hospitalName'] as String?,
      doctorAvailable: (json['doctorAvailable'] as bool?) ?? true,
      avgConsultMinutes:
          (json['avgConsultMinutes'] as num?)?.toDouble() ?? 9.0,
      date: (json['date'] as String?) ?? '',
      waitingCount: (json['waitingCount'] as num?)?.toInt() ?? 0,
      estimatedWaitMinutes:
          (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
      slots: rawSlots is List
          ? rawSlots
              .whereType<Map<String, dynamic>>()
              .map(TimeSlot.fromJson)
              .toList()
          : const [],
    );
  }
}

class AppointmentItem {
  const AppointmentItem({
    required this.appointmentId,
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.departmentName,
    required this.patientId,
    required this.patientName,
    required this.patientPhone,
    required this.appointmentDate,
    required this.slotLabel,
    required this.status,
    required this.canReschedule,
    required this.canCancel,
    required this.canCheckIn,
    required this.estimatedWaitMinutes,
    this.tokenId,
    this.tokenNumber,
    this.tokenStatus,
    this.hospitalName,
    this.slotTime,
    this.scheduledAt,
    this.notes,
    this.createdAt,
  });

  final String appointmentId;
  final String? tokenId;
  final String? tokenNumber;
  final String? tokenStatus;
  final String doctorId;
  final String doctorName;
  final String specialization;
  final String departmentName;
  final String? hospitalName;
  final String patientId;
  final String patientName;
  final String patientPhone;
  final String appointmentDate;
  final String? slotTime;
  final String slotLabel;
  final DateTime? scheduledAt;
  final String status;
  final String? notes;
  final bool canReschedule;
  final bool canCancel;
  final bool canCheckIn;
  final int estimatedWaitMinutes;
  final DateTime? createdAt;

  bool get isUpcoming =>
      status == 'REQUESTED' ||
      status == 'CONFIRMED' ||
      status == 'CHECKED_IN' ||
      status == 'WAITING' ||
      status == 'IN_CONSULTATION';

  factory AppointmentItem.fromJson(Map<String, dynamic> json) =>
      AppointmentItem(
        appointmentId: json['appointmentId'] as String,
        tokenId: json['tokenId'] as String?,
        tokenNumber: json['tokenNumber'] as String?,
        tokenStatus: json['tokenStatus'] as String?,
        doctorId: json['doctorId'] as String,
        doctorName: json['doctorName'] as String,
        specialization: (json['specialization'] as String?) ?? '',
        departmentName: (json['departmentName'] as String?) ?? 'General OPD',
        hospitalName: json['hospitalName'] as String?,
        patientId: json['patientId'] as String,
        patientName: json['patientName'] as String,
        patientPhone: (json['patientPhone'] as String?) ?? '',
        appointmentDate: (json['appointmentDate'] as String?) ?? '',
        slotTime: json['slotTime'] as String?,
        slotLabel: (json['slotLabel'] as String?) ?? '',
        scheduledAt: json['scheduledAt'] != null
            ? DateTime.tryParse(json['scheduledAt'] as String)?.toLocal()
            : null,
        status: json['status'] as String,
        notes: json['notes'] as String?,
        canReschedule: (json['canReschedule'] as bool?) ?? false,
        canCancel: (json['canCancel'] as bool?) ?? false,
        canCheckIn: (json['canCheckIn'] as bool?) ?? false,
        estimatedWaitMinutes:
            (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String)?.toLocal()
            : null,
      );
}
