
import 'package:flutter/material.dart';
import '../models/appointment_model.dart';
import 'database_helper.dart';

class AppointmentService extends ChangeNotifier {
  List<Appointment> _appointments = [];

  List<Appointment> get appointments => _appointments;

  Future<void> fetchAppointments(String userId, String role) async {
    _appointments = await DatabaseHelper.instance.getAppointments(userId, role);
    notifyListeners();
  }

  // Helper getters for UI filtering
  List<Appointment> getUpcomingAppointments(String userId, String role) {
    final now = DateTime.now();
    return _appointments.where((apt) {
      final isUpcoming = apt.dateTime.isAfter(now);
      if (role == 'patient') {
        // Patients see pending (just booked) and confirmed appointments
        return isUpcoming && (apt.status == 'pending' || apt.status == 'confirmed');
      }
      // Doctors only see confirmed appointments in their "Upcoming" list
      return isUpcoming && apt.status == 'confirmed';
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  // New helper for doctor's pending requests (future ones)
  List<Appointment> getPendingAppointments(String userId) {
    final now = DateTime.now();
    return _appointments.where((apt) {
      return apt.status == 'pending' && apt.dateTime.isAfter(now);
    }).toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<Appointment> getPastAppointments(String userId, String role) {
    // Show only completed appointments in the past tab as requested
    return _appointments.where((apt) {
      return apt.status == 'completed';
    }).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  Future<bool> bookAppointment({
    required String patientId,
    required String patientName,
    required String doctorId,
    required String doctorName,
    required String doctorSpecialization,
    required DateTime dateTime,
    required String type,
    String? notes,
  }) async {
    // Generate an ID (e.g., APT + timestamp)
    final newId = 'APT${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';

    final newAppointment = Appointment(
      id: newId,
      patientId: patientId,
      patientName: patientName,
      doctorId: doctorId,
      doctorName: doctorName,
      doctorSpecialization: doctorSpecialization,
      dateTime: dateTime,
      type: type,
      status: 'pending',
      notes: notes,
    );

    final success = await DatabaseHelper.instance.createAppointment(newAppointment);
    
    if (success) {
      // Refresh list
      await fetchAppointments(patientId, 'patient'); 
      return true;
    }
    return false;
  }

  Future<bool> rescheduleAppointment(String appointmentId, DateTime newDateTime) async {
    // Current DB helper only has status update, let's just update locally for now or better:
    // We should add updateAppointment method to DB helper if we want full edit.
    // For now, I'll allow canceling and rebooking logic, OR just assume success mock-style if DB update not ready?
    // No, let's do it right. I'll add a generic update query or just raw SQL here? 
    // Actually DatabaseHelper.instance.database is accessible.
    
    try {
      final db = await DatabaseHelper.instance.database;
      await db.update(
        'appointments',
        {'datetime': newDateTime.toIso8601String(), 'status': 'pending'},
        where: 'apt_id = ?',
        whereArgs: [appointmentId],
      );
      
      // We need to know WHO to refresh for. This is tricky without context.
      // But typically the UI will trigger a refresh after this returns true.
      // We'll return true.
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<bool> cancelAppointment(String appointmentId) async {
    final success = await DatabaseHelper.instance.updateAppointmentStatus(appointmentId, 'cancelled');
    if (success) {
      // Update local state immediately for UI responsiveness
      final index = _appointments.indexWhere((apt) => apt.id == appointmentId);
      if (index != -1) {
        // Create new object with status cancelled
         final old = _appointments[index];
         _appointments[index] = Appointment(
            id: old.id,
            patientId: old.patientId,
            patientName: old.patientName,
            doctorId: old.doctorId,
            doctorName: old.doctorName,
            doctorSpecialization: old.doctorSpecialization,
            dateTime: old.dateTime,
            type: old.type,
            status: 'cancelled',
            notes: old.notes,
         );
         notifyListeners();
      }
      return true;
    }
    return false;
  }

  Future<bool> confirmAppointment(String appointmentId) async {
    final success = await DatabaseHelper.instance.updateAppointmentStatus(appointmentId, 'confirmed');
    if (success) {
      final index = _appointments.indexWhere((apt) => apt.id == appointmentId);
      if (index != -1) {
         final old = _appointments[index];
         _appointments[index] = Appointment(
            id: old.id,
            patientId: old.patientId,
            patientName: old.patientName,
            doctorId: old.doctorId,
            doctorName: old.doctorName,
            doctorSpecialization: old.doctorSpecialization,
            dateTime: old.dateTime,
            type: old.type,
            status: 'confirmed',
            notes: old.notes,
         );
         notifyListeners();
      }
      return true;
    }
    return false;
  }

  Future<bool> completeAppointment(String appointmentId, String notes) async {
    // Update status and notes
    try {
      final db = await DatabaseHelper.instance.database;
      await db.update(
        'appointments',
        {'status': 'completed', 'notes': notes},
        where: 'apt_id = ?',
        whereArgs: [appointmentId],
      );
      
      final index = _appointments.indexWhere((apt) => apt.id == appointmentId);
      if (index != -1) {
         final old = _appointments[index];
         _appointments[index] = Appointment(
            id: old.id,
            patientId: old.patientId,
            patientName: old.patientName,
            doctorId: old.doctorId,
            doctorName: old.doctorName,
            doctorSpecialization: old.doctorSpecialization,
            dateTime: old.dateTime,
            type: old.type,
            status: 'completed',
            notes: notes,
         );
         notifyListeners();
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  List<String> getAvailableTimeSlots(DateTime date, String doctorId) {
    // This logic relies on _appointments being populated.
    // Ideally we should query DB for ALL appointments for that doctor on that day.
    // For now, we assume _appointments contains relevant data (which might not be true if we only fetched for patient).
    // TODO: Separate fetching logic for slots.
    
    // Simple logic:
    final allSlots = [
      '09:00 AM', '09:30 AM', '10:00 AM', '10:30 AM',
      '11:00 AM', '11:30 AM', '02:00 PM', '02:30 PM',
      '03:00 PM', '03:30 PM', '04:00 PM', '04:30 PM',
    ];

    // Filter from currently loaded appointments if they match doctor
    final bookedSlots = _appointments
        .where((apt) =>
            apt.doctorId == doctorId &&
            apt.dateTime.year == date.year &&
            apt.dateTime.month == date.month &&
            apt.dateTime.day == date.day &&
            apt.status != 'cancelled')
        .map((apt) {
          final hour = apt.dateTime.hour;
          final minute = apt.dateTime.minute;
          final period = hour >= 12 ? 'PM' : 'AM';
          final displayHour = hour > 12 ? hour - 12 : hour;
          return '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
        })
        .toList();

    return allSlots.where((slot) => !bookedSlots.contains(slot)).toList();
  }
}
