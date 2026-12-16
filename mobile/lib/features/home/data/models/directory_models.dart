class DirectoryHospital {
  const DirectoryHospital({
    required this.id,
    required this.name,
    required this.address,
    required this.doctorCount,
  });

  final String id;
  final String name;
  final String address;
  final int doctorCount;

  factory DirectoryHospital.fromJson(Map<String, dynamic> json) =>
      DirectoryHospital(
        id: json['id'] as String,
        name: json['name'] as String,
        address: (json['address'] as String?) ?? '',
        doctorCount: (json['doctorCount'] as num?)?.toInt() ?? 0,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DirectoryHospital &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class DirectoryDepartment {
  const DirectoryDepartment({
    required this.id,
    required this.name,
    required this.description,
    required this.doctorCount,
  });

  final String id;
  final String name;
  final String description;
  final int doctorCount;

  factory DirectoryDepartment.fromJson(Map<String, dynamic> json) =>
      DirectoryDepartment(
        id: json['id'] as String,
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        doctorCount: (json['doctorCount'] as num?)?.toInt() ?? 0,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DirectoryDepartment &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class DirectoryDoctor {
  const DirectoryDoctor({
    required this.id,
    required this.name,
    required this.specialization,
    required this.solo,
    required this.avgConsultMinutes,
    required this.available,
    this.departmentId,
    this.departmentName,
    this.hospitalId,
    this.hospitalName,
    this.hospitalAddress,
  });

  final String id;
  final String name;
  final String specialization;
  final String? departmentId;
  final String? departmentName;
  final bool solo;
  final String? hospitalId;
  final String? hospitalName;
  final String? hospitalAddress;
  final double avgConsultMinutes;
  final bool available;

  String get departmentLabel =>
      (departmentName != null && departmentName!.isNotEmpty)
          ? departmentName!
          : 'General OPD';

  factory DirectoryDoctor.fromJson(Map<String, dynamic> json) =>
      DirectoryDoctor(
        id: json['id'] as String,
        name: json['name'] as String,
        specialization: (json['specialization'] as String?) ?? '',
        departmentId: json['departmentId'] as String?,
        departmentName: json['departmentName'] as String?,
        solo: (json['solo'] as bool?) ?? false,
        hospitalId: json['hospitalId'] as String?,
        hospitalName: json['hospitalName'] as String?,
        hospitalAddress: json['hospitalAddress'] as String?,
        avgConsultMinutes:
            (json['avgConsultMinutes'] as num?)?.toDouble() ?? 9.0,
        available: (json['available'] as bool?) ?? true,
      );
}
