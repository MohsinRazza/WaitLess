enum UserRole {
  patient('PATIENT', 'Patient'),
  doctor('DOCTOR', 'Doctor'),
  admin('ADMIN', 'Hospital Admin');

  const UserRole(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static UserRole fromApi(String? value) {
    return switch (value?.toUpperCase()) {
      'DOCTOR' => UserRole.doctor,
      'ADMIN' => UserRole.admin,
      _ => UserRole.patient,
    };
  }
}

class PatientUser {
  const PatientUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.role = UserRole.patient,
    this.dateOfBirth,
    this.specialization,
    this.solo,
    this.hospitalId,
    this.hospitalName,
    this.departmentId,
    this.departmentName,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final UserRole role;
  final String? dateOfBirth;
  final String? specialization;
  final bool? solo;
  final String? hospitalId;
  final String? hospitalName;
  final String? departmentId;
  final String? departmentName;

  PatientUser copyWith({
    String? name,
    String? email,
    String? phone,
    UserRole? role,
    String? dateOfBirth,
    String? specialization,
    bool? solo,
    String? hospitalId,
    String? hospitalName,
    String? departmentId,
    String? departmentName,
  }) {
    return PatientUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      specialization: specialization ?? this.specialization,
      solo: solo ?? this.solo,
      hospitalId: hospitalId ?? this.hospitalId,
      hospitalName: hospitalName ?? this.hospitalName,
      departmentId: departmentId ?? this.departmentId,
      departmentName: departmentName ?? this.departmentName,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role.apiValue,
        'dateOfBirth': dateOfBirth,
        'specialization': specialization,
        'solo': solo,
        'hospitalId': hospitalId,
        'hospitalName': hospitalName,
        'departmentId': departmentId,
        'departmentName': departmentName,
      };

  factory PatientUser.fromJson(Map<String, dynamic> json) => PatientUser(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        role: UserRole.fromApi(json['role'] as String?),
        dateOfBirth: json['dateOfBirth'] as String?,
        specialization: json['specialization'] as String?,
        solo: json['solo'] as bool?,
        hospitalId: json['hospitalId'] as String?,
        hospitalName: json['hospitalName'] as String?,
        departmentId: json['departmentId'] as String?,
        departmentName: json['departmentName'] as String?,
      );
}
