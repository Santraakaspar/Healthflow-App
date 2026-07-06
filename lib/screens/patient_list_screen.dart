import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../services/patient_data_service.dart';
import 'chat_screen.dart';

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  String _searchQuery = '';

  List<Map<String, dynamic>> _patients = [];
  bool _isLoading = true;
  final PatientDataService _patientService = PatientDataService();

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    final patients = await _patientService.loadPatients();
    if (mounted) {
      setState(() {
        _patients = patients;
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredPatients {
    return _patients.where((patient) {
      final matchesSearch = patient['name']
              .toString()
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          patient['id'].toString().toLowerCase().contains(_searchQuery.toLowerCase());

      final matchesFilter = _selectedFilter == 'All' ||
          (_selectedFilter == 'High Risk' && patient['risk'] == 'high') ||
          (_selectedFilter == 'Normal' && patient['risk'] == 'normal') ||
          (_selectedFilter == 'Borderline' && patient['risk'] == 'borderline');

      return matchesSearch && matchesFilter;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final languageService = Provider.of<LanguageService>(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(languageService.t('patients'))),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar.large(
            title: Text(languageService.t('patients')),
            actions: [
              IconButton(
                icon: const Icon(Icons.person_add),
                onPressed: () {
                  _showAddPatientDialog(languageService);
                },
              ),
            ],
          ),

          // Search and Filter
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Search Bar
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: languageService.t('searchHint'),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                setState(() {
                                  _searchController.clear();
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      fillColor: Theme.of(context).cardColor,
                    ),
                    onChanged: (value) {
                      setState(() => _searchQuery = value);
                    },
                  ),

                  const SizedBox(height: 16),

                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('All', languageService.t('all_filter'), Icons.people),
                        const SizedBox(width: 8),
                        _buildFilterChip('High Risk', languageService.t('highRisk'), Icons.warning, Colors.red),
                        const SizedBox(width: 8),
                        _buildFilterChip('Borderline', languageService.t('borderline'), Icons.info, Colors.orange),
                        const SizedBox(width: 8),
                        _buildFilterChip('Normal', languageService.t('normal_filter'), Icons.check_circle, Colors.green),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Results Count
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${_filteredPatients.length} ${languageService.t('patientsFound')}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Patient List
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final patient = _filteredPatients[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildPatientCard(patient, languageService),
                  );
                },
                childCount: _filteredPatients.length,
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String id, String label, IconData icon, [Color? color]) {
    final isSelected = _selectedFilter == id;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isSelected
                ? Colors.white
                : color ?? Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _selectedFilter = id);
      },
      selectedColor: color ?? Theme.of(context).colorScheme.primary,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Theme.of(context).colorScheme.onSurface,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> patient, LanguageService lang) {
    Color riskColor = patient['risk'] == 'high'
        ? Colors.red
        : patient['risk'] == 'borderline'
            ? Colors.orange
            : Colors.green;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () => _showPatientDetails(patient, lang),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  // Avatar
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.blue.withOpacity(0.1),
                        child: Text(
                          patient['name'][0],
                          style: const TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                            fontSize: 24,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: riskColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Theme.of(context).cardColor, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(width: 16),

                  // Patient Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          patient['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${patient['id']} • ${patient['age']} yrs • ${patient['gender']}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.bloodtype, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              patient['bloodGroup'],
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Icon(Icons.access_time, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Text(
                              patient['lastVisit'],
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Risk Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: riskColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      patient['risk'] == 'high'
                          ? 'High Risk'
                          : patient['risk'] == 'borderline'
                              ? lang.t('borderline')
                              : lang.t('normal'),
                      style: TextStyle(
                        color: riskColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Condition
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.medical_services, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Text(
                      patient['condition'],
                      style: const TextStyle(fontSize: 13),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => _showPatientDetails(patient, lang),
                      child: const Text('View Details'),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Quick Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.phone, size: 16),
                      label: const Text('Call'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatScreen(
                              otherUserId: patient['id'],
                              otherUserName: patient['name'],
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.chat, size: 16),
                      label: Text(lang.t('chat')),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {},
                      icon: const Icon(Icons.medication, size: 16),
                      label: const Text('Rx'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPatientDetails(Map<String, dynamic> patient, LanguageService lang) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Patient Header
                Row(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor: Colors.blue.withOpacity(0.1),
                      child: Text(
                        patient['name'][0],
                        style: const TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 32,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            patient['name'],
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            patient['id'],
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Basic Info
                _buildInfoSection(
                  'Basic Information',
                  [
                    _buildInfoRow(Icons.cake, 'Age', '${patient['age']} years'),
                    _buildInfoRow(Icons.person, 'Gender', patient['gender']),
                    _buildInfoRow(Icons.bloodtype, 'Blood Group', patient['bloodGroup']),
                    _buildInfoRow(Icons.phone, 'Phone', patient['phone']),
                  ],
                ),

                const SizedBox(height: 24),

                // Vitals
                _buildInfoSection(
                  lang.t('vitals_label'),
                  [
                    _buildInfoRow(
                      Icons.favorite,
                      lang.t('bloodPressure'),
                      '${patient['vitals']['bp']} mmHg',
                    ),
                    _buildInfoRow(
                      Icons.water_drop,
                      lang.t('sugar'),
                      '${patient['vitals']['sugar']} mg/dL',
                    ),
                    _buildInfoRow(
                      Icons.monitor_heart,
                      lang.t('heartRate'),
                      '${patient['vitals']['heartRate']} ${lang.t('bpm')}',
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // Medical Condition
                _buildInfoSection(
                  'Medical Condition',
                  [
                    _buildInfoRow(
                      Icons.medical_services,
                      'Primary Condition',
                      patient['condition'],
                    ),
                    _buildInfoRow(
                      Icons.warning,
                      'Risk Level',
                      patient['risk'] == 'high'
                          ? 'High Risk'
                          : patient['risk'] == 'borderline'
                              ? 'Borderline'
                              : 'Normal',
                    ),
                    _buildInfoRow(
                      Icons.access_time,
                      'Last Visit',
                      patient['lastVisit'],
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.close),
                        label: Text(lang.t('close')),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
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
                          Navigator.pop(context); // Close details modal first
                          _showEditPatientDialog(patient, lang);
                        },
                        icon: const Icon(Icons.edit),
                        label: Text(lang.t('edit')),
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  void _showEditPatientDialog(Map<String, dynamic> patient, LanguageService lang) {
    final nameController = TextEditingController(text: patient['name']);
    final ageController = TextEditingController(text: patient['age'].toString());
    final phoneController = TextEditingController(text: patient['phone']);
    final conditionController = TextEditingController(text: patient['condition']);
    final genderController = TextEditingController(text: patient['gender']);
    final bloodGroupController = TextEditingController(text: patient['bloodGroup']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${lang.t('edit')} ${patient['name']}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(labelText: lang.t('fullName')),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: ageController,
                      decoration: InputDecoration(labelText: lang.t('age')),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: genderController,
                      decoration: InputDecoration(labelText: lang.t('gender')),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: phoneController,
                      decoration: InputDecoration(labelText: lang.t('phone')),
                      keyboardType: TextInputType.phone,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: bloodGroupController,
                      decoration: InputDecoration(labelText: lang.t('bloodGroup') ?? 'Blood Group'),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: conditionController,
                decoration: InputDecoration(labelText: lang.t('condition') ?? 'Condition'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('cancel')),
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                final index = _patients.indexWhere((p) => p['id'] == patient['id']);
                if (index != -1) {
                  _patients[index] = {
                    ..._patients[index],
                    'name': nameController.text,
                    'age': int.tryParse(ageController.text) ?? patient['age'],
                    'phone': phoneController.text,
                    'condition': conditionController.text,
                    'gender': genderController.text,
                    'bloodGroup': bloodGroupController.text,
                  };
                }
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Patient updated successfully')),
              );
            },
            child: Text(lang.t('save')),
          ),
        ],
      ),
    );
  }

  void _showAddPatientDialog(LanguageService lang) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(lang.t('addNewPatient')),
        content: Text(lang.t('comingSoon')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(lang.t('close')),
          ),
        ],
      ),
    );
  }
}
