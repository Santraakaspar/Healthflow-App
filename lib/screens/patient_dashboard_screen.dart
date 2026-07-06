import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../services/nutrition_service.dart';
import '../services/auth_service.dart';
import '../services/appointment_service.dart';
import '../models/nutrition_model.dart';
import 'settings_screen.dart';
import 'appointments_screen.dart';
import 'medical_records_screen.dart';
import 'nutrition_screen.dart';
import 'chat_screen.dart';
import '../services/database_helper.dart';
import '../models/vital_model.dart';
import '../models/notification_model.dart';

class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen> {
  int _selectedIndex = 0;

  Vital? _latestVitals;
  bool _loadingVitals = true;
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser != null) {
      try {
        // Appointments
        Provider.of<AppointmentService>(context, listen: false)
            .fetchAppointments(auth.currentUser!.id, auth.currentUser!.role);
        
        // Vitals
        final vitals = await DatabaseHelper.instance.getLatestVitals(auth.currentUser!.id);
        if (mounted) {
           setState(() {
             _latestVitals = vitals;
           });
        }
        
        // Notifications
        _fetchNotifications();
      } catch(e) {
         print('Error in loadData: $e');
      } finally {
        if (mounted) {
             setState(() {
                 _loadingVitals = false;
             });
        }
      }
    } else {
        if (mounted) {
             setState(() {
                 _loadingVitals = false;
             });
        }
    }
  }
  
  Future<void> _fetchNotifications() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if(auth.currentUser != null) {
        final count = await DatabaseHelper.instance.getUnreadNotificationCount(auth.currentUser!.id);
        if (mounted) {
            setState(() {
                _unreadNotifications = count;
            });
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Provider.of<LanguageService>(context);

    return Scaffold(
      body: _selectedIndex == 0
          ? _buildDashboard(languageService)
          : _selectedIndex == 1
              ? _buildAppointments(languageService)
              : _selectedIndex == 2
                  ? _buildRecords(languageService)
                  : _buildSettings(languageService),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard),
            label: languageService.t('dash'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_today_outlined),
            selectedIcon: const Icon(Icons.calendar_today),
            label: languageService.t('appointments'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_outlined),
            selectedIcon: const Icon(Icons.folder),
            label: languageService.t('records'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: languageService.t('settings'),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(LanguageService lang) {
    return CustomScrollView(
      slivers: [
        // App Bar
        SliverAppBar.large(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                lang.t('goodMorning'),
                style: const TextStyle(fontSize: 16),
              ),
                  Consumer<AuthService>(
                    builder: (context, auth, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.currentUser?.name ?? lang.t('guestUser'),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        if (auth.currentUser?.medicalCondition != null)
                          Text(
                            auth.currentUser!.medicalCondition!.isNotEmpty 
                                ? '(${auth.currentUser!.medicalCondition!})'
                                : '',
                            style: TextStyle(
                              fontSize: 12, 
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.normal
                            ),
                          ),
                      ],
                    ),
                  ),
            ],
          ),
          actions: [
            IconButton(
              icon: Badge(
                isLabelVisible: _unreadNotifications > 0,
                label: Text('$_unreadNotifications'),
                child: const Icon(Icons.notifications_outlined),
              ),
              onPressed: () {
                _showNotificationsDialog(context, lang);
              },
            ),
            const SizedBox(width: 8),
          ],
        ),

        // Content
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Vitals Section
              Text(
                lang.t('vitals_label'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),

              // Vitals Grid
              if (_loadingVitals) 
                 const Center(child: CircularProgressIndicator())
              else
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.05,
                children: [
                   _buildVitalCard(
                    lang.t('bloodPressure'),
                    _latestVitals != null ? '${_latestVitals!.systolic.toInt()}/${_latestVitals!.diastolic.toInt()}' : '--/--',
                    'mmHg',
                    Icons.favorite,
                    Colors.red,
                    _getBpStatus(_latestVitals),
                    lang,
                  ),
                  _buildVitalCard(
                    lang.t('sugar'),
                    _latestVitals != null ? '${_latestVitals!.bloodSugar.toInt()}' : '--',
                    'mg/dL',
                    Icons.water_drop,
                    Colors.orange,
                    _getSugarStatus(_latestVitals),
                    lang,
                  ),
                  _buildVitalCard(
                    lang.t('heartRate'),
                    _latestVitals != null ? '${_latestVitals!.heartRate.toInt()}' : '--',
                    lang.t('bpm'),
                    Icons.monitor_heart,
                    Colors.pink,
                    _getHeartRateStatus(_latestVitals),
                    lang,
                  ),
                  _buildVitalCard(
                    lang.t('bmi'),
                    _latestVitals != null 
                        ? (_latestVitals!.bmi > 0 ? _latestVitals!.bmi.toStringAsFixed(1) : (_latestVitals!.height > 0 ? (_latestVitals!.weight / ((_latestVitals!.height/100) * (_latestVitals!.height/100))).toStringAsFixed(1) : '--'))
                        : '--',
                    '',
                    Icons.accessibility_new,
                    Colors.green,
                    _getBmiStatus(_latestVitals),
                    lang,
                  ),
                  _buildVitalCard(
                    lang.t('cholesterol'),
                    _latestVitals != null ? '${_latestVitals!.cholesterol.toInt()}' : '--',
                    'mg/dL',
                    Icons.science,
                    Colors.purple,
                    _getCholesterolStatus(_latestVitals),
                    lang,
                  ),
                  _buildVitalCard(
                    lang.t('spo2'),
                    _latestVitals != null ? '${_latestVitals!.spo2.toInt()}' : '--',
                    '%',
                    Icons.air,
                    Colors.blue,
                    _getSpo2Status(_latestVitals),
                    lang,
                  ),

                ],
              ),

              const SizedBox(height: 32),

              // Medications Section
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.t('activeMedications'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  TextButton(
                    onPressed: () {},
                    child: Text(lang.t('viewFullReport')),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Medication Cards
              _buildMedicationCard(
                'Metformin',
                '500mg',
                'Twice daily after meals',
                '30 days',
                lang,
              ),
              const SizedBox(height: 12),
              _buildMedicationCard(
                'Aspirin',
                '75mg',
                'Once daily in the morning',
                '60 days',
                lang,
              ),

              const SizedBox(height: 32),

              // Upcoming Appointments
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.t('appointments'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedIndex = 1);
                    },
                    child: Text(lang.t('viewCalendar')),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Appointment Card (Real Data)
              Consumer<AppointmentService>(
                builder: (context, appointmentService, child) {
                  final auth = Provider.of<AuthService>(context, listen: false);
                  if (auth.currentUser == null) return const SizedBox();
                  
                  final upcoming = appointmentService.getUpcomingAppointments(
                    auth.currentUser!.id, 
                    auth.currentUser!.role
                  );

                  if (upcoming.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(lang.t('noAppointments') ?? 'No upcoming appointments'),
                      ),
                    );
                  }

                  final apt = upcoming.first;
                  return _buildAppointmentCard(
                    apt.doctorName,
                    apt.doctorSpecialization,
                    '${apt.dateTime.day}/${apt.dateTime.month} ${apt.dateTime.hour}:${apt.dateTime.minute.toString().padLeft(2, '0')}',
                    apt.type,
                    lang,
                  );
                },
              ),

              const SizedBox(height: 24),

              // Nutrition Recommendations
              // Nutrition Recommendations
              Text(
                lang.t('nutritionRecommendations'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),

              _buildNutritionCard(lang),

              const SizedBox(height: 24),

              // Quick Actions
              // Quick Actions
              Text(
                lang.t('quickActions'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: _buildQuickAction(
                      Icons.add_circle_outline,
                      lang.t('bookAppointment'),
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      Icons.chat_bubble_outline,
                      lang.t('chat'),
                      Colors.green,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _buildVitalCard(
    String title,
    String value,
    String unit,
    IconData icon,
    Color color,
    String status,
    LanguageService lang,
  ) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: status == 'high' 
                        ? Colors.red 
                        : status == 'moderate' 
                            ? Colors.orange 
                            : status == 'low' 
                                ? Colors.blue 
                                : Colors.green,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    lang.t(status),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1.1,
                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.8),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 2),
                  if (unit.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        unit,
                        style: TextStyle(
                          fontSize: 9,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMedicationCard(
    String name,
    String dosage,
    String frequency,
    String duration,
    LanguageService lang,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.medication, color: Colors.blue),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('$dosage • $frequency'),
            const SizedBox(height: 2),
            Text(
              '${lang.t('duration')}: $duration',
              style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (String value) {
            if (value == 'View Details') {
              _showMedicationDetails(name, dosage, frequency, duration, lang);
            } else if (value == 'Refill Request') {
              _requestRefill(name, lang);
            } else if (value == 'Set Reminder') {
              _setMedicationReminder(name, lang);
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
             PopupMenuItem<String>(
              value: 'View Details',
              child: Row(
                children: [
                  const Icon(Icons.visibility_outlined, size: 20),
                  const SizedBox(width: 12),
                  Text(lang.t('viewDetails') ?? 'View Details'),
                ],
              ),
            ),
             PopupMenuItem<String>(
              value: 'Refill Request',
              child: Row(
                children: [
                  const Icon(Icons.refresh, size: 20),
                  const SizedBox(width: 12),
                  Text(lang.t('refillRequest') ?? 'Refill Request'),
                ],
              ),
            ),
             PopupMenuItem<String>(
              value: 'Set Reminder',
              child: Row(
                children: [
                  const Icon(Icons.alarm, size: 20),
                  const SizedBox(width: 12),
                  Text(lang.t('setReminder') ?? 'Set Reminder'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(
    String doctorName,
    String specialization,
    String dateTime,
    String type,
    LanguageService lang,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.blue.withOpacity(0.1),
              child: const Icon(Icons.person, color: Colors.blue, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    doctorName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    specialization,
                    style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.access_time, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        dateTime,
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    type,
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  String _getBpStatus(Vital? v) {
    if (v == null) return 'normal';
    if (v.systolic > 140 || v.diastolic > 90) return 'high';
    return 'normal';
  }

  String _getSugarStatus(Vital? v) {
    if (v == null) return 'normal';
    if (v.bloodSugar > 140) return 'high';
    if (v.bloodSugar < 70) return 'low';
    return 'normal';
  }

  String _getHeartRateStatus(Vital? v) {
    if (v == null) return 'normal';
    if (v.heartRate > 100) return 'high';
    if (v.heartRate < 60 && v.heartRate > 0) return 'low';
    return 'normal';
  }

  String _getBmiStatus(Vital? v) {
    if (v == null) return 'normal';
    double bmi = v.bmi > 0 ? v.bmi : (v.height > 0 ? v.weight / ((v.height/100) * (v.height/100)) : 0);
    if (bmi >= 30) return 'high'; // Obese
    if (bmi >= 25 && bmi < 30) return 'moderate'; // Overweight
    if (bmi > 0 && bmi < 18.5) return 'low'; // Underweight
    return 'normal';
  }

  String _getCholesterolStatus(Vital? v) {
    if (v == null) return 'normal';
    if (v.cholesterol >= 240) return 'high';
    if (v.cholesterol >= 200) return 'moderate'; // Borderline is moderate
    return 'normal';
  }

  String _getSpo2Status(Vital? v) {
    if (v == null) return 'normal';
    if (v.spo2 < 95 && v.spo2 > 0) return 'low';
    return 'normal';
  }

  Widget _buildQuickAction(IconData icon, String label, Color color) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          final lang = Provider.of<LanguageService>(context, listen: false);
          if (label == lang.t('bookAppointment')) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AppointmentsScreen(initialTabIndex: 2)),
            );
          }
 else if (label == lang.t('chat')) {
            _showChatDialog(context, lang);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showBookAppointmentDialog(BuildContext context, LanguageService lang) {
    final TextEditingController reasonController = TextEditingController();
    String selectedDoctor = 'Dr. Sarah Johnson';
    String selectedType = 'General Checkup';
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = const TimeOfDay(hour: 10, minute: 0);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.calendar_today, color: Colors.blue),
              const SizedBox(width: 12),
              Text(lang.t('bookAppointment')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Doctor Selection
                const Text('Select Doctor', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedDoctor,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    'Dr. Sarah Johnson',
                    'Dr. Amit Patel',
                    'Dr. Priya Sharma',
                    'Dr. Rajesh Kumar',
                  ].map((doctor) => DropdownMenuItem(value: doctor, child: Text(doctor))).toList(),
                  onChanged: (value) => setState(() => selectedDoctor = value!),
                ),
                const SizedBox(height: 16),

                // Appointment Type
                const Text('Appointment Type', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: selectedType,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: [
                    'General Checkup',
                    'Follow-up',
                    'Consultation',
                    'Lab Review',
                    'Emergency',
                  ].map((type) => DropdownMenuItem(value: type, child: Text(type))).toList(),
                  onChanged: (value) => setState(() => selectedType = value!),
                ),
                const SizedBox(height: 16),

                // Date Selection
                const Text('Select Date', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 90)),
                    );
                    if (date != null) setState(() => selectedDate = date);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, size: 20),
                        const SizedBox(width: 12),
                        Text('${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Time Selection
                const Text('Select Time', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                    );
                    if (time != null) setState(() => selectedTime = time);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time, size: 20),
                        const SizedBox(width: 12),
                        Text(selectedTime.format(context)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Reason
                const Text('Reason for Visit', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Describe your symptoms or reason for visit...',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final auth = Provider.of<AuthService>(context, listen: false);
                final aptService = Provider.of<AppointmentService>(context, listen: false);
                
                if (auth.currentUser != null) {
                   Navigator.pop(context);
                   
                   final success = await aptService.bookAppointment(
                      patientId: auth.currentUser!.id,
                      patientName: auth.currentUser!.name,
                      doctorId: selectedDoctor == 'Dr. Sarah Johnson' ? 'D001' : 'D002', // quick mock mapping
                      doctorName: selectedDoctor,
                      doctorSpecialization: 'Cardiologist', // mock
                      dateTime: DateTime(
                        selectedDate.year, 
                        selectedDate.month, 
                        selectedDate.day, 
                        selectedTime.hour, 
                        selectedTime.minute
                      ),
                      type: selectedType,
                      notes: reasonController.text,
                   );

                   if (success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Appointment booked successfully!'),
                          backgroundColor: Colors.green,
                        ),
                      );
                   }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Book Appointment'),
            ),
          ],
        ),
      ),
    );
  }

  void _showNotificationsDialog(BuildContext context, LanguageService lang) async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser == null) return;
    
    final notifications = await DatabaseHelper.instance.getNotifications(auth.currentUser!.id);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
            children: [
                Icon(Icons.notifications, color: Colors.blue),
                SizedBox(width: 8),
                Text('Notifications'),
            ]
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: notifications.isEmpty 
          ? const Center(child: Text('No notifications'))
          : ListView.separated(
            shrinkWrap: true,
            itemCount: notifications.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
               final notif = notifications[index];
               // Mark as read when viewed (simplified logic: mark all as read when dialog opens?)
               // Ideally, we mark individual, but for now let's mark specific on tap or just display
               return ListTile(
                 leading: Icon(
                    notif.type == 'appointment' ? Icons.calendar_today :
                    notif.type == 'message' ? Icons.message : Icons.info,
                    color: notif.isRead ? Colors.grey : Colors.blue,
                 ),
                 title: Text(notif.title, style: TextStyle(fontWeight: notif.isRead ? FontWeight.normal : FontWeight.bold)),
                 subtitle: Text(notif.body),
                 trailing: Text(
                    _formatTime(notif.timestamp),
                    style: TextStyle(fontSize: 10, color: Colors.grey),
                 ),
                 onTap: () async {
                    if (!notif.isRead) {
                        await DatabaseHelper.instance.markNotificationAsRead(notif.id!);
                        _fetchNotifications(); // Refresh badge
                        Navigator.pop(context);
                        _showNotificationsDialog(context, lang); // Reopen to refresh list
                    }
                 },
               );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
     return "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
  }
  
  void _showChatDialog(BuildContext context, LanguageService lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.chat_bubble, color: Colors.green),
            const SizedBox(width: 12),
            Text(lang.t('chatWithSupport')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.blue.withOpacity(0.1),
                child: const Icon(Icons.medical_services, color: Colors.blue),
              ),
              title: Text(lang.t('healthBotAI')),
              subtitle: Text(lang.t('getInstantHealthAdvice')),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context); // Close dialog
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChatScreen(
                    otherUserId: 'AI_BOT',
                    otherUserName: 'HealthBot AI',
                    isBot: true,
                  )),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.purple.withOpacity(0.1),
                child: const Icon(Icons.person, color: Colors.purple),
              ),
              title: const Text('Dr. Sarah Johnson'),
              subtitle: const Text('Your primary care physician'),
              trailing: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  lang.t('online'),
                  style: const TextStyle(color: Colors.green, fontSize: 11),
                ),
              ),
              onTap: () {
                Navigator.pop(context); // Close dialog first if open, but this is a navigation from dialog?
                // Wait, this method _showChatDialog is called from quick action.
                // The dialog items should navigate.
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChatScreen(
                    otherUserId: 'D001', 
                    otherUserName: 'Dr. Sarah Johnson',
                  )),
                );
              },
            ),
            const Divider(),
            ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.orange.withOpacity(0.1),
                child: const Icon(Icons.support_agent, color: Colors.orange),
              ),
              title: Text(lang.t('customerSupport')),
              subtitle: Text(lang.t('getHelpWithAccount')),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChatScreen(
                    otherUserId: 'SUPPORT',
                    otherUserName: 'Customer Support',
                  )),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('close')),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionCard(LanguageService lang) {
    // Generate nutrition recommendations based on actual patient vitals
    final recommendation = NutritionService.analyzeVitals(
      bloodPressureSystolic: _latestVitals?.systolic ?? 120,
      bloodPressureDiastolic: _latestVitals?.diastolic ?? 80,
      bloodSugar: _latestVitals?.bloodSugar ?? 95,
      heartRate: _latestVitals?.heartRate ?? 72,
      bmi: _latestVitals != null
          ? (_latestVitals!.bmi > 0
              ? _latestVitals!.bmi
              : (_latestVitals!.height > 0
                  ? _latestVitals!.weight /
                      ((_latestVitals!.height / 100) *
                          (_latestVitals!.height / 100))
                  : 23.5))
          : 23.5,
      cholesterol: _latestVitals?.cholesterol ?? 180,
      spo2: _latestVitals?.spo2 ?? 98,
    );

    final eatFoods = recommendation.foodsToEat.take(4).toList();
    final avoidFoods = recommendation.foodsToAvoid.take(4).toList();

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withOpacity(0.75),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.restaurant_menu, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lang.t('nutritionRecommendations'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          NutritionScreen(recommendation: recommendation),
                    ),
                  ),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Text(
                          lang.t('viewAll') ?? 'View All',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 12),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_ios,
                            color: Colors.white, size: 11),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Condition chip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: recommendation.condition.toLowerCase().contains('healthy')
                        ? Colors.green.withOpacity(0.12)
                        : Colors.orange.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color:
                          recommendation.condition.toLowerCase().contains('healthy')
                              ? Colors.green.withOpacity(0.4)
                              : Colors.orange.withOpacity(0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        recommendation.condition.toLowerCase().contains('healthy')
                            ? Icons.check_circle
                            : Icons.info_outline,
                        size: 14,
                        color:
                            recommendation.condition.toLowerCase().contains('healthy')
                                ? Colors.green
                                : Colors.orange,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        recommendation.condition,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              recommendation.condition.toLowerCase().contains('healthy')
                                  ? Colors.green.shade700
                                  : Colors.orange.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Advice text
          if (recommendation.advice.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                recommendation.advice.trim(),
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

          const SizedBox(height: 14),

          // RECOMMENDED (EAT) section
          if (eatFoods.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check,
                        color: Colors.white, size: 12),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    lang.t('recommendedEat') ?? 'RECOMMENDED (EAT)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: eatFoods.length,
                itemBuilder: (context, index) {
                  return _buildDashboardFoodTile(
                      eatFoods[index], true, recommendation, lang);
                },
              ),
            ),
          ],

          const SizedBox(height: 14),

          // RESTRICTIVE (AVOID) section
          if (avoidFoods.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.close,
                        color: Colors.white, size: 12),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    lang.t('restrictiveAvoid') ?? 'RESTRICTIVE (AVOID)',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 110,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: avoidFoods.length,
                itemBuilder: (context, index) {
                  return _buildDashboardFoodTile(
                      avoidFoods[index], false, recommendation, lang);
                },
              ),
            ),
          ],

          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildDashboardFoodTile(
    FoodItem food,
    bool isEat,
    NutritionRecommendation recommendation,
    LanguageService lang,
  ) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NutritionScreen(recommendation: recommendation),
        ),
      ),
      child: Container(
        width: 82,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    food.imageUrl,
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: isEat
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _getDashboardFoodIcon(food.category),
                        size: 32,
                        color: isEat ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 3,
                  right: 3,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isEat ? Colors.green : Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isEat ? Icons.check : Icons.close,
                      color: Colors.white,
                      size: 10,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              food.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getDashboardFoodIcon(String category) {
    switch (category.toLowerCase()) {
      case 'fruits': return Icons.apple;
      case 'vegetables': return Icons.eco;
      case 'grains': return Icons.grain;
      case 'protein': return Icons.set_meal;
      case 'dairy': return Icons.water_drop;
      case 'nuts': return Icons.circle;
      case 'drinks': return Icons.local_drink;
      case 'snacks': return Icons.cookie;
      default: return Icons.restaurant;
    }
  }

  Widget _buildAppointments(LanguageService lang) {
    return const AppointmentsScreen();
  }

  Widget _buildRecords(LanguageService lang) {
    return const MedicalRecordsScreen();
  }

  Widget _buildSettings(LanguageService lang) {
    return const SettingsScreen();
  }
  void _showMedicationDetails(String name, String dosage, String frequency, String duration, LanguageService lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(name),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             _buildDetailRow(lang.t('dosage') ?? 'Dosage', dosage),
             _buildDetailRow(lang.t('frequency') ?? 'Frequency', frequency),
             _buildDetailRow(lang.t('duration') ?? 'Duration', duration),
             const SizedBox(height: 16),
             Text(
               lang.t('instructions') ?? 'Instructions:',
               style: const TextStyle(fontWeight: FontWeight.bold),
             ),
             const Text('Take with water. Do not crush or chew.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('close') ?? 'Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _requestRefill(String name, LanguageService lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.t('refillRequest') ?? 'Refill Request'),
        content: Text('${lang.t('confirmRefill') ?? 'Request a refill for'} $name?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel') ?? 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${lang.t('refillSent') ?? 'Refill request sent for'} $name')),
              );
            },
            child: Text(lang.t('sendRequest') ?? 'Send Request'),
          ),
        ],
      ),
    );
  }

  Future<void> _setMedicationReminder(String name, LanguageService lang) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    
    if (picked != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${lang.t('reminderSet') ?? 'Reminder set for'} $name ${lang.t('at') ?? 'at'} ${picked.format(context)}'
          )
        ),
      );
    }
  }
}
