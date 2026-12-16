enum TokenStatus {
  generated,
  waiting,
  called,
  inService,
  skipped,
  completed,
  cancelled,
}

class QueueToken {
  const QueueToken({
    required this.tokenId,
    required this.appointmentId,
    required this.tokenNumber,
    required this.nowServing,
    required this.hospitalName,
    required this.departmentName,
    required this.doctorName,
    required this.status,
    required this.patientsAhead,
    required this.consultMinutes,
    required this.waitMinutes,
    required this.predictedStart,
    required this.issuedAt,
    this.priority = false,
    this.priorityReason,
    this.changeReason,
    this.isFallback = false,
  });

  final String tokenId;
  final String appointmentId;
  final String tokenNumber;
  final String nowServing;
  final String hospitalName;
  final String departmentName;
  final String doctorName;
  final TokenStatus status;
  final int patientsAhead;
  final double consultMinutes;
  final int waitMinutes;
  final DateTime predictedStart;
  final DateTime issuedAt;
  final bool priority;
  final String? priorityReason;
  final String? changeReason;
  final bool isFallback;

  QueueToken copyWith({
    String? nowServing,
    TokenStatus? status,
    int? patientsAhead,
    double? consultMinutes,
    int? waitMinutes,
    DateTime? predictedStart,
    String? changeReason,
    bool? isFallback,
  }) {
    return QueueToken(
      tokenId: tokenId,
      appointmentId: appointmentId,
      tokenNumber: tokenNumber,
      nowServing: nowServing ?? this.nowServing,
      hospitalName: hospitalName,
      departmentName: departmentName,
      doctorName: doctorName,
      status: status ?? this.status,
      patientsAhead: patientsAhead ?? this.patientsAhead,
      consultMinutes: consultMinutes ?? this.consultMinutes,
      waitMinutes: waitMinutes ?? this.waitMinutes,
      predictedStart: predictedStart ?? this.predictedStart,
      issuedAt: issuedAt,
      priority: priority,
      priorityReason: priorityReason,
      changeReason: changeReason,
      isFallback: isFallback ?? this.isFallback,
    );
  }
}
