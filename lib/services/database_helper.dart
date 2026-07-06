
import 'package:path/path.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
// Desktop FFI – only imported on non-web, non-mobile platforms
import 'db_init_stub.dart'
    if (dart.library.io) 'db_init_io.dart'
    if (dart.library.html) 'db_init_web.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:csv/csv.dart';
import 'dart:math'; // For random phone numbers if needed
import '../models/user_model.dart';
import '../models/appointment_model.dart';
import '../models/message_model.dart';
import '../models/vital_model.dart';
import '../models/notification_model.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static const int _databaseVersion = 12;
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('healthflow.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    // Delegate platform-specific database factory setup to the conditional import
    await initializeDatabaseFactory(filePath);

    if (kIsWeb) {
      try {
        return await openDatabase(filePath, version: _databaseVersion, onCreate: _createDB, onUpgrade: _upgradeDB)
            .timeout(const Duration(seconds: 15), onTimeout: () {
          throw Exception('Database initialization timed out. Please refresh or check your connection.');
        });
      } catch (e) {
        print('Web Database Init Error: $e');
        rethrow;
      }
    }

    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    print('Upgrading DB from $oldVersion to $newVersion');
    if (oldVersion < 2) {
       await db.execute('''
        CREATE TABLE messages (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          sender_id TEXT NOT NULL,
          receiver_id TEXT NOT NULL,
          content TEXT NOT NULL,
          timestamp TEXT NOT NULL,
          is_read INTEGER DEFAULT 0,
          FOREIGN KEY (sender_id) REFERENCES users(user_id),
          FOREIGN KEY (receiver_id) REFERENCES users(user_id)
        )
      ''');
    }
    
    // Add Vitals V3
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE vitals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          systolic REAL,
          diastolic REAL,
          blood_sugar REAL,
          heart_rate REAL,
          weight REAL,
          height REAL,
          temperature REAL,
          spo2 REAL,
          cholesterol REAL,
          timestamp TEXT NOT NULL,
          FOREIGN KEY (user_id) REFERENCES users(user_id)
        )
      ''');
    }
    
    // Notifications V4
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE notifications (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          type TEXT DEFAULT 'system',
          timestamp TEXT NOT NULL,
          is_read INTEGER DEFAULT 0,
          FOREIGN KEY (user_id) REFERENCES users(user_id)
        )
      ''');
    }

    // V7: Add medical_condition to users, bmi to vitals
    if (oldVersion < 7) {
      try {
        await db.execute('ALTER TABLE users ADD COLUMN medical_condition TEXT');
      } catch (e) { print('Column medical_condition might exist: $e'); }
      
      try {
        await db.execute('ALTER TABLE vitals ADD COLUMN bmi REAL DEFAULT 0.0');
      } catch (e) { print('Column bmi might exist: $e'); }
    }
    
    // Prescriptions V9
    if (oldVersion < 9) {
      await db.execute('''
        CREATE TABLE prescriptions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          doctor_id TEXT NOT NULL,
          patient_id TEXT NOT NULL,
          medication TEXT NOT NULL,
          dosage TEXT NOT NULL,
          frequency TEXT NOT NULL,
          duration TEXT NOT NULL,
          timestamp TEXT NOT NULL,
          FOREIGN KEY (doctor_id) REFERENCES users(user_id),
          FOREIGN KEY (patient_id) REFERENCES users(user_id)
        )
      ''');
    }
    
    // Version 8: Force Batch Import check
    if (newVersion >= 8 && oldVersion < 8) {
       await _seedFromCSV(db);
    }

    // Version 10: Add hospital to users
    if (oldVersion < 10) {
      try {
        await db.execute('ALTER TABLE users ADD COLUMN hospital TEXT');
      } catch (e) { print('Column hospital might exist: $e'); }
    }

    // Version 11: Refresh seeding for correct weight/height values
    if (oldVersion < 11) {
       await db.delete('vitals');
       await db.delete('users');
       await _seedData(db);
       await _seedFromCSV(db);
    }
    
    // Version 12: Message attachments
    if (oldVersion < 12) {
       try {
         await db.execute('ALTER TABLE messages ADD COLUMN attachment_path TEXT');
         await db.execute('ALTER TABLE messages ADD COLUMN attachment_type TEXT');
       } catch (e) { print('Attachment columns might exist: $e'); }
    }
  }

  Future _createDB(Database db, int version) async {
    // Users Table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        full_name TEXT NOT NULL,
        role TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        phone TEXT,
        dob TEXT,
        specialty TEXT,
        license_number TEXT,
        gender TEXT,
        blood_group TEXT,
        image_url TEXT,
        height REAL DEFAULT 0.0,
        weight REAL DEFAULT 0.0,
        medical_condition TEXT,
        hospital TEXT
      )
    ''');
    
    // Appointments Table
    await db.execute('''
      CREATE TABLE appointments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        apt_id TEXT UNIQUE NOT NULL,
        doctor_id TEXT NOT NULL,
        patient_id TEXT NOT NULL,
        datetime TEXT NOT NULL,
        type TEXT NOT NULL,
        status TEXT DEFAULT 'pending',
        notes TEXT,
        FOREIGN KEY (doctor_id) REFERENCES users(user_id),
        FOREIGN KEY (patient_id) REFERENCES users(user_id)
      )
    ''');

    // Messages Table
    await db.execute('''
      CREATE TABLE messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sender_id TEXT NOT NULL,
        receiver_id TEXT NOT NULL,
        content TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        is_read INTEGER DEFAULT 0,
        attachment_path TEXT,
        attachment_type TEXT,
        FOREIGN KEY (sender_id) REFERENCES users(user_id),
        FOREIGN KEY (receiver_id) REFERENCES users(user_id)
      )
    ''');
    
    // Vitals Table
    await db.execute('''
        CREATE TABLE vitals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          systolic REAL,
          diastolic REAL,
          blood_sugar REAL,
          heart_rate REAL,
          weight REAL,
          height REAL,
          temperature REAL,
          spo2 REAL,
          cholesterol REAL,
          bmi REAL DEFAULT 0.0,
          timestamp TEXT NOT NULL,
          FOREIGN KEY (user_id) REFERENCES users(user_id)
        )
    ''');
    
    // Notifications Table
     await db.execute('''
        CREATE TABLE notifications (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id TEXT NOT NULL,
          title TEXT NOT NULL,
          body TEXT NOT NULL,
          type TEXT DEFAULT 'system',
          timestamp TEXT NOT NULL,
          is_read INTEGER DEFAULT 0,
          FOREIGN KEY (user_id) REFERENCES users(user_id)
        )
      ''');

    // Prescriptions Table
    await db.execute('''
      CREATE TABLE prescriptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        doctor_id TEXT NOT NULL,
        patient_id TEXT NOT NULL,
        medication TEXT NOT NULL,
        dosage TEXT NOT NULL,
        frequency TEXT NOT NULL,
        duration TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        FOREIGN KEY (doctor_id) REFERENCES users(user_id),
        FOREIGN KEY (patient_id) REFERENCES users(user_id)
      )
    ''');
      
    await _seedData(db);
    await _seedFromCSV(db); // Will use batch from below
  }

  Future<void> _seedData(Database db) async {
    final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users'));
    if (count == 0) {
      await db.insert('users', {
        'user_id': 'D001',
        'password': 'doctor123',
        'full_name': 'Dr. Sarah Johnson',
        'role': 'doctor',
        'email': 'doctor@test.com',
        'phone': '+91 98765 43210',
        'specialty': 'Cardiologist',
        'license_number': 'MED12345',
        'hospital': 'City Cardiac Center'
      });

      // Doctor 2
      await db.insert('users', {
        'user_id': 'D002',
        'password': 'doctor123',
        'full_name': 'Dr. Amit Patel',
        'role': 'doctor',
        'email': 'amit@test.com',
        'phone': '+91 98765 43212',
        'specialty': 'General Physician',
        'license_number': 'MED12346',
        'hospital': 'HealWell Hospital'
      });

      // Doctor 3 (New)
      await db.insert('users', {
        'user_id': 'D003',
        'password': 'doctor123',
        'full_name': 'Dr. Priya Sharma',
        'role': 'doctor',
        'email': 'priya@test.com',
        'phone': '+91 98765 43213',
        'specialty': 'Dermatologist',
        'license_number': 'MED12347',
        'hospital': 'Skin Care Clinic'
      });

      // Patient
      await db.insert('users', {
        'user_id': 'P001',
        'password': 'patient123',
        'full_name': 'Rajesh Kumar',
        'role': 'patient',
        'email': 'patient@test.com',
        'phone': '+91 98765 43211',
        'dob': '1981-05-15',
        'gender': 'Male',
        'blood_group': 'O+'
      });

      // Appointments
      await db.insert('appointments', {
        'apt_id': 'APT001',
        'doctor_id': 'D001',
        'patient_id': 'P001',
        'datetime': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
        'type': 'video',
        'status': 'confirmed',
        'notes': 'General checkup'
      }, conflictAlgorithm: ConflictAlgorithm.ignore);

      // Messages
      await db.insert('messages', {
        'sender_id': 'D001',
        'receiver_id': 'P001',
        'content': 'Hello Rajesh, please bring your previous reports.',
        'timeStamp': DateTime.now().subtract(const Duration(hours: 2)).toIso8601String(),
        'is_read': 0
      });

      // Vitals seed for Patient
      await db.insert('vitals', {
        'user_id': 'P001',
        'systolic': 120.0,
        'diastolic': 80.0,
        'blood_sugar': 95.0,
        'heart_rate': 72.0,
        'weight': 75.5,
        'height': 175.0,
        'temperature': 36.6,
        'spo2': 98.0,
        'cholesterol': 180.0,
        'bmi': 24.5,
        'timestamp': DateTime.now().toIso8601String(),
      });
      
      // Notifications
      await db.insert('notifications', {
        'user_id': 'P001',
        'title': 'Welcome to HealthFlow!',
        'body': 'Your account has been successfully created.',
        'type': 'system',
        'timestamp': DateTime.now().subtract(const Duration(minutes: 5)).toIso8601String(),
        'is_read': 0
      });
    }
  }

  Future<void> _seedFromCSV(Database db) async {
    try {
      print('Starting CSV Import (Optimized Batch V8)...');
      final rawData = await rootBundle.loadString('assets/data/healthflow_final_patients_dataset.csv');
      List<List<dynamic>> listData = const CsvToListConverter().convert(rawData, eol: '\n');

      if (listData.isNotEmpty && listData[0][0].toString().contains('Patient_ID')) {
        listData.removeAt(0);
      }
      
      final random = Random();
      final batch = db.batch();
      int count = 0;

      for (var row in listData) {
        if (row.length < 14) continue;

        String id = row[0].toString();
        // Skip if ID is P001 as it is already seeded manually
        if (id == 'P001') continue;

        String name = row[1].toString();
        int age = 30;
        try { age = int.parse(row[2].toString()); } catch (_) {}

        String gender = row[3].toString();
        String bloodGroup = row[4].toString();
        String medicalCondition = row[5].toString();
        
        int sugar = int.tryParse(row[6].toString()) ?? 0;
        double bmi = double.tryParse(row[7].toString()) ?? 0.0;
        int heartRate = int.tryParse(row[8].toString()) ?? 0;
        int bpSys = int.tryParse(row[9].toString()) ?? 0;
        int bpDia = int.tryParse(row[10].toString()) ?? 0;
        int spO2 = int.tryParse(row[11].toString()) ?? 0;
        double temps = double.tryParse(row[12].toString()) ?? 0.0;
        int cholesterol = int.tryParse(row[13].toString()) ?? 0;

        String phone = '+91 ${9000000000 + random.nextInt(999999999)}';
        String email = '$id@healthflow.com'.toLowerCase(); 
        String dob = DateTime.now().subtract(Duration(days: age * 365)).toIso8601String().split('T')[0];

        double height = 160.0 + random.nextInt(30); // Random height between 160-190cm
        double weight = (bmi > 0) ? (bmi * (height / 100) * (height / 100)) : (50.0 + random.nextInt(40));

        batch.insert('users', {
            'user_id': id,
            'password': 'password123',
            'full_name': name,
            'role': 'patient',
            'email': email,
            'phone': phone,
            'dob': dob,
            'gender': gender,
            'blood_group': bloodGroup,
            'medical_condition': medicalCondition,
            'height': height,
            'weight': weight,
        }, conflictAlgorithm: ConflictAlgorithm.replace);

        batch.insert('vitals', {
          'user_id': id,
          'systolic': bpSys.toDouble(),
          'diastolic': bpDia.toDouble(),
          'blood_sugar': sugar.toDouble(),
          'heart_rate': heartRate.toDouble(),
          'weight': weight,
          'height': height,
          'spo2': spO2.toDouble(),
          'cholesterol': cholesterol.toDouble(),
          'bmi': bmi,
          'temperature': temps,
          'timestamp': DateTime.now().toIso8601String(),
        });
        
        count++;
      }
      
      await batch.commit(noResult: true);
      print('CSV Data Seeded Successfully: $count patients processed in batch.');
    } catch (e) {
      print('Error seeding from CSV: $e');
    }
  }

  // --- User Methods ---

  Future<User?> login(String identifier, String password) async {
    final db = await instance.database;
    print('Attempting login with: $identifier');
    
    final maps = await db.query(
      'users',
      where: '(email = ? OR user_id = ? OR phone = ?) AND password = ?',
      whereArgs: [identifier, identifier, identifier, password],
    );
    
    print('Login query found ${maps.length} results');

    if (maps.isNotEmpty) {
      return _mapToUser(maps.first);
    }
    return null;
  }

  Future<bool> registerUser(Map<String, dynamic> userData, String password) async {
    final db = await instance.database;
    try {
      // Generate ID logic (simple count based)
      final count = Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM users'));
      final prefix = userData['role'] == 'doctor' ? 'D' : 'P';
      final userId = '$prefix${(count! + 1).toString().padLeft(3, '0')}';

      final row = {
        'user_id': userId,
        'password': password,
        'full_name': userData['name'],
        'email': userData['email'],
        'phone': userData['phone'],
        'role': userData['role'],
        'dob': userData['dateOfBirth'],
        'gender': userData['gender'],
        'blood_group': userData['bloodGroup'],
        'specialty': userData['specialization'],
        'license_number': userData['licenseNumber'],
        'medical_condition': userData['medicalCondition'],
      };

      await db.insert('users', row);
      return true;
    } catch (e) {
      print('Error registering user: $e');
      rethrow;
    }
  }
  
  Future<bool> updateUser(User user) async {
    final db = await instance.database;
    
    final row = {
        'full_name': user.name,
        'phone': user.phone,
        'dob': user.dateOfBirth,
        'gender': user.gender,
        'blood_group': user.bloodGroup,
        'specialty': user.specialization,
        'license_number': user.licenseNumber,
        'medical_condition': user.medicalCondition,
    };
    
    final count = await db.update(
        'users', 
        row,
        where: 'user_id = ?',
        whereArgs: [user.id]
    );
    return count > 0;
  }
  
  Future<bool> changePassword(String userId, String newPassword) async {
    final db = await instance.database;
    final count = await db.update(
        'users', 
        {'password': newPassword},
        where: 'user_id = ?',
        whereArgs: [userId]
    );
    return count > 0;
  }

  User _mapToUser(Map<String, dynamic> map) {
    return User(
      id: map['user_id'],
      name: map['full_name'],
      email: map['email'],
      phone: map['phone'] ?? '',
      role: map['role'],
      specialization: map['specialty'],
      licenseNumber: map['license_number'],
      dateOfBirth: map['dob'],
      gender: map['gender'],
      bloodGroup: map['blood_group'],
      medicalCondition: map['medical_condition'],
      hospital: map['hospital'],
      // Calculate age if DOB exists
      age: map['dob'] != null ? _calculateAge(map['dob']) : null,
    );
  }

  int? _calculateAge(String dob) {
    try {
      final birthDate = DateTime.parse(dob);
      final today = DateTime.now();
      int age = today.year - birthDate.year;
      if (today.month < birthDate.month || (today.month == birthDate.month && today.day < birthDate.day)) {
        age--;
      }
      return age;
    } catch (e) {
      return null;
    }
  }

  // --- Appointment Methods ---

  Future<List<Appointment>> getAppointments(String userId, String role) async {
    final db = await instance.database;
    
    // Join with Users table to get names
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT 
        a.apt_id, a.datetime, a.type, a.status, a.notes,
        doc.user_id as doctor_id, doc.full_name as doctor_name, doc.specialty as doctor_specialty,
        pat.user_id as patient_id, pat.full_name as patient_name
      FROM appointments a
      JOIN users doc ON a.doctor_id = doc.user_id
      JOIN users pat ON a.patient_id = pat.user_id
      WHERE a.${role == 'doctor' ? 'doctor_id' : 'patient_id'} = ?
      ORDER BY a.datetime ASC
    ''', [userId]);

    return List.generate(maps.length, (i) {
      return Appointment(
        id: maps[i]['apt_id'],
        patientId: maps[i]['patient_id'],
        patientName: maps[i]['patient_name'],
        doctorId: maps[i]['doctor_id'],
        doctorName: maps[i]['doctor_name'],
        doctorSpecialization: maps[i]['doctor_specialty'] ?? 'General',
        dateTime: DateTime.parse(maps[i]['datetime']),
        type: maps[i]['type'],
        status: maps[i]['status'],
        notes: maps[i]['notes'],
      );
    });
  }

  Future<bool> createAppointment(Appointment appointment) async {
    final db = await instance.database;
    try {
      await db.insert('appointments', {
        'apt_id': appointment.id,
        'doctor_id': appointment.doctorId,
        'patient_id': appointment.patientId,
        'datetime': appointment.dateTime.toIso8601String(),
        'type': appointment.type,
        'status': appointment.status,
        'notes': appointment.notes,
      });
      return true;
    } catch (e) {
      return false;
    }
  }
  
  Future<bool> updateAppointmentStatus(String aptId, String status) async {
      final db = await instance.database;
      final count = await db.update(
          'appointments',
          {'status': status},
          where: 'apt_id = ?',
          whereArgs: [aptId]
      );
      return count > 0;
  }

  // --- Chat Methods ---

  Future<List<Message>> getMessages(String userId, String otherUserId) async {
    final db = await instance.database;
    final result = await db.query(
      'messages',
      where: '(sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
      whereArgs: [userId, otherUserId, otherUserId, userId],
      orderBy: 'timestamp ASC',
    );
    return result.map((json) => Message.fromJson(json)).toList();
  }

  Future<List<Map<String, dynamic>>> getChatThreads(String userId) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.rawQuery('''
      SELECT DISTINCT 
        CASE WHEN sender_id = ? THEN receiver_id ELSE sender_id END as other_user_id
      FROM messages
      WHERE sender_id = ? OR receiver_id = ?
    ''', [userId, userId, userId]);
    
    List<Map<String, dynamic>> threads = [];
    for (var m in maps) {
       final otherId = m['other_user_id'];
       final otherUserMap = await db.query('users', where: 'user_id = ?', whereArgs: [otherId]);
       if (otherUserMap.isNotEmpty) {
          final lastMsg = await db.query('messages', 
            where: '(sender_id = ? AND receiver_id = ?) OR (sender_id = ? AND receiver_id = ?)',
            whereArgs: [userId, otherId, otherId, userId],
            orderBy: 'timestamp DESC',
            limit: 1
          );
          
          threads.add({
             'user': _mapToUser(otherUserMap.first),
             'lastMessage': lastMsg.isNotEmpty ? Message.fromJson(lastMsg.first) : null
          });
       }
    }
    // Sort by last message timestamp
    threads.sort((a, b) {
       final tA = (a['lastMessage'] as Message?)?.timestamp ?? DateTime(0);
       final tB = (b['lastMessage'] as Message?)?.timestamp ?? DateTime(0);
       return tB.compareTo(tA);
    });
    return threads;
  }

  Future<bool> sendMessage(Message message) async {
    final db = await instance.database;
    try {
      await db.insert('messages', message.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }
  Future<List<Vital>> getVitals(String userId) async {
    final db = await instance.database;
    final result = await db.query(
      'vitals',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
    );
    return result.map((json) => Vital.fromJson(json)).toList();
  }
  
  Future<Vital?> getLatestVitals(String userId) async {
    try {
      final list = await getVitals(userId);
      if (list.isNotEmpty) return list.first;
      return null;
    } catch(e) {
      print('Error getting vitals: $e');
      return null;
    }
  }

  Future<bool> addVital(Vital vital) async {
    final db = await instance.database;
    try {
      await db.insert('vitals', vital.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }
  
  // --- Notifications ---
  
  Future<List<NotificationModel>> getNotifications(String userId) async {
    final db = await instance.database;
    final result = await db.query(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
    );
    return result.map((json) => NotificationModel.fromJson(json)).toList();
  }
  
  Future<int> getUnreadNotificationCount(String userId) async {
     final db = await instance.database;
     final result = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM notifications WHERE user_id = ? AND is_read = 0',
      [userId]
     ));
     return result ?? 0;
  }
  
  Future<bool> markNotificationAsRead(int id) async {
    final db = await instance.database;
    final count = await db.update(
        'notifications',
        {'is_read': 1},
        where: 'id = ?',
        whereArgs: [id]
    );
    return count > 0;
  }
  
  Future<bool> addNotification(NotificationModel notification) async {
    final db = await instance.database;
    try {
      await db.insert('notifications', notification.toJson());
      return true;
    } catch (e) {
      return false;
    }
  }

  // --- Prescription Methods ---

  Future<bool> addPrescription(Map<String, dynamic> data) async {
    final db = await instance.database;
    try {
      await db.insert('prescriptions', {
        'doctor_id': data['doctor_id'],
        'patient_id': data['patient_id'],
        'medication': data['medication'],
        'dosage': data['dosage'],
        'frequency': data['frequency'],
        'duration': data['duration'],
        'timestamp': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      print('Error adding prescription: $e');
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getPrescriptions(String userId) async {
    final db = await instance.database;
    return await db.query(
      'prescriptions',
      where: 'patient_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
    );
  }

  Future<List<User>> getAllPatients() async {
    final db = await instance.database;
    final maps = await db.query('users', where: 'role = ?', whereArgs: ['patient']);
    return maps.map((m) => _mapToUser(m)).toList();
  }

  Future<List<User>> getAllDoctors() async {
    final db = await instance.database;
    final maps = await db.query('users', where: 'role = ?', whereArgs: ['doctor']);
    return maps.map((m) => _mapToUser(m)).toList();
  }

  Future<int> getTotalPatientCount() async {
    final db = await instance.database;
    final count = Sqflite.firstIntValue(await db.rawQuery(
      'SELECT COUNT(*) FROM users WHERE role = ?',
      ['patient']
    ));
    return count ?? 0;
  }

  Future<List<User>> getRecentPatients({int limit = 5}) async {
    final db = await instance.database;
    final maps = await db.query(
      'users',
      where: 'role = ?',
      whereArgs: ['patient'],
      orderBy: 'id DESC', // Assuming higher ID means more recently added
      limit: limit,
    );
    return maps.map((m) => _mapToUser(m)).toList();
  }
}
