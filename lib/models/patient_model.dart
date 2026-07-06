class Patient {
  final String id;
  final String name;
  final int age;
  final String gender;
  final String bloodGroup;
  final String condition;
  final int sugar;
  final double bmi;
  final int heartRate;
  final int bpSys;
  final int bpDia;
  final int spO2;
  final double temperature;
  final int cholesterol;

  // Additional fields for UI
  final String phone;
  final String lastVisit;

  Patient({
    required this.id,
    required this.name,
    required this.age,
    required this.gender,
    required this.bloodGroup,
    required this.condition,
    required this.sugar,
    required this.bmi,
    required this.heartRate,
    required this.bpSys,
    required this.bpDia,
    required this.spO2,
    required this.temperature,
    required this.cholesterol,
    this.phone = '',
    this.lastVisit = '',
  });

  String get bp => '$bpSys/$bpDia';

  String get risk {
    // Basic risk logic based on data
    if (bpSys > 140 || bpDia > 90 || sugar > 140 || cholesterol > 240) {
      return 'high';
    } else if (bpSys > 120 || bpDia > 80 || sugar > 100 || cholesterol > 200) {
      return 'borderline';
    }
    return 'normal';
  }

  factory Patient.fromCsv(List<dynamic> row) {
    return Patient(
      id: row[0].toString(),
      name: row[1].toString(),
      age: int.tryParse(row[2].toString()) ?? 0,
      gender: row[3].toString(),
      bloodGroup: row[4].toString(),
      condition: row[5].toString(),
      sugar: int.tryParse(row[6].toString()) ?? 0,
      bmi: double.tryParse(row[7].toString()) ?? 0.0,
      heartRate: int.tryParse(row[8].toString()) ?? 0,
      bpSys: int.tryParse(row[9].toString()) ?? 0,
      bpDia: int.tryParse(row[10].toString()) ?? 0,
      spO2: int.tryParse(row[11].toString()) ?? 0,
      temperature: double.tryParse(row[12].toString()) ?? 0.0,
      cholesterol: int.tryParse(row[13].toString()) ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'gender': gender,
      'condition': condition,
      'risk': risk,
      'lastVisit': lastVisit,
      'phone': phone,
      'bloodGroup': bloodGroup,
      'vitals': {
        'bp': bp,
        'sugar': sugar.toString(),
        'heartRate': heartRate.toString(),
        'bmi': bmi.toString(),
        'spO2': spO2.toString(),
        'temperature': temperature.toString(),
        'cholesterol': cholesterol.toString(),
      },
    };
  }
}
