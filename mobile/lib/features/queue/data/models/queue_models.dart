class QueuePreview {
  const QueuePreview({
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.departmentName,
    required this.available,
    required this.waitingCount,
    required this.estimatedWaitMinutes,
    required this.avgConsultMinutes,
    this.hospitalName,
    this.nowServing,
    this.predictedStart,
  });

  final String doctorId;
  final String doctorName;
  final String specialization;
  final String departmentName;
  final String? hospitalName;
  final bool available;
  final String? nowServing;
  final int waitingCount;
  final int estimatedWaitMinutes;
  final DateTime? predictedStart;
  final double avgConsultMinutes;

  factory QueuePreview.fromJson(Map<String, dynamic> json) => QueuePreview(
        doctorId: json['doctorId'] as String,
        doctorName: json['doctorName'] as String,
        specialization: (json['specialization'] as String?) ?? '',
        departmentName: (json['departmentName'] as String?) ?? 'General OPD',
        hospitalName: json['hospitalName'] as String?,
        available: (json['available'] as bool?) ?? true,
        nowServing: json['nowServing'] as String?,
        waitingCount: (json['waitingCount'] as num?)?.toInt() ?? 0,
        estimatedWaitMinutes:
            (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
        predictedStart: json['predictedStart'] != null
            ? DateTime.tryParse(json['predictedStart'] as String)?.toLocal()
            : null,
        avgConsultMinutes:
            (json['avgConsultMinutes'] as num?)?.toDouble() ?? 9.0,
      );
}

class PatientTicket {
  const PatientTicket({
    required this.tokenId,
    required this.appointmentId,
    required this.queueId,
    required this.sessionDate,
    required this.tokenNumber,
    required this.status,
    required this.priority,
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.departmentName,
    required this.patientsAhead,
    required this.estimatedWaitMinutes,
    required this.changeReason,
    required this.fallback,
    this.priorityReason,
    this.hospitalName,
    this.nowServing,
    this.predictedStart,
    this.issuedAt,
    this.calledAt,
    this.startedAt,
    this.completedAt,
  });

  final String tokenId;
  final String appointmentId;
  final String queueId;
  final String sessionDate;
  final String tokenNumber;
  final String status;
  final bool priority;
  final String? priorityReason;
  final String doctorId;
  final String doctorName;
  final String specialization;
  final String departmentName;
  final String? hospitalName;
  final String? nowServing;
  final int patientsAhead;
  final int estimatedWaitMinutes;
  final DateTime? predictedStart;
  final String changeReason;
  final bool fallback;
  final DateTime? issuedAt;
  final DateTime? calledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  bool get isActive =>
      status == 'GENERATED' ||
      status == 'WAITING' ||
      status == 'CALLED' ||
      status == 'IN_SERVICE' ||
      status == 'SKIPPED';

  bool get canCancel => status == 'GENERATED' || status == 'WAITING';
  bool get canRejoin => status == 'SKIPPED';

  factory PatientTicket.fromJson(Map<String, dynamic> json) => PatientTicket(
        tokenId: json['tokenId'] as String,
        appointmentId: json['appointmentId'] as String,
        queueId: json['queueId'] as String,
        sessionDate: (json['sessionDate'] as String?) ?? '',
        tokenNumber: json['tokenNumber'] as String,
        status: json['status'] as String,
        priority: (json['priority'] as bool?) ?? false,
        priorityReason: json['priorityReason'] as String?,
        doctorId: json['doctorId'] as String,
        doctorName: json['doctorName'] as String,
        specialization: (json['specialization'] as String?) ?? '',
        departmentName: (json['departmentName'] as String?) ?? 'General OPD',
        hospitalName: json['hospitalName'] as String?,
        nowServing: json['nowServing'] as String?,
        patientsAhead: (json['patientsAhead'] as num?)?.toInt() ?? 0,
        estimatedWaitMinutes:
            (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
        predictedStart: json['predictedStart'] != null
            ? DateTime.tryParse(json['predictedStart'] as String)?.toLocal()
            : null,
        changeReason: (json['changeReason'] as String?) ?? '',
        fallback: (json['fallback'] as bool?) ?? true,
        issuedAt: json['issuedAt'] != null
            ? DateTime.tryParse(json['issuedAt'] as String)?.toLocal()
            : null,
        calledAt: json['calledAt'] != null
            ? DateTime.tryParse(json['calledAt'] as String)?.toLocal()
            : null,
        startedAt: json['startedAt'] != null
            ? DateTime.tryParse(json['startedAt'] as String)?.toLocal()
            : null,
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'] as String)?.toLocal()
            : null,
      );
}

class DoctorQueueItem {
  const DoctorQueueItem({
    required this.tokenId,
    required this.appointmentId,
    required this.tokenNumber,
    required this.status,
    required this.priority,
    required this.patientId,
    required this.patientName,
    required this.patientPhone,
    required this.estimatedWaitMinutes,
    this.priorityReason,
    this.issuedAt,
    this.calledAt,
    this.startedAt,
    this.completedAt,
  });

  final String tokenId;
  final String appointmentId;
  final String tokenNumber;
  final String status;
  final bool priority;
  final String? priorityReason;
  final String patientId;
  final String patientName;
  final String patientPhone;
  final int estimatedWaitMinutes;
  final DateTime? issuedAt;
  final DateTime? calledAt;
  final DateTime? startedAt;
  final DateTime? completedAt;

  factory DoctorQueueItem.fromJson(Map<String, dynamic> json) =>
      DoctorQueueItem(
        tokenId: json['tokenId'] as String,
        appointmentId: json['appointmentId'] as String,
        tokenNumber: json['tokenNumber'] as String,
        status: json['status'] as String,
        priority: (json['priority'] as bool?) ?? false,
        priorityReason: json['priorityReason'] as String?,
        patientId: json['patientId'] as String,
        patientName: json['patientName'] as String,
        patientPhone: (json['patientPhone'] as String?) ?? '',
        estimatedWaitMinutes:
            (json['estimatedWaitMinutes'] as num?)?.toInt() ?? 0,
        issuedAt: json['issuedAt'] != null
            ? DateTime.tryParse(json['issuedAt'] as String)?.toLocal()
            : null,
        calledAt: json['calledAt'] != null
            ? DateTime.tryParse(json['calledAt'] as String)?.toLocal()
            : null,
        startedAt: json['startedAt'] != null
            ? DateTime.tryParse(json['startedAt'] as String)?.toLocal()
            : null,
        completedAt: json['completedAt'] != null
            ? DateTime.tryParse(json['completedAt'] as String)?.toLocal()
            : null,
      );
}

class DoctorQueueBoard {
  const DoctorQueueBoard({
    required this.sessionDate,
    required this.queueStatus,
    required this.doctorId,
    required this.doctorName,
    required this.specialization,
    required this.departmentName,
    required this.available,
    required this.avgConsultMinutes,
    required this.waitingTokens,
    required this.skippedTokens,
    required this.completedCount,
    required this.waitingCount,
    required this.totalToday,
    this.queueId,
    this.currentToken,
  });

  final String? queueId;
  final String sessionDate;
  final String queueStatus;
  final String doctorId;
  final String doctorName;
  final String specialization;
  final String departmentName;
  final bool available;
  final double avgConsultMinutes;
  final DoctorQueueItem? currentToken;
  final List<DoctorQueueItem> waitingTokens;
  final List<DoctorQueueItem> skippedTokens;
  final int completedCount;
  final int waitingCount;
  final int totalToday;

  factory DoctorQueueBoard.fromJson(Map<String, dynamic> json) {
    final currentRaw = json['currentToken'];
    final waitingRaw = json['waitingTokens'];
    final skippedRaw = json['skippedTokens'];

    return DoctorQueueBoard(
      queueId: json['queueId'] as String?,
      sessionDate: (json['sessionDate'] as String?) ?? '',
      queueStatus: (json['queueStatus'] as String?) ?? 'OPEN',
      doctorId: json['doctorId'] as String,
      doctorName: json['doctorName'] as String,
      specialization: (json['specialization'] as String?) ?? '',
      departmentName: (json['departmentName'] as String?) ?? 'General OPD',
      available: (json['available'] as bool?) ?? true,
      avgConsultMinutes:
          (json['avgConsultMinutes'] as num?)?.toDouble() ?? 9.0,
      currentToken: currentRaw is Map<String, dynamic>
          ? DoctorQueueItem.fromJson(currentRaw)
          : null,
      waitingTokens: waitingRaw is List
          ? waitingRaw
              .whereType<Map<String, dynamic>>()
              .map(DoctorQueueItem.fromJson)
              .toList()
          : const [],
      skippedTokens: skippedRaw is List
          ? skippedRaw
              .whereType<Map<String, dynamic>>()
              .map(DoctorQueueItem.fromJson)
              .toList()
          : const [],
      completedCount: (json['completedCount'] as num?)?.toInt() ?? 0,
      waitingCount: (json['waitingCount'] as num?)?.toInt() ?? 0,
      totalToday: (json['totalToday'] as num?)?.toInt() ?? 0,
    );
  }
}
