import 'package:flutter/material.dart';
import '../../shared/services/api_service.dart';
import '../../features/prescription/prescription_screen.dart';
import '../../shared/widgets/loading_indicator.dart';
import '../glucose/glucose_screen.dart';
import '../reports/report_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  List<dynamic> _patients = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  Future<void> _loadPatients() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final doctorId = prefs.getString('user_id');
      final data = await ApiService.get('/doctors/$doctorId/patients');
      setState(() => _patients = data);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Patients')),
      body: _loading
          ? const LoadingIndicator()
          : _patients.isEmpty
              ? const Center(child: Text('No patients assigned yet.'))
              : ListView.builder(
                  itemCount: _patients.length,
                  itemBuilder: (context, index) {
                    final p = _patients[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: ListTile(
                        title: Text(p['name']),
                        subtitle: Text(p['email']),
                        trailing: PopupMenuButton(
                          itemBuilder: (context) => [
                            const PopupMenuItem(value: 'glucose', child: Text('View Glucose')),
                            const PopupMenuItem(value: 'report', child: Text('Generate Report')),
                            const PopupMenuItem(value: 'prescriptions', child: Text('View Prescriptions')),
                          ],
                          onSelected: (value) {
                            if (value == 'glucose') {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => GlucoseScreen(patientId: p['_id'], isDoctorView: true)
                              ));
                            } else if (value == 'report') {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => ReportScreen(patientId: p['_id'], isDoctorView: true)
                              ));
                            } else if (value == 'prescriptions') {
                              Navigator.push(context, MaterialPageRoute(
                                builder: (_) => PrescriptionScreen(
                                  patientId: p['_id'],
                                  patientName: p['name'],
                                  isDoctorView: true,
                                ),
                              ));
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
