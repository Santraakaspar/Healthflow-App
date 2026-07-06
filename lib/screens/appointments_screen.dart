import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../services/auth_service.dart';
import '../services/appointment_service.dart';
import '../models/appointment_model.dart';
import '../models/user_model.dart';
import '../services/database_helper.dart';
import 'package:intl/intl.dart';

class AppointmentsScreen extends StatefulWidget {
  final int initialTabIndex;
  const AppointmentsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _selectedDate = DateTime.now();
  String _selectedTimeSlot = '';
  String _selectedType = 'Video Call';
  List<User> _doctors = [];
  bool _loadingDoctors = true;

  final List<String> _timeSlots = [
    '09:00 AM',
    '09:30 AM',
    '10:00 AM',
    '10:30 AM',
    '11:00 AM',
    '11:30 AM',
    '02:00 PM',
    '02:30 PM',
    '03:00 PM',
    '03:30 PM',
    '04:00 PM',
    '04:30 PM',
  ];

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthService>(context, listen: false);
    final isDoctor = auth.currentUser?.role == 'doctor';
    
    // Initialize tab controller based on role
    _tabController = TabController(
        length: isDoctor ? 4 : 3, 
        vsync: this,
        initialIndex: widget.initialTabIndex,
    );
    
    // Fetch appointments when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDoctors();
      final auth = Provider.of<AuthService>(context, listen: false);
      if (auth.currentUser != null) {
        Provider.of<AppointmentService>(context, listen: false)
            .fetchAppointments(auth.currentUser!.id, auth.currentUser!.role);
      }
    });
  }

  Future<void> _loadDoctors() async {
    final docs = await DatabaseHelper.instance.getAllDoctors();
    if (mounted) {
      setState(() {
        _doctors = docs;
        _loadingDoctors = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Provider.of<LanguageService>(context);
    final authService = Provider.of<AuthService>(context);
    final appointmentService = Provider.of<AppointmentService>(context);
    
    final isDoctor = authService.currentUser?.role == 'doctor';

    // Adjust tabs based on role
    // Note: Mutating controller length is not recommended dynamically.
    // Better to create a new controller if length changes.
    // simpler approach: Just keep 3 tabs but make the 3rd one different for doctor.
    
    final tabs = isDoctor 
        ? [
            Tab(text: languageService.t('today') ?? 'Today'), 
            Tab(text: languageService.t('requests')), 
            Tab(text: languageService.t('upcoming')),
            Tab(text: languageService.t('past')),
          ]
        : [
            Tab(text: languageService.t('upcoming')),
            Tab(text: languageService.t('past')),
            Tab(text: languageService.t('bookAppointment')),
          ];

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            title: Text(isDoctor 
              ? languageService.t('schedule') ?? 'My Schedule' 
              : languageService.t('appointments')
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () {
                   if (authService.currentUser != null) {
                      appointmentService.fetchAppointments(
                          authService.currentUser!.id, 
                          authService.currentUser!.role
                      );
                   }
                },
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: tabs,
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: isDoctor 
            ? [
                _buildDoctorTodayTab(languageService, appointmentService, authService),
                _buildPendingTab(languageService, appointmentService, authService),
                _buildUpcomingTab(languageService, appointmentService, authService, isDoctor: true),
                _buildPastTab(languageService, appointmentService, authService, isDoctor: true),
              ]
            : [
                _buildUpcomingTab(languageService, appointmentService, authService, isDoctor: false),
                _buildPastTab(languageService, appointmentService, authService, isDoctor: false),
                _buildBookingTab(languageService, authService),
              ],
        ),
      ),
    );
  }

  Widget _buildDoctorTodayTab(LanguageService lang, AppointmentService aptService, AuthService auth) {
    // Filter for today's appointments
    final today = DateTime.now();
    final todayAppointments = aptService.appointments.where((apt) {
      return apt.dateTime.year == today.year && 
             apt.dateTime.month == today.month && 
             apt.dateTime.day == today.day &&
             apt.status != 'cancelled';
    }).toList()..sort((a,b) => a.dateTime.compareTo(b.dateTime));

    if (todayAppointments.isEmpty) {
        return Center(child: Text(lang.t('noAppointmentsToday') ?? 'No appointments for today'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: todayAppointments.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildAppointmentCard(todayAppointments[index], lang, isUpcoming: true, isDoctor: true),
        );
      },
    );
  }

  Widget _buildPendingTab(LanguageService lang, AppointmentService aptService, AuthService auth) {
    final appointments = aptService.getPendingAppointments(auth.currentUser!.id);
    
    if (appointments.isEmpty) {
        return Center(child: Text('No pending requests'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildAppointmentCard(appointments[index], lang, isUpcoming: true, isDoctor: true),
        );
      },
    );
  }
  
  Widget _buildUpcomingTab(LanguageService lang, AppointmentService aptService, AuthService auth, {required bool isDoctor}) {
    final appointments = aptService.getUpcomingAppointments(auth.currentUser!.id, auth.currentUser!.role);
    
    if (appointments.isEmpty) {
        return Center(child: Text(lang.t('noAppointments') ?? 'No upcoming appointments'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildAppointmentCard(appointments[index], lang, isUpcoming: true, isDoctor: isDoctor),
        );
      },
    );
  }

  Widget _buildPastTab(LanguageService lang, AppointmentService aptService, AuthService auth, {required bool isDoctor}) {
    final appointments = aptService.getPastAppointments(auth.currentUser!.id, auth.currentUser!.role);
    
    if (appointments.isEmpty) {
        return Center(child: Text(lang.t('noAppointments') ?? 'No past appointments'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: appointments.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildAppointmentCard(appointments[index], lang, isUpcoming: false, isDoctor: isDoctor),
        );
      },
    );
  }

  Widget _buildAppointmentCard(
    Appointment appointment,
    LanguageService lang, {
    required bool isUpcoming,
    required bool isDoctor,
  }) {
    Color statusColor;
    String statusText;

    switch (appointment.status) {
      case 'confirmed':
        statusColor = Colors.green;
        statusText = lang.t('confirmed');
        break;
      case 'pending':
        statusColor = Colors.orange;
        statusText = lang.t('pending');
        break;
      case 'completed':
        statusColor = Colors.blue;
        statusText = lang.t('completed');
        break;
      default:
        statusColor = Colors.grey;
        statusText = appointment.status;
    }

    final displayDate = DateFormat('MMM dd, yyyy').format(appointment.dateTime);
    final displayTime = DateFormat('hh:mm a').format(appointment.dateTime);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.blue.withOpacity(0.1),
                  child: Icon(isDoctor ? Icons.person : Icons.medical_services, color: Colors.blue, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isDoctor ? appointment.patientName : appointment.doctorName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isDoctor 
                          ? '${lang.t('id_label')}: ${appointment.patientId}' 
                          : (lang.t(appointment.doctorSpecialization) ?? appointment.doctorSpecialization),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.calendar_today, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 8),
                        Text(
                          displayDate,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.access_time, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 8),
                        Text(
                          displayTime,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(isDoctor ? Icons.info_outline : Icons.medical_services, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(
                  appointment.type == 'Video Call' ? (lang.t('videoCall') ?? 'Video Call') : 
                  appointment.type == 'In-Person' ? (lang.t('inPerson') ?? 'In-Person') : appointment.type,
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 14),
                ),
              ],
            ),
            if (isUpcoming && appointment.status != 'cancelled') ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  if (isDoctor && appointment.status == 'pending') ...[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          _showConfirmDialog(context, appointment.id, lang);
                        },
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: Text(lang.t('confirm') ?? 'Confirm'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _showCancelDialog(context, appointment.id, lang);
                        },
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: Text(lang.t('cancel') ?? 'Cancel'),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          if (isDoctor) {
                              // Cancel appointment
                              _showCancelDialog(context, appointment.id, lang);
                          } else {
                              _showRescheduleDialog(lang, appointment.id);
                          }
                        },
                        icon: Icon(isDoctor ? Icons.cancel_outlined : Icons.edit_calendar, size: 18),
                        label: Text(isDoctor ? (lang.t('cancel') ?? 'Cancel') : (lang.t('reschedule') ?? 'Reschedule')),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                            if (isDoctor) {
                                _showCompleteDialog(context, appointment.id, lang);
                            } else {
                                // Join video call
                            }
                        },
                        icon: Icon(isDoctor ? Icons.check_circle : Icons.video_call, size: 18),
                        label: Text(isDoctor ? (lang.t('complete') ?? 'Complete') : (lang.t('join') ?? 'Join')),
                        style: FilledButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showCancelDialog(BuildContext context, String aptId, LanguageService lang) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
            title: Text(lang.t('cancelAppointment')),
            content: Text(lang.t('cancelAppointmentConfirm')),
            actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(lang.t('no'))),
                FilledButton(
                    onPressed: () {
                         Provider.of<AppointmentService>(context, listen: false).cancelAppointment(aptId);
                         Navigator.pop(ctx);
                    }, 
                    child: Text(lang.t('yes'))
                )
            ],
        )
      );
  }

  void _showConfirmDialog(BuildContext context, String aptId, LanguageService lang) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
            title: const Text('Confirm Appointment'),
            content: const Text('Are you sure you want to confirm this appointment? This will make it visible to the patient.'),
            actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(lang.t('cancel'))),
                FilledButton(
                    onPressed: () {
                         Provider.of<AppointmentService>(context, listen: false).confirmAppointment(aptId);
                         Navigator.pop(ctx);
                    }, 
                    child: const Text('Confirm')
                )
            ],
        )
      );
  }
  
  void _showCompleteDialog(BuildContext context, String aptId, LanguageService lang) {
      final noteController = TextEditingController();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
            title: Text(lang.t('completeAppointment')),
            content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                    Text(lang.t('addConsultationNotes')),
                    TextField(controller: noteController, maxLines: 3),
                ]
            ),
            actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: Text(lang.t('cancel'))),
                FilledButton(
                    onPressed: () {
                         Provider.of<AppointmentService>(context, listen: false).completeAppointment(aptId, noteController.text);
                         Navigator.pop(ctx);
                    }, 
                    child: Text(lang.t('complete'))
                )
            ],
        )
      );
  }

  Widget _buildBookingTab(LanguageService lang, AuthService auth) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Select Doctor
          Text(
            lang.t('selectDoctor'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          if (_loadingDoctors)
             const Center(child: CircularProgressIndicator())
          else if (_doctors.isEmpty)
             const Text('No doctors found.')
          else
             ..._doctors.map((doc) => Padding(
               padding: const EdgeInsets.only(bottom: 12),
               child: _buildDoctorSelectionCard(doc, '₹500', auth, lang),
             )),

          const SizedBox(height: 24),

          // Select Date
          Text(
            lang.t('selectDate'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          _buildCalendarWidget(lang),

          const SizedBox(height: 24),

          // Select Time
          Text(
            lang.t('selectTimeSlot'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          _buildTimeSlotGrid(),

          const SizedBox(height: 24),

          // Appointment Type
          Text(
            lang.t('appointmentType'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedType = 'Video Call'),
                  child: _buildTypeCard(Icons.video_call, lang.t('videoCall'), _selectedType == 'Video Call'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedType = 'In-Person'),
                  child: _buildTypeCard(Icons.local_hospital, lang.t('inPerson'), _selectedType == 'In-Person'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Book Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              onPressed: _selectedTimeSlot.isEmpty
                  ? null
                  : () {
                      _showBookingConfirmation(lang, auth);
                    },
              style: FilledButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                lang.t('confirmAppointment'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // Helper widget to build doctor selection card that updates a local state for selected doctor
  // For simplicity, we just select the last one clicked or default to hardcoded for now
  String _selectedDoctorId = ''; 
  String _selectedDoctorName = '';
  String _selectedDoctorSpec = '';
  
  Widget _buildDoctorSelectionCard(User doctor, String fee, AuthService auth, LanguageService lang) {
    final isSelected = _selectedDoctorId == doctor.id;
    
    return Card(
      elevation: 1,
      color: isSelected ? Colors.blue.withOpacity(0.1) : null,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: isSelected ? BorderSide(color: Colors.blue) : BorderSide.none,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.blue.withOpacity(0.1),
          child: const Icon(Icons.person, color: Colors.blue),
        ),
        title: Text(doctor.name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(doctor.specialization ?? 'General'),
            Text(doctor.hospital ?? 'General Hospital', style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              fee,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.green,
              ),
            ),
            Text(lang.t('consultation'), style: const TextStyle(fontSize: 10)),
          ],
        ),
        onTap: () {
            setState(() {
                _selectedDoctorName = doctor.name;
                _selectedDoctorSpec = doctor.specialization ?? '';
                _selectedDoctorId = doctor.id;
            });
        },
      ),
    );
  }

  Widget _buildCalendarWidget(LanguageService lang) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () {
                    setState(() {
                      _selectedDate = DateTime(
                        _selectedDate.year,
                        _selectedDate.month - 1,
                      );
                    });
                  },
                ),
                Text(
                   DateFormat.yMMMM(lang.currentLanguage).format(_selectedDate),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () {
                    setState(() {
                      _selectedDate = DateTime(
                        _selectedDate.year,
                        _selectedDate.month + 1,
                      );
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: 35,
              itemBuilder: (context, index) {
                final day = index + 1;
                final isSelected = day == _selectedDate.day;
                // Basic day generation login
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedDate = DateTime(
                        _selectedDate.year,
                        _selectedDate.month,
                        day,
                      );
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Center(
                      child: Text(
                        '$day',
                        style: TextStyle(
                          color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeSlotGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.5,
      ),
      itemCount: _timeSlots.length,
      itemBuilder: (context, index) {
        final slot = _timeSlots[index];
        final isSelected = slot == _selectedTimeSlot;
        return InkWell(
          onTap: () {
            setState(() => _selectedTimeSlot = slot);
          },
          child: Container(
            decoration: BoxDecoration(
              color: isSelected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: Center(
              child: Text(
                slot,
                style: TextStyle(
                  color: isSelected ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTypeCard(IconData icon, String label, bool isSelected) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isSelected
            ? Theme.of(context).colorScheme.primaryContainer
            : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: isSelected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant,
            size: 32,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  void _showRescheduleDialog(LanguageService lang, String aptId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.t('rescheduleAppointment')),
        content: Text(lang.t('rescheduleConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              // Create a quick reschedule logic or UI
              // For simplicity, just bump it by 1 day for now or fail
              // In real app, show date picker
              final success = await Provider.of<AppointmentService>(context, listen: false)
                .rescheduleAppointment(aptId, DateTime.now().add(const Duration(days: 1)));
              
              Navigator.pop(context);
              if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.t('rescheduledForTomorrow'))));
              }
            },
            child: Text(lang.t('reschedulePlusOneDay')),
          ),
        ],
      ),
    );
  }

  void _showBookingConfirmation(LanguageService lang, AuthService auth) {
    if (_selectedDoctorName.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(lang.t('pleaseSelectDoctor'))));
        return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.green, size: 28),
            const SizedBox(width: 12),
            Text(lang.t('confirmBooking')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${lang.t('doctor')}: $_selectedDoctorName'),
            Text('${lang.t('date')}: ${DateFormat('dd/MM/yyyy').format(_selectedDate)}'),
            const SizedBox(height: 8),
            Text('${lang.t('time')}: $_selectedTimeSlot'),
            const SizedBox(height: 8),
            Text('${lang.t('type')}: $_selectedType'),
            const SizedBox(height: 8),
            Text('${lang.t('fee')}: ₹500'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel')),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(context);
              
              // Parse time slot to get DateTime
              // "10:00 AM" -> Duration
              // This is rough parsing
              final timeParts = _selectedTimeSlot.split(' ');
              final hm = timeParts[0].split(':');
              int hour = int.parse(hm[0]);
              int minute = int.parse(hm[1]);
              if (timeParts[1] == 'PM' && hour != 12) hour += 12;
              if (timeParts[1] == 'AM' && hour == 12) hour = 0;
              
              final aptDateTime = DateTime(
                  _selectedDate.year, _selectedDate.month, _selectedDate.day,
                  hour, minute
              );

              final success = await Provider.of<AppointmentService>(context, listen: false).bookAppointment(
                  patientId: auth.currentUser!.id,
                  patientName: auth.currentUser!.name,
                  doctorId: _selectedDoctorId,
                  doctorName: _selectedDoctorName,
                  doctorSpecialization: _selectedDoctorSpec,
                  dateTime: aptDateTime,
                  type: _selectedType,
              );

              if (success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(lang.t('apptBooked')),
                      backgroundColor: Colors.green,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  setState(() {
                    _tabController.index = 0;
                    _selectedTimeSlot = '';
                  });
              } else {
                   ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(lang.t('bookingFailed'))),
                  );
              }
            },
            child: Text(lang.t('confirm')),
          ),
        ],
      ),
    );
  }
}
