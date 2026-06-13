import 'package:flutter/material.dart';
import '../../shared/services/api_service.dart';
import '../../shared/widgets/loading_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DoctorListScreen extends StatefulWidget {
  const DoctorListScreen({super.key});

  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  Map<String, dynamic>? _doctor;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctor();
  }

  Future<void> _loadDoctor() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final patientId = prefs.getString('user_id');
      final data = await ApiService.get('/doctors/patient/$patientId/doctor');
      setState(() => _doctor = data);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Doctor')),
      body: _loading
          ? const LoadingIndicator()
          : _doctor == null
              ? const Center(child: Text('No doctor assigned yet.'))
              : Padding(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    child: ListTile(
                      leading: const Icon(Icons.local_hospital, size: 48),
                      title: Text(_doctor!['name']),
                      subtitle: Text('${_doctor!['specialization'] ?? ''}\n${_doctor!['hospital'] ?? ''}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.email),
                        onPressed: () {
                          // launch email
                        },
                      ),
                    ),
                  ),
                ),
    );
  }
}