import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/language_service.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../models/vital_model.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class MedicalRecordsScreen extends StatefulWidget {
  const MedicalRecordsScreen({super.key});

  @override
  State<MedicalRecordsScreen> createState() => _MedicalRecordsScreenState();
}

class _MedicalRecordsScreenState extends State<MedicalRecordsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<Map<String, dynamic>> _timeline = [];
  List<Map<String, dynamic>> _prescriptions = [];
  List<Map<String, dynamic>> _labReports = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.currentUser == null) return;

    try {
      final userId = auth.currentUser!.id;
      final db = DatabaseHelper.instance;

      // 1. Fetch Vitals
      final vitals = await db.getVitals(userId);
      
      // 2. Fetch Prescriptions
      final rawPrescriptions = await db.getPrescriptions(userId);

      // 3. Format Vitals into Timeline items
      final List<Map<String, dynamic>> timelineItems = [];
      final List<Map<String, dynamic>> labReportItems = [];

      for (var v in vitals) {
        final dateStr = DateFormat('MMM d, y').format(v.timestamp);
        
        // Add to Timeline as "General Checkup"
        timelineItems.add({
          'date': dateStr,
          'type': 'consultation',
          'title': 'generalCheckup',
          'doctor': 'Dr. HealthFlow', // Default since vitals don't store doctor
          'notes': 'Recorded via Dashboard',
          'vitals': {
            'bp': '${v.systolic.toInt()}/${v.diastolic.toInt()}',
            'sugar': '${v.bloodSugar.toInt()}',
            'heartRate': '${v.heartRate.toInt()}',
          },
        });

        // Add to Lab Reports as "Vitals Report" or "Blood Test Results"
        labReportItems.add({
          'date': dateStr,
          'title': 'vitals_label',
          'lab': 'HealthFlow Integrated Lab',
          'status': 'completed',
          'tests': [
            {'name': 'bloodSugar', 'value': '${v.bloodSugar.toInt()} mg/dL', 'range': '70-140', 'status': (v.bloodSugar > 140) ? 'high' : 'normal'},
            {'name': 'totalCholesterol', 'value': '${v.cholesterol.toInt()} mg/dL', 'range': '<200', 'status': (v.cholesterol > 200) ? 'high' : 'normal'},
            {'name': 'heartRate', 'value': '${v.heartRate.toInt()} bpm', 'range': '60-100', 'status': (v.heartRate > 100 || v.heartRate < 60) ? 'abnormal' : 'normal'},
          ],
        });
      }

      // 4. Format Prescriptions
      final formattedPrescriptions = rawPrescriptions.map((p) {
        return {
          'date': DateFormat('MMM d, y').format(DateTime.parse(p['timestamp'])),
          'doctor': 'Doctor', // Could potentially join with users table but keeping it simple
          'medications': [
            {
              'name': p['medication'],
              'dosage': p['dosage'],
              'frequency': p['frequency'],
              'duration': p['duration'],
              'active': true,
            }
          ],
        };
      }).toList();

      // Add prescriptions to timeline too
      for (var p in formattedPrescriptions) {
          timelineItems.add({
            'date': p['date'],
            'type': 'prescription',
            'title': 'newPrescription',
            'doctor': p['doctor'],
            'medications': p['medications'],
          });
      }

      // Sort timeline by date
      timelineItems.sort((a, b) {
          final dateA = DateFormat('MMM d, y').parse(a['date']);
          final dateB = DateFormat('MMM d, y').parse(b['date']);
          return dateB.compareTo(dateA);
      });

      if (mounted) {
        setState(() {
          _timeline = timelineItems;
          _labReports = labReportItems;
          _prescriptions = formattedPrescriptions;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading medical records: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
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

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar.large(
            title: Text(languageService.t('records')),
            actions: [
              IconButton(
                icon: const Icon(Icons.download),
                onPressed: () {
                  _generatePdf(context, languageService);
                },
              ),
            ],
            bottom: TabBar(
              controller: _tabController,
              tabs: [
                Tab(text: languageService.t('timeline')),
                Tab(text: languageService.t('prescriptions')),
                Tab(text: languageService.t('labReports')),
              ],
            ),
          ),
        ],
        body: _isLoading 
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTimelineTab(languageService),
                _buildPrescriptionsTab(languageService),
                _buildLabReportsTab(languageService),
              ],
            ),
      ),
    );
  }

  Future<void> _generatePdf(BuildContext context, LanguageService lang) async {
    final pdf = pw.Document();
    
    // Load appropriate font based on language
    final langCode = lang.currentLocale.languageCode;
    pw.Font font;
    pw.Font fontBold;

    try {
      if (langCode == 'ta') {
        font = await PdfGoogleFonts.notoSansTamilRegular();
        fontBold = await PdfGoogleFonts.notoSansTamilBold();
      } else if (langCode == 'hi') {
        font = await PdfGoogleFonts.hindRegular();
        fontBold = await PdfGoogleFonts.hindBold();
      } else if (langCode == 'ml') {
        font = await PdfGoogleFonts.notoSansMalayalamRegular();
        fontBold = await PdfGoogleFonts.notoSansMalayalamBold();
      } else if (langCode == 'te') {
        font = await PdfGoogleFonts.notoSansTeluguRegular();
        fontBold = await PdfGoogleFonts.notoSansTeluguBold();
      } else if (langCode == 'kn') {
        font = await PdfGoogleFonts.notoSansKannadaRegular();
        fontBold = await PdfGoogleFonts.notoSansKannadaBold();
      } else {
        font = await PdfGoogleFonts.robotoRegular();
        fontBold = await PdfGoogleFonts.robotoBold();
      }
    } catch (_) {
      font = await PdfGoogleFonts.hindRegular();
      fontBold = await PdfGoogleFonts.hindBold();
    }
    
    pdf.addPage(
      pw.MultiPage(
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
        ),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(lang.t('records'), 
                style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
          ),
          pw.SizedBox(height: 20),
          
          pw.Header(level: 1, child: pw.Text(lang.t('timeline'))),
          ..._timeline.map((item) {
             return pw.Container(
               margin: const pw.EdgeInsets.only(bottom: 10),
               padding: const pw.EdgeInsets.all(10),
               decoration: pw.BoxDecoration(
                 border: pw.Border.all(color: PdfColors.grey300),
                 borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
               ),
               child: pw.Column(
                 crossAxisAlignment: pw.CrossAxisAlignment.start,
                 children: [
                   pw.Text(lang.t(item['title'] ?? ''), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                   pw.Text(item['date'] ?? '', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                   if (item['doctor'] != null) pw.Text('${lang.t('doctor')}: ${item['doctor']}'),
                   if (item['notes'] != null) pw.Text('${lang.t('notes')}: ${lang.t(item['notes'])}'),
                 ]
               )
             );
          }),

          pw.Header(level: 1, child: pw.Text(lang.t('prescriptions'))),
           ..._prescriptions.map((px) {
             return pw.Container(
               margin: const pw.EdgeInsets.only(bottom: 10),
               child: pw.Column(
                 crossAxisAlignment: pw.CrossAxisAlignment.start,
                 children: [
                   pw.Text('${px['date']} - ${px['doctor']}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                   if (px['medications'] != null)
                   ...px['medications'].map<pw.Widget>((m) {
                      return pw.Text(' - ${lang.t(m['name'])} ${m['dosage']} (${lang.t(m['frequency'])})');
                   }).toList(),
                 ]
               )
             );
           }),

           pw.Header(level: 1, child: pw.Text(lang.t('labReports'))),
           ..._labReports.map((report) {
             return pw.Container(
               margin: const pw.EdgeInsets.only(bottom: 10),
               padding: const pw.EdgeInsets.all(10),
               decoration: pw.BoxDecoration(color: PdfColors.grey100),
               child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(lang.t(report['title'] ?? ''), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text('${lang.t('date')}: ${report['date']}'),
                    pw.Text('${lang.t('lab')}: ${report['lab']}'),
                    if (report['result'] != null) 
                        pw.Text('${lang.t('result')}: ${lang.t(report['result'])}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.green700)),
                  ]
               )
             );
           }),
           pw.SizedBox(height: 20),
           pw.Divider(), 
           pw.Text(lang.t('digitalReceipt'), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
        ],
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  Widget _buildTimelineTab(LanguageService lang) {
    if (_timeline.isEmpty) return _buildEmptyState(lang, 'noTimeline');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _timeline.length,
      itemBuilder: (context, index) {
        final item = _timeline[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildTimelineItem(item, lang),
        );
      },
    );
  }

  Widget _buildEmptyState(LanguageService lang, String labelKey) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 16),
          Text(lang.t(labelKey) ?? 'No records found'),
        ],
      ),
    );
  }

  Widget _buildTimelineItem(Map<String, dynamic> item, LanguageService lang) {
    IconData icon;
    Color color;

    switch (item['type']) {
      case 'consultation':
        icon = Icons.medical_services;
        color = Colors.blue;
        break;
      case 'lab':
        icon = Icons.science;
        color = Colors.purple;
        break;
      case 'prescription':
        icon = Icons.medication;
        color = Colors.green;
        break;
      default:
        icon = Icons.description;
        color = Colors.grey;
    }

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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.t(item['title']),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['date'],
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (item['doctor'] != null) ...[
              Row(
                children: [
                  Icon(Icons.person, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(item['doctor'], style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (item['lab'] != null) ...[
              Row(
                children: [
                  Icon(Icons.local_hospital, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Text(item['lab'], style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (item['notes'] != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(lang.t(item['notes'])),
              ),
              const SizedBox(height: 8),
            ],
            if (item['vitals'] != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildVitalChip(lang.t('bp'), item['vitals']['bp']),
                  _buildVitalChip(lang.t('sugar'), item['vitals']['sugar']),
                  _buildVitalChip(lang.t('heartRate'), item['vitals']['heartRate']),
                ],
              ),
            ],
            if (item['medications'] != null) ...[
              const SizedBox(height: 8),
              ...item['medications'].map<Widget>((med) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.medication, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 8),
                        Text('${lang.t(med['name'])} ${med['dosage']} - ${lang.t(med['frequency'])}'),
                      ],
                    ),
                  )),
            ],
            if (item['tests'] != null) ...[
              const SizedBox(height: 8),
              ...item['tests'].map<Widget>((test) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(lang.t(test['name'])),
                        Row(
                          children: [
                            Text(
                              test['value'],
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                lang.t('normal'),
                                style: const TextStyle(
                                  color: Colors.green,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )),
            ],
            if (item['result'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(lang.t(item['result'])),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildVitalChip(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.blue,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildPrescriptionsTab(LanguageService lang) {
    if (_prescriptions.isEmpty) return _buildEmptyState(lang, 'noPrescriptions');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _prescriptions.length,
      itemBuilder: (context, index) {
        final prescription = _prescriptions[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildPrescriptionCard(prescription, lang),
        );
      },
    );
  }

  Widget _buildPrescriptionCard(Map<String, dynamic> prescription, LanguageService lang) {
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.medication, color: Colors.green, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.t('prescriptions'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        prescription['date'],
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.download),
                  onPressed: () {
                    _generatePrescriptionPdf(prescription, lang);
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.person, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(
                  prescription['doctor'],
                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${lang.t('medications')}:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            ...prescription['medications'].map<Widget>((med) {
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: med['active'] ? Colors.green.withOpacity(0.05) : Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: med['active'] ? Colors.green.withOpacity(0.3) : Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          lang.t(med['name']),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        if (med['active'])
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Active',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.medical_information, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text('${lang.t('dosage')}: ${med['dosage']}'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text(lang.t(med['frequency'])),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.calendar_today, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text('${lang.t('duration')}: ${med['duration']}'),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildLabReportsTab(LanguageService lang) {
    if (_labReports.isEmpty) return _buildEmptyState(lang, 'noLabReports');
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _labReports.length,
      itemBuilder: (context, index) {
        final report = _labReports[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildLabReportCard(report, lang),
        );
      },
    );
  }

  Widget _buildLabReportCard(Map<String, dynamic> report, LanguageService lang) {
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
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.science, color: Colors.purple, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.t(report['title']),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report['date'],
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lang.t('completed'),
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.local_hospital, size: 16, color: Theme.of(context).colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(report['lab'], style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
            if (report['tests'] != null) ...[
              const SizedBox(height: 16),
              Text(
                '${lang.t('testResults')}:',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...report['tests'].map<Widget>((test) {
                final isNormal = test['status'] == 'normal';
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lang.t(test['name']),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${lang.t('range')}: ${test['range']}',
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            test['value'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isNormal
                                  ? Colors.green.withOpacity(0.1)
                                  : Colors.orange.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              lang.t(test['status']),
                              style: TextStyle(
                                color: isNormal ? Colors.green : Colors.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              }),
            ],
            if (report['result'] != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Expanded(child: Text(lang.t(report['result']))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _generateLabReportPdf(report, lang);
                },
                icon: const Icon(Icons.download, size: 18),
                label: Text(lang.t('downloadReport')),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generatePrescriptionPdf(Map<String, dynamic> px, LanguageService lang) async {
    final pdf = pw.Document();
    
    // Load appropriate font based on language
    final langCode = lang.currentLocale.languageCode;
    pw.Font font;
    pw.Font fontBold;

    try {
      if (langCode == 'ta') {
        font = await PdfGoogleFonts.notoSansTamilRegular();
        fontBold = await PdfGoogleFonts.notoSansTamilBold();
      } else if (langCode == 'hi') {
        font = await PdfGoogleFonts.hindRegular();
        fontBold = await PdfGoogleFonts.hindBold();
      } else if (langCode == 'ml') {
        font = await PdfGoogleFonts.notoSansMalayalamRegular();
        fontBold = await PdfGoogleFonts.notoSansMalayalamBold();
      } else if (langCode == 'te') {
        font = await PdfGoogleFonts.notoSansTeluguRegular();
        fontBold = await PdfGoogleFonts.notoSansTeluguBold();
      } else if (langCode == 'kn') {
        font = await PdfGoogleFonts.notoSansKannadaRegular();
        fontBold = await PdfGoogleFonts.notoSansKannadaBold();
      } else {
        font = await PdfGoogleFonts.robotoRegular();
        fontBold = await PdfGoogleFonts.robotoBold();
      }
    } catch (_) {
      font = await PdfGoogleFonts.hindRegular();
      fontBold = await PdfGoogleFonts.hindBold();
    }

    pdf.addPage(
      pw.Page(
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Header(level: 0, child: pw.Text(lang.t('prescriptions'))),
            pw.SizedBox(height: 20),
            pw.Text('${lang.t('date')}: ${px['date']}', style: const pw.TextStyle(fontSize: 12)),
            pw.Text('${lang.t('doctor')}: ${px['doctor']}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 20),
            pw.Text('${lang.t('medications')}:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 10),
            if (px['medications'] != null)
            ...px['medications'].map<pw.Widget>((m) {
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(lang.t(m['name'] ?? ''), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                    pw.Text('${lang.t('dosage')}: ${m['dosage']}'),
                    pw.Text('${lang.t('frequency')}: ${lang.t(m['frequency'] ?? '')}'),
                    pw.Text('${lang.t('duration')}: ${m['duration']}'),
                  ],
                ),
              );
            }).toList(),
            pw.SizedBox(height: 20),
            pw.Divider(),
            pw.Text(lang.t('digitalReceipt'), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }

  Future<void> _generateLabReportPdf(Map<String, dynamic> report, LanguageService lang) async {
    final pdf = pw.Document();
    
    // Load appropriate font based on language
    final langCode = lang.currentLocale.languageCode;
    pw.Font font;
    pw.Font fontBold;

    try {
      if (langCode == 'ta') {
        font = await PdfGoogleFonts.notoSansTamilRegular();
        fontBold = await PdfGoogleFonts.notoSansTamilBold();
      } else if (langCode == 'hi') {
        font = await PdfGoogleFonts.hindRegular();
        fontBold = await PdfGoogleFonts.hindBold();
      } else if (langCode == 'ml') {
        font = await PdfGoogleFonts.notoSansMalayalamRegular();
        fontBold = await PdfGoogleFonts.notoSansMalayalamBold();
      } else if (langCode == 'te') {
        font = await PdfGoogleFonts.notoSansTeluguRegular();
        fontBold = await PdfGoogleFonts.notoSansTeluguBold();
      } else if (langCode == 'kn') {
        font = await PdfGoogleFonts.notoSansKannadaRegular();
        fontBold = await PdfGoogleFonts.notoSansKannadaBold();
      } else {
        font = await PdfGoogleFonts.robotoRegular();
        fontBold = await PdfGoogleFonts.robotoBold();
      }
    } catch (_) {
      font = await PdfGoogleFonts.hindRegular();
      fontBold = await PdfGoogleFonts.hindBold();
    }

    pdf.addPage(
      pw.Page(
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Header(level: 0, child: pw.Text(lang.t(report['title'] ?? 'labReports'))),
            pw.SizedBox(height: 20),
            pw.Text('${lang.t('date')}: ${report['date']}', style: const pw.TextStyle(fontSize: 12)),
            pw.Text('${lang.t('lab')}: ${report['lab']}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            if(report['result'] != null)
                 pw.Text('${lang.t('result')}: ${lang.t(report['result'])}', style: const pw.TextStyle(fontSize: 12, color: PdfColors.green700)),
            pw.SizedBox(height: 20),
            pw.Text('${lang.t('testResults')}:', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
            pw.SizedBox(height: 10),
            if (report['tests'] != null)
            pw.Table.fromTextArray(
              context: context,
              headers: [lang.t('testName'), lang.t('value'), lang.t('range'), lang.t('status')],
              data: report['tests'].map<List<String>>((t) => [
                lang.t(t['name'] ?? ''),
                t['value'] ?? '',
                t['range'] ?? '',
                lang.t(t['status'] ?? '')
              ]).toList(),
            ),
            pw.SizedBox(height: 20),
            pw.Divider(),
             pw.Text(lang.t('digitalReceipt'), style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey)),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(onLayout: (format) => pdf.save());
  }
}
