class Appointment {
  final String id;
  final String patientId;
  final String patientName;
  final String doctorId;
  final String doctorName;
  final String doctorSpecialization;
  final DateTime dateTime;
  final String type; // 'video' or 'in-person'
  final String status; // 'confirmed', 'pending', 'completed', 'cancelled'
  final String? notes;

  Appointment({
    required this.id,
    required this.patientId,
    required this.patientName,
    required this.doctorId,
    required this.doctorName,
    required this.doctorSpecialization,
    required this.dateTime,
    required this.type,
    required this.status,
    this.notes,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'patientName': patientName,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'doctorSpecialization': doctorSpecialization,
        'dateTime': dateTime.toIso8601String(),
        'type': type,
        'status': status,
        'notes': notes,
      };

  factory Appointment.fromJson(Map<String, dynamic> json) => Appointment(
        id: json['id'],
        patientId: json['patientId'],
        patientName: json['patientName'],
        doctorId: json['doctorId'],
        doctorName: json['doctorName'],
        doctorSpecialization: json['doctorSpecialization'],
        dateTime: DateTime.parse(json['dateTime']),
        type: json['type'],
        status: json['status'],
        notes: json['notes'],
      );
}
