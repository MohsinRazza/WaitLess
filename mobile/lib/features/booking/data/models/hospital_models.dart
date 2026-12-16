enum AppointmentStatus {
  requested,
  confirmed,
  checkedIn,
  waiting,
  inConsultation,
  completed,
  cancelled,
  noShow,
}

class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    required this.address,
    this.activeDoctors = 0,
  });

  final String id;
  final String name;
  final String address;
  final int activeDoctors;
}

class Department {
  const Department({
    required this.id,
    required this.hospitalId,
    required this.name,
    required this.description,
  });

  final String id;
  final String hospitalId;
  final String name;
  final String description;
}

class Doctor {
  const Doctor({
    required this.id,
    required this.departmentId,
    required this.name,
    required this.specialization,
    required this.avgConsultMinutes,
    required this.available,
    required this.currentQueueLength,
  });

  final String id;
  final String departmentId;
  final String name;
  final String specialization;
  final double avgConsultMinutes;
  final bool available;
  final int currentQueueLength;
}

class Appointment {
  const Appointment({
    required this.id,
    required this.hospitalName,
    required this.departmentName,
    required this.doctorName,
    required this.doctorId,
    required this.scheduledAt,
    required this.status,
    this.tokenNumber,
  });

  final String id;
  final String hospitalName;
  final String departmentName;
  final String doctorName;
  final String doctorId;
  final DateTime scheduledAt;
  final AppointmentStatus status;
  final String? tokenNumber;

  Appointment copyWith({
    AppointmentStatus? status,
    DateTime? scheduledAt,
    String? tokenNumber,
  }) {
    return Appointment(
      id: id,
      hospitalName: hospitalName,
      departmentName: departmentName,
      doctorName: doctorName,
      doctorId: doctorId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      status: status ?? this.status,
      tokenNumber: tokenNumber ?? this.tokenNumber,
    );
  }
}
