
class Vital {
  final int? id;
  final String userId;
  final double systolic;
  final double diastolic;
  final double bloodSugar;
  final double heartRate;
  final double weight;
  final double height;
  final double temperature;
  final double spo2;
  final double cholesterol;
  final double bmi;
  final DateTime timestamp;

  Vital({
    this.id,
    required this.userId,
    this.systolic = 0.0,
    this.diastolic = 0.0,
    this.bloodSugar = 0.0,
    this.heartRate = 0.0,
    this.weight = 0.0,
    this.height = 0.0,
    this.temperature = 0.0,
    this.spo2 = 0.0,
    this.cholesterol = 0.0,
    this.bmi = 0.0,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'systolic': systolic,
        'diastolic': diastolic,
        'blood_sugar': bloodSugar,
        'heart_rate': heartRate,
        'weight': weight,
        'height': height,
        'temperature': temperature,
        'spo2': spo2,
        'cholesterol': cholesterol,
        'bmi': bmi,
        'timestamp': timestamp.toIso8601String(),
      };

  factory Vital.fromJson(Map<String, dynamic> json) => Vital(
        id: json['id'],
        userId: json['user_id'],
        systolic: (json['systolic'] as num?)?.toDouble() ?? 0.0,
        diastolic: (json['diastolic'] as num?)?.toDouble() ?? 0.0,
        bloodSugar: (json['blood_sugar'] as num?)?.toDouble() ?? 0.0,
        heartRate: (json['heart_rate'] as num?)?.toDouble() ?? 0.0,
        weight: (json['weight'] as num?)?.toDouble() ?? 0.0,
        height: (json['height'] as num?)?.toDouble() ?? 0.0,
        temperature: (json['temperature'] as num?)?.toDouble() ?? 0.0,
        spo2: (json['spo2'] as num?)?.toDouble() ?? 0.0,
        cholesterol: (json['cholesterol'] as num?)?.toDouble() ?? 0.0,
        bmi: (json['bmi'] as num?)?.toDouble() ?? 0.0,
        timestamp: DateTime.parse(json['timestamp']),
      );
}
