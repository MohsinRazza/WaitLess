class PrescriptionItem {
  const PrescriptionItem({
    required this.medicine,
    required this.dosage,
    required this.frequency,
    required this.duration,
  });

  final String medicine;
  final String dosage;
  final String frequency;
  final String duration;
}

class FollowUpRequest {
  const FollowUpRequest({
    required this.id,
    required this.message,
    required this.status,
    required this.sentAt,
  });

  final String id;
  final String message;
  final String status; // PENDING, REVIEWED
  final DateTime sentAt;
}

class Prescription {
  const Prescription({
    required this.id,
    required this.doctorName,
    required this.departmentName,
    required this.version,
    required this.status, // CURRENT, REPLACED
    required this.createdAt,
    required this.items,
    this.notes,
    this.followUps = const [],
  });

  final String id;
  final String doctorName;
  final String departmentName;
  final int version;
  final String status;
  final DateTime createdAt;
  final List<PrescriptionItem> items;
  final String? notes;
  final List<FollowUpRequest> followUps;

  Prescription copyWith({List<FollowUpRequest>? followUps}) {
    return Prescription(
      id: id,
      doctorName: doctorName,
      departmentName: departmentName,
      version: version,
      status: status,
      createdAt: createdAt,
      items: items,
      notes: notes,
      followUps: followUps ?? this.followUps,
    );
  }
}
