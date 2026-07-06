class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role; // 'doctor' or 'patient'
  final String? specialization; // for doctors
  final String? licenseNumber; // for doctors
  final int? age; // for patients
  final String? gender; // for patients
  final String? bloodGroup; // for patients
  final String? dateOfBirth; // for patients
  final String? medicalCondition; // Known conditions

  final String? hospital; // for doctors (hospital name)

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.specialization,
    this.licenseNumber,
    this.age,
    this.gender,
    this.bloodGroup,
    this.dateOfBirth,
    this.medicalCondition,
    this.hospital,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'specialization': specialization,
        'licenseNumber': licenseNumber,
        'age': age,
        'gender': gender,
        'bloodGroup': bloodGroup,
        'dateOfBirth': dateOfBirth,
        'medicalCondition': medicalCondition,
        'hospital': hospital,
      };

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: json['id'],
        name: json['name'],
        email: json['email'],
        phone: json['phone'],
        role: json['role'],
        specialization: json['specialization'],
        licenseNumber: json['licenseNumber'],
        age: json['age'],
        gender: json['gender'],
        bloodGroup: json['bloodGroup'],
        dateOfBirth: json['dateOfBirth'],
        medicalCondition: json['medicalCondition'],
        hospital: json['hospital'],
      );
}
