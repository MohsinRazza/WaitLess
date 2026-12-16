class PatientUser {
  const PatientUser({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.dateOfBirth,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String? dateOfBirth;

  PatientUser copyWith({
    String? name,
    String? email,
    String? phone,
    String? dateOfBirth,
  }) {
    return PatientUser(
      id: id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'dateOfBirth': dateOfBirth,
      };

  factory PatientUser.fromJson(Map<String, dynamic> json) => PatientUser(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        phone: json['phone'] as String,
        dateOfBirth: json['dateOfBirth'] as String?,
      );
}
