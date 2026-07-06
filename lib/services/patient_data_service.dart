import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:csv/csv.dart';
import '../models/patient_model.dart';
import 'dart:math';

class PatientDataService {
  Future<List<Map<String, dynamic>>> loadPatients() async {
    try {
      final rawData = await rootBundle.loadString('assets/data/healthflow_final_patients_dataset.csv');
      
      // Use CsvToListConverter with end-of-line set to \n
      List<List<dynamic>> listData = const CsvToListConverter().convert(rawData, eol: '\n');

      // If the first row is headers, skip it
      if (listData.isNotEmpty && listData[0][0].toString().contains('Patient_ID')) {
        listData.removeAt(0);
      }

      final random = Random();
      
      return listData.map((row) {
        // Create patient from minimal CSV data
        // CSV: ID, Name, Age, Gender, Blood, Condition, Sugar, BMI, HeartRate, BP_Sys, BP_Dia, SpO2, Temp, Cholesterol
        
        // We need to handle potential parsing issues since CSV might have slightly different structure or empty lines
        if (row.length < 14) return null;

        String id = row[0].toString();
        String name = row[1].toString();
        int age = int.tryParse(row[2].toString()) ?? 0;
        String gender = row[3].toString();
        String bloodGroup = row[4].toString();
        String condition = row[5].toString();
        int sugar = int.tryParse(row[6].toString()) ?? 0;
        double bmi = double.tryParse(row[7].toString()) ?? 0.0;
        int heartRate = int.tryParse(row[8].toString()) ?? 0;
        int bpSys = int.tryParse(row[9].toString()) ?? 0;
        int bpDia = int.tryParse(row[10].toString()) ?? 0;
        int spO2 = int.tryParse(row[11].toString()) ?? 0;
        double temps = double.tryParse(row[12].toString()) ?? 0.0;
        int cholesterol = int.tryParse(row[13].toString()) ?? 0;

        // Generate synthetic data for missing fields
        String phone = '+91 ${9000000000 + random.nextInt(999999999)}';
        
        List<String> visitTimes = ['1 day ago', '2 days ago', '1 week ago', '2 weeks ago', '1 month ago'];
        String lastVisit = visitTimes[random.nextInt(visitTimes.length)];

        final patient = Patient(
          id: id,
          name: name,
          age: age,
          gender: gender,
          bloodGroup: bloodGroup,
          condition: condition,
          sugar: sugar,
          bmi: bmi,
          heartRate: heartRate,
          bpSys: bpSys,
          bpDia: bpDia,
          spO2: spO2,
          temperature: temps,
          cholesterol: cholesterol,
          phone: phone,
          lastVisit: lastVisit,
        );

        return patient.toMap();
      }).where((p) => p != null).cast<Map<String, dynamic>>().toList();

    } catch (e) {
      print('Error loading patient data: $e');
      return [];
    }
  }
}
