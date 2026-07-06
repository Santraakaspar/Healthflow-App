import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/language_service.dart';
import '../services/appointment_service.dart';
import '../models/appointment_model.dart';
import 'settings_screen.dart';
import 'appointments_screen.dart';
import 'patient_list_screen.dart';
import 'chat_screen.dart';
import 'package:intl/intl.dart';
import '../services/database_helper.dart';
import '../models/user_model.dart';
import '../models/vital_model.dart';
import '../models/message_model.dart';


class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  int _selectedIndex = 0;
  int _scheduleTabIndex = 0;
  int _totalPatientCount = 0;
  List<User> _recentPatients = [];

  @override
  void initState() {
    super.initState();
    _refreshData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.currentUser != null) {
        Provider.of<AppointmentService>(context, listen: false)
            .fetchAppointments(auth.currentUser!.id, auth.currentUser!.role);
      }
    });
  }

  Future<void> _refreshData() async {
    final count = await DatabaseHelper.instance.getTotalPatientCount();
    final recent = await DatabaseHelper.instance.getRecentPatients(limit: 5);
    if (mounted) {
      setState(() {
        _totalPatientCount = count;
        _recentPatients = recent;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Provider.of<LanguageService>(context);

    return Scaffold(
      body: _selectedIndex == 0
          ? _buildDashboard(languageService)
          : _selectedIndex == 1
              ? _buildPatients(languageService)
              : _selectedIndex == 2
                  ? _buildSchedule(languageService)
                  : _selectedIndex == 3
                      ? _buildMessages(languageService)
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
            icon: const Icon(Icons.people_outline),
            selectedIcon: const Icon(Icons.people),
            label: languageService.t('patients'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_today_outlined),
            selectedIcon: const Icon(Icons.calendar_today),
            label: languageService.t('schedule'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_outlined),
            selectedIcon: const Icon(Icons.chat),
            label: languageService.t('messages'),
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
     final appointments = Provider.of<AppointmentService>(context).appointments;
     final today = DateTime.now();
     
     final todayAppointments = appointments.where((apt) => 
        apt.dateTime.year == today.year && 
        apt.dateTime.month == today.month && 
        apt.dateTime.day == today.day && 
        apt.status != 'cancelled'
     ).toList();

     final totalPatients = appointments.map((e) => e.patientId).toSet().length;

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
                builder: (context, auth, _) => Text(
                  auth.currentUser?.name ?? 'Dr. Unknown',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {},
            ),
            const SizedBox(width: 8),
          ],
        ),

        // Content
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Statistics Cards
              Text(
                lang.t('overview'),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),

              // Stats Grid
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.4,
                children: [
                  InkWell(
                    onTap: () {
                      // Navigate to schedule/appointments Today tab
                      setState(() {
                         _selectedIndex = 2;
                         _scheduleTabIndex = 0;
                      });
                    },
                    child: _buildStatCard(
                      lang.t('todayPatients'),
                      todayAppointments.length.toString(),
                      Icons.people,
                      Colors.blue,
                      lang.t('todayAppointmentsSubtitle'),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      // Navigate to schedule/appointments Requests tab
                      setState(() {
                         _selectedIndex = 2;
                         _scheduleTabIndex = 1; 
                      });
                    },
                    child: _buildStatCard(
                      lang.t('appointments'),
                      appointments.where((a) => a.status == 'pending').length.toString(),
                      Icons.calendar_today,
                      Colors.green,
                      lang.t('pendingUpcoming'),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      // Navigate to all patients
                      setState(() => _selectedIndex = 1);
                    },
                    child: _buildStatCard(
                      lang.t('totalPatients'),
                      _totalPatientCount.toString(),
                      Icons.person_add,
                      Colors.orange,
                      lang.t('uniquePatients'),
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      // Show consultations dialog 
                      _showConsultationsDialog(context, lang);
                    },
                    child: _buildStatCard(
                      lang.t('consultations_caps') ?? 'Consultations',
                      todayAppointments.where((a) => a.type == 'Video Call').length.toString(),
                      Icons.video_call,
                      Colors.purple,
                      lang.t('videoCallsToday'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Today's Schedule
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.t('todaySchedule'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedIndex = 2);
                    },
                    child: Text(lang.t('viewCalendar')),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Appointment Timeline (Dynamic)
              if (todayAppointments.isEmpty)
                 Center(child: Padding(
                   padding: const EdgeInsets.all(16.0),
                   child: Text(lang.t('noAppointmentsToday'), style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                 ))
              else
                 ...todayAppointments.take(3).map((apt) => _buildAppointmentItem(
                    apt.id,
                    DateFormat('hh:mm a').format(apt.dateTime),
                    apt.patientName,
                    apt.patientId,
                    apt.type,
                    apt.status,
                    lang
                 )),

              const SizedBox(height: 32),

              // Recent Patients (Just showing a few from the appointments for now as a proxy)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    lang.t('recentPatients'),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _selectedIndex = 1);
                    },
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Recent Patient Cards
              if (_recentPatients.isEmpty)
                const Center(child: Text('No patients yet'))
              else
                ..._recentPatients.map((patient) => _buildPatientCard(
                  patient, // Pass the full patient object
                  lang,
                )),

              const SizedBox(height: 24),

              // Quick Actions
              Text(
                'Quick Actions',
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
                      'Add Patient',
                      Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      Icons.calendar_month,
                      'Schedule',
                      Colors.green,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickAction(
                      Icons.description_outlined,
                      'Prescribe',
                      Colors.orange,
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

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 20),
                ),
                const Icon(Icons.trending_up, color: Colors.green, size: 18),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 11,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAppointmentItem(
    String appointmentId,
    String time,
    String patientName,
    String patientId,
    String type,
    String status,
    LanguageService lang,
  ) {
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case 'completed':
        statusColor = Colors.green;
        statusText = lang.t('completed');
        statusIcon = Icons.check_circle;
        break;
      case 'ongoing':
        statusColor = Colors.blue;
        statusText = lang.t('ongoing');
        statusIcon = Icons.play_circle;
        break;
      case 'break':
        statusColor = Colors.orange;
        statusText = lang.t('lunch_break');
        statusIcon = Icons.restaurant;
        break;
      default:
        statusColor = Colors.grey;
        statusText = lang.t('pending');
        statusIcon = Icons.schedule;
    }

    return Card(
      elevation: status == 'ongoing' ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: status == 'ongoing'
            ? BorderSide(color: Colors.blue, width: 2)
            : BorderSide.none,
      ),
      child: ListTile(
        leading: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              time,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ],
        ),
        title: Text(
          patientName,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: status != 'break'
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 4),
                  Text('ID: $patientId'),
                  const SizedBox(height: 2),
                  Text(type, style: TextStyle(fontSize: 12)),
                ],
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status == 'pending')
              IconButton(
                icon: const Icon(Icons.check_circle, color: Colors.green),
                onPressed: () async {
                   await Provider.of<AppointmentService>(context, listen: false).confirmAppointment(appointmentId); 
                },
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 16, color: statusColor),
                  const SizedBox(width: 4),
                  Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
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

  Widget _buildPatientCard(
    User patient,
    LanguageService lang,
  ) {
    final name = patient.name;
    final id = patient.id;
    final age = '${patient.age ?? "--"} years';
    final gender = patient.gender ?? 'Unknown';
    final condition = patient.medicalCondition ?? 'General';
    final risk = 'normal'; // Default risk

    Color riskColor = risk == 'high'
        ? Colors.red
        : risk == 'borderline'
            ? Colors.orange
            : Colors.green;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: CircleAvatar(
          radius: 25,
          backgroundColor: Colors.blue.withOpacity(0.1),
          child: Text(
            name[0],
            style: const TextStyle(
              color: Colors.blue,
              fontWeight: FontWeight.bold,
              fontSize: 20,
            ),
          ),
        ),
        title: Text(
          name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text('$id • $age • $gender'),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: riskColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  condition,
                  style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6)),
                ),
              ],
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline, size: 20),
              color: Colors.blue,
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ChatScreen(
                    otherUserId: id, // Assuming ID is correct user_id
                    otherUserName: name,
                  )),
                );
              },
            ),
            IconButton(
              icon: const Icon(Icons.arrow_forward_ios, size: 16),
              onPressed: () {
                _showPatientDetailsDialog(context, name, id, age, gender, condition, risk, lang);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientDetailsDialog(
    BuildContext context,
    String name,
    String id,
    String age,
    String gender,
    String condition,
    String risk,
    LanguageService lang,
  ) {
    showDialog(
      context: context,
      builder: (context) => FutureBuilder<List<Vital>>(
        future: DatabaseHelper.instance.getVitals(id),
        builder: (context, snapshot) {
          final vitals = snapshot.data?.isNotEmpty == true ? snapshot.data!.last : null;
          
          return AlertDialog(
            title: Row(
              children: [
                CircleAvatar(
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  child: Text(name[0], style: const TextStyle(color: Colors.blue)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('ID: $id', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal)),
                    ],
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildDetailRow(lang.t('age') ?? 'Age', age),
                  _buildDetailRow(lang.t('gender') ?? 'Gender', gender),
                  _buildDetailRow(lang.t('condition') ?? 'Condition', condition),
                  const Divider(height: 32),
                  Text(
                    lang.t('latestVitals') ?? 'Latest Vitals',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 12),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Center(child: CircularProgressIndicator())
                  else if (vitals == null)
                    const Text('No vitals recorded yet')
                  else ...[
                    _buildVitalRow('BP', '${vitals.systolic.toInt()}/${vitals.diastolic.toInt()} mmHg', Icons.speed, Colors.red),
                    _buildVitalRow('Heart Rate', '${vitals.heartRate.toInt()} BPM', Icons.favorite, Colors.pink),
                    _buildVitalRow('Blood Sugar', '${vitals.bloodSugar.toInt()} mg/dL', Icons.water_drop, Colors.orange),
                    _buildVitalRow('SpO2', '${vitals.spo2.toInt()}%', Icons.air, Colors.blue),
                    _buildVitalRow('Temperature', '${vitals.temperature}°C', Icons.thermostat, Colors.amber),
                    _buildVitalRow('Weight', '${vitals.weight} kg', Icons.monitor_weight, Colors.teal),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(lang.t('close') ?? 'Close'),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.monitor_heart, size: 16, color: Colors.red),
                label: const Text('Update Vitals', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
                onPressed: () {
                  Navigator.pop(context);
                  _showUpdateVitalsDialog(context, id, name);
                },
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChatScreen(
                        otherUserId: id,
                        otherUserName: name,
                      ),
                    ),
                  );
                },
                child: Text(lang.t('chat') ?? 'Chat'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildVitalRow(String label, String value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(fontSize: 14)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildQuickAction(IconData icon, String label, Color color) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () {
          // Handle quick action taps
          if (label == 'Add Patient') {
            _showAddPatientDialog(context);
          } else if (label == 'Schedule') {
            setState(() => _selectedIndex = 2);
          } else if (label == 'Prescribe') {
            _showPrescribeDialog(context);
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showConsultationsDialog(BuildContext context, LanguageService lang) {
    // Only showing static for now unless we filter appointments by video call type
    // Let's use real data
    final videoAppointments = Provider.of<AppointmentService>(context, listen: false)
        .appointments
        .where((a) => a.type == 'Video Call' && a.status != 'cancelled' && a.status != 'completed')
        .toList();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.video_call, color: Colors.purple),
            const SizedBox(width: 12),
            const Text('Upcoming Consultations'),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: videoAppointments.isEmpty 
          ? Padding(
             padding: EdgeInsets.all(16),
             child: Text("No upcoming video consultations."),
          )
          : ListView.builder(
            shrinkWrap: true,
            itemCount: videoAppointments.length,
            itemBuilder: (context, index) {
               final apt = videoAppointments[index];
               final isNow = apt.dateTime.difference(DateTime.now()).inMinutes.abs() < 15;
               
               return Column(
                 children: [
                    _buildConsultationItem(
                        apt.patientName,
                        apt.patientId,
                        DateFormat('hh:mm a, MMM dd').format(apt.dateTime),
                        apt.type,
                        isNow
                    ),
                    Divider(),
                 ],
               );
            }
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

  Widget _buildConsultationItem(
    String name,
    String id,
    String time,
    String purpose,
    bool isNow,
  ) {
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: Colors.purple.withOpacity(0.1),
        child: Text(
          name[0],
          style: const TextStyle(color: Colors.purple, fontWeight: FontWeight.bold),
        ),
      ),
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ID: $id'),
          Text(time, style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          Text(purpose, style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
        ],
      ),
      trailing: isNow
          ? ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Joining video call...')),
                );
              },
              icon: const Icon(Icons.videocam, size: 16),
              label: const Text('Join'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                foregroundColor: Colors.white,
              ),
            )
          : Chip(
              label: Text(
                'Scheduled',
                style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
    );
  }

  void _showAddPatientDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();

    // --- Patient Info Controllers ---
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final phoneController = TextEditingController();
    final dobController = TextEditingController();
    final conditionController = TextEditingController();
    String? selectedGender;
    String? selectedBloodGroup;

    // --- Vitals Controllers ---
    final systolicController = TextEditingController();
    final diastolicController = TextEditingController();
    final heartRateController = TextEditingController();
    final bloodSugarController = TextEditingController();
    final spo2Controller = TextEditingController();
    final cholesterolController = TextEditingController();
    final temperatureController = TextEditingController();
    final weightController = TextEditingController();
    final heightController = TextEditingController();
    final bmiController = TextEditingController();

    // Auto-calculate BMI when weight/height changes
    void _calcBmi() {
      final w = double.tryParse(weightController.text);
      final h = double.tryParse(heightController.text);
      if (w != null && h != null && h > 0) {
        final hm = h / 100.0;
        bmiController.text = (w / (hm * hm)).toStringAsFixed(1);
      }
    }

    weightController.addListener(_calcBmi);
    heightController.addListener(_calcBmi);

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.person_add, color: Colors.blue, size: 22),
              ),
              const SizedBox(width: 12),
              const Text('Add New Patient', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // ── Patient Info Section ─────────────────────────────
                    _buildSectionHeader('Patient Information', Icons.person_outline, Colors.blue),
                    const SizedBox(height: 10),

                    TextFormField(
                      controller: nameController,
                      decoration: _inputDecoration('Full Name', Icons.person_outline),
                      validator: (v) => v!.trim().isEmpty ? 'Full name is required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: _inputDecoration('Email', Icons.email_outlined),
                      validator: (v) => v!.trim().isEmpty ? 'Email is required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: _inputDecoration('Phone Number', Icons.phone_outlined),
                      validator: (v) => v!.trim().isEmpty ? 'Phone is required' : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: dobController,
                      readOnly: true,
                      decoration: _inputDecoration('Date of Birth', Icons.cake_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(1990),
                          firstDate: DateTime(1920),
                          lastDate: DateTime.now(),
                        );
                        if (picked != null) {
                          dobController.text = picked.toIso8601String().split('T')[0];
                        }
                      },
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedGender,
                      decoration: _inputDecoration('Gender', Icons.wc_outlined),
                      items: ['Male', 'Female', 'Other']
                          .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                          .toList(),
                      onChanged: (v) => setDialogState(() => selectedGender = v),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedBloodGroup,
                      decoration: _inputDecoration('Blood Group', Icons.bloodtype_outlined),
                      items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                          .map((bg) => DropdownMenuItem(value: bg, child: Text(bg)))
                          .toList(),
                      onChanged: (v) => setDialogState(() => selectedBloodGroup = v),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: conditionController,
                      decoration: _inputDecoration('Medical Condition', Icons.medical_information_outlined),
                    ),

                    const SizedBox(height: 20),

                    // ── Vitals Section ───────────────────────────────────
                    _buildSectionHeader('Initial Vitals', Icons.monitor_heart_outlined, Colors.red),
                    const SizedBox(height: 10),

                    // Blood Pressure Row
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: systolicController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration('Systolic (mmHg)', Icons.speed_outlined),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: diastolicController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration('Diastolic (mmHg)', Icons.speed_outlined),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    TextFormField(
                      controller: heartRateController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Heart Rate (BPM)', Icons.favorite_outline),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: bloodSugarController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Blood Sugar (mg/dL)', Icons.water_drop_outlined),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: spo2Controller,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('SpO₂ (%)', Icons.air_outlined),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: cholesterolController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Cholesterol (mg/dL)', Icons.science_outlined),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: temperatureController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration('Temperature (°C)', Icons.thermostat_outlined),
                    ),
                    const SizedBox(height: 10),

                    // Weight & Height Row (BMI auto-calc)
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: weightController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration('Weight (kg)', Icons.monitor_weight_outlined),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: heightController,
                            keyboardType: TextInputType.number,
                            decoration: _inputDecoration('Height (cm)', Icons.height_outlined),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: bmiController,
                      readOnly: true,
                      decoration: _inputDecoration('BMI (auto-calculated)', Icons.calculate_outlined)
                          .copyWith(fillColor: Colors.grey.withOpacity(0.05), filled: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.person_add, size: 18),
              label: const Text('Register Patient'),
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    // 1. Register the user
                    final success = await DatabaseHelper.instance.registerUser({
                      'name': nameController.text.trim(),
                      'email': emailController.text.trim(),
                      'phone': phoneController.text.trim(),
                      'role': 'patient',
                      'dateOfBirth': dobController.text.isNotEmpty ? dobController.text : null,
                      'gender': selectedGender,
                      'bloodGroup': selectedBloodGroup,
                      'medicalCondition': conditionController.text.isNotEmpty ? conditionController.text.trim() : null,
                    }, 'password123');

                    if (success && context.mounted) {
                      // 2. Get the newly created user ID to save vitals
                      final patients = await DatabaseHelper.instance.getAllPatients();
                      final newPatient = patients.isNotEmpty ? patients.last : null;

                      // 3. Save vitals if any vital field is filled
                      final hasVitals = systolicController.text.isNotEmpty ||
                          heartRateController.text.isNotEmpty ||
                          bloodSugarController.text.isNotEmpty;

                      if (newPatient != null && hasVitals) {
                        final vital = Vital(
                          userId: newPatient.id,
                          systolic: double.tryParse(systolicController.text) ?? 0.0,
                          diastolic: double.tryParse(diastolicController.text) ?? 0.0,
                          heartRate: double.tryParse(heartRateController.text) ?? 0.0,
                          bloodSugar: double.tryParse(bloodSugarController.text) ?? 0.0,
                          spo2: double.tryParse(spo2Controller.text) ?? 0.0,
                          cholesterol: double.tryParse(cholesterolController.text) ?? 0.0,
                          temperature: double.tryParse(temperatureController.text) ?? 0.0,
                          weight: double.tryParse(weightController.text) ?? 0.0,
                          height: double.tryParse(heightController.text) ?? 0.0,
                          bmi: double.tryParse(bmiController.text) ?? 0.0,
                          timestamp: DateTime.now(),
                        );
                        await DatabaseHelper.instance.addVital(vital);
                      }

                      await _refreshData();
                      if (context.mounted) Navigator.pop(context);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('✅ Patient registered successfully!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } else if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('❌ Error: Could not register patient.'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                      );
                    }
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // Helper: section header widget
  Widget _buildSectionHeader(String title, IconData icon, Color color) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Divider(color: color.withOpacity(0.3))),
      ],
    );
  }

  // Helper: consistent InputDecoration
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(10))),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }

  // ── Update Vitals Dialog ─────────────────────────────────────────────────
  void _showUpdateVitalsDialog(BuildContext context, String patientId, String patientName) {
    final formKey = GlobalKey<FormState>();
    final systolicController = TextEditingController();
    final diastolicController = TextEditingController();
    final heartRateController = TextEditingController();
    final bloodSugarController = TextEditingController();
    final spo2Controller = TextEditingController();
    final cholesterolController = TextEditingController();
    final temperatureController = TextEditingController();
    final weightController = TextEditingController();
    final heightController = TextEditingController();
    final bmiController = TextEditingController();

    void _calcBmi() {
      final w = double.tryParse(weightController.text);
      final h = double.tryParse(heightController.text);
      if (w != null && h != null && h > 0) {
        final hm = h / 100.0;
        bmiController.text = (w / (hm * hm)).toStringAsFixed(1);
      }
    }

    weightController.addListener(_calcBmi);
    heightController.addListener(_calcBmi);

    // Pre-fill with latest vitals
    DatabaseHelper.instance.getLatestVitals(patientId).then((latest) {
      if (latest != null) {
        systolicController.text = latest.systolic > 0 ? latest.systolic.toStringAsFixed(0) : '';
        diastolicController.text = latest.diastolic > 0 ? latest.diastolic.toStringAsFixed(0) : '';
        heartRateController.text = latest.heartRate > 0 ? latest.heartRate.toStringAsFixed(0) : '';
        bloodSugarController.text = latest.bloodSugar > 0 ? latest.bloodSugar.toStringAsFixed(0) : '';
        spo2Controller.text = latest.spo2 > 0 ? latest.spo2.toStringAsFixed(0) : '';
        cholesterolController.text = latest.cholesterol > 0 ? latest.cholesterol.toStringAsFixed(0) : '';
        temperatureController.text = latest.temperature > 0 ? latest.temperature.toStringAsFixed(1) : '';
        weightController.text = latest.weight > 0 ? latest.weight.toStringAsFixed(1) : '';
        heightController.text = latest.height > 0 ? latest.height.toStringAsFixed(0) : '';
        bmiController.text = latest.bmi > 0 ? latest.bmi.toStringAsFixed(1) : '';
      }
    });

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.monitor_heart, color: Colors.red, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Update Vitals', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                  Text(patientName, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // BP Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: systolicController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('Systolic (mmHg)', Icons.speed_outlined),
                          validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: diastolicController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('Diastolic (mmHg)', Icons.speed_outlined),
                          validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: heartRateController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Heart Rate (BPM)', Icons.favorite_outline),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bloodSugarController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Blood Sugar (mg/dL)', Icons.water_drop_outlined),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: spo2Controller,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('SpO₂ (%)', Icons.air_outlined),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: cholesterolController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Cholesterol (mg/dL)', Icons.science_outlined),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: temperatureController,
                    keyboardType: TextInputType.number,
                    decoration: _inputDecoration('Temperature (°C)', Icons.thermostat_outlined),
                    validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: weightController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('Weight (kg)', Icons.monitor_weight_outlined),
                          validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: heightController,
                          keyboardType: TextInputType.number,
                          decoration: _inputDecoration('Height (cm)', Icons.height_outlined),
                          validator: (v) => v!.trim().isEmpty ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: bmiController,
                    readOnly: true,
                    decoration: _inputDecoration('BMI (auto-calculated)', Icons.calculate_outlined)
                        .copyWith(fillColor: Colors.grey.withOpacity(0.05), filled: true),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton.icon(
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Save Vitals'),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (formKey.currentState!.validate()) {
                final vital = Vital(
                  userId: patientId,
                  systolic: double.tryParse(systolicController.text) ?? 0.0,
                  diastolic: double.tryParse(diastolicController.text) ?? 0.0,
                  heartRate: double.tryParse(heartRateController.text) ?? 0.0,
                  bloodSugar: double.tryParse(bloodSugarController.text) ?? 0.0,
                  spo2: double.tryParse(spo2Controller.text) ?? 0.0,
                  cholesterol: double.tryParse(cholesterolController.text) ?? 0.0,
                  temperature: double.tryParse(temperatureController.text) ?? 0.0,
                  weight: double.tryParse(weightController.text) ?? 0.0,
                  height: double.tryParse(heightController.text) ?? 0.0,
                  bmi: double.tryParse(bmiController.text) ?? 0.0,
                  timestamp: DateTime.now(),
                );

                final success = await DatabaseHelper.instance.addVital(vital);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? '✅ Vitals updated successfully!' : '❌ Failed to save vitals'),
                      backgroundColor: success ? Colors.green : Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ],
      ),
    );
  }

  void _showPrescribeDialog(BuildContext context) {
    String? selectedPatientId;
    final medicineController = TextEditingController();
    final dosageController = TextEditingController();
    final frequencyController = TextEditingController();
    final durationController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => FutureBuilder<List<User>>(
          future: DatabaseHelper.instance.getAllPatients(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final patients = snapshot.data!;

            return AlertDialog(
              title: const Text('Create Prescription'),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        value: selectedPatientId,
                        decoration: const InputDecoration(labelText: 'Select Patient'),
                        items: patients.map((p) => DropdownMenuItem(
                          value: p.id,
                          child: Text(p.name),
                        )).toList(),
                        onChanged: (v) => setDialogState(() => selectedPatientId = v),
                        validator: (v) => v == null ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: medicineController,
                        decoration: const InputDecoration(labelText: 'Medication Name'),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: dosageController,
                        decoration: const InputDecoration(labelText: 'Dosage (e.g. 500mg)'),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: frequencyController,
                        decoration: const InputDecoration(labelText: 'Frequency (e.g. 2x Daily)'),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      TextFormField(
                        controller: durationController,
                        decoration: const InputDecoration(labelText: 'Duration (e.g. 5 Days)'),
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate() && selectedPatientId != null) {
                      final doctorId = Provider.of<AuthService>(context, listen: false).currentUser?.id ?? 'D001';
                      final success = await DatabaseHelper.instance.addPrescription({
                        'doctor_id': doctorId,
                        'patient_id': selectedPatientId,
                        'medication': medicineController.text,
                        'dosage': dosageController.text,
                        'frequency': frequencyController.text,
                        'duration': durationController.text,
                      });
                      
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(success ? 'Prescription Saved Successfully' : 'Error saving prescription')),
                        );
                      }
                    }
                  },
                  child: const Text('Save Prescription'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildMessages(LanguageService lang) {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser == null) return const Center(child: Text('Not logged in'));

    return Column(
      children: [
        AppBar(
          title: Text(lang.t('messages')),
          automaticallyImplyLeading: false,
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: DatabaseHelper.instance.getChatThreads(auth.currentUser!.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text(lang.t('noMessages') ?? 'No messages yet'),
                    ],
                  ),
                );
              }

              final threads = snapshot.data!;
              return ListView.separated(
                itemCount: threads.length,
                separatorBuilder: (context, index) => const Divider(indent: 70),
                itemBuilder: (context, index) {
                  final thread = threads[index];
                  final User otherUser = thread['user'];
                  final Message? lastMsg = thread['lastMessage'];

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue[100],
                      child: Text(otherUser.name[0]),
                    ),
                    title: Text(otherUser.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                      lastMsg?.content ?? '...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (lastMsg != null)
                          Text(
                            DateFormat('hh:mm a').format(lastMsg.timestamp),
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        if (lastMsg != null && !lastMsg.isRead && lastMsg.receiverId == auth.currentUser!.id)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
                          ),
                      ],
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChatScreen(
                            otherUserId: otherUser.id,
                            otherUserName: otherUser.name,
                          ),
                        ),
                      );
                      setState(() {}); // Refresh list on return
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPatients(LanguageService lang) {
    return const PatientListScreen();
  }

  Widget _buildSchedule(LanguageService lang) {
    return AppointmentsScreen(initialTabIndex: _scheduleTabIndex);
  }

  Widget _buildSettings(LanguageService lang) {
    return const SettingsScreen();
  }
}
