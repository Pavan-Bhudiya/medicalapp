import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import '../../shared/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AssignPatientScreen extends StatefulWidget {
  const AssignPatientScreen({super.key});

  @override
  State<AssignPatientScreen> createState() => _AssignPatientScreenState();
}

class _AssignPatientScreenState extends State<AssignPatientScreen> {
  final _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isSearching = false;
  bool _isAssigning = false;
  String? _doctorId;
  Timer? _debounce;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    _loadDoctorId();
  }

  Future<void> _loadDoctorId() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _doctorId = prefs.getString('user_id'));
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _searchPatients(query);
    });
  }

  Future<void> _searchPatients(String query) async {
    final trimmed = query.trim();
    _lastQuery = trimmed;

    if (trimmed.length < 2) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);
    try {
      final encoded = Uri.encodeQueryComponent(trimmed);
      final results =
          await ApiService.get('/users/search?query=$encoded&role=patient');
      if (_lastQuery != trimmed) return;
      setState(() => _searchResults = results is List ? results : []);
    } catch (e) {
      debugPrint(e.toString());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_parseError(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  String _parseError(Object error) {
    final text = error.toString();
    final jsonStart = text.indexOf('{');
    if (jsonStart != -1) {
      try {
        final body = jsonDecode(text.substring(jsonStart)) as Map<String, dynamic>;
        if (body['message'] != null) return body['message'].toString();
      } catch (_) {}
    }
    return text.replaceFirst('Exception: ', '');
  }

  String _diabetesLabel(String? type) {
    switch (type) {
      case 'type1':
        return 'Type 1 Diabetes';
      case 'type2':
        return 'Type 2 Diabetes';
      default:
        return 'Not specified';
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return 'Unknown';
    try {
      final date = DateTime.parse(iso).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    } catch (_) {
      return 'Unknown';
    }
  }

  bool _isAssignedToMe(Map<String, dynamic> patient) {
    if (_doctorId == null) return false;
    final assignedId = patient['assignedDoctorId']?.toString();
    return patient['isAssigned'] == true && assignedId == _doctorId;
  }

  bool _isAssignedToOther(Map<String, dynamic> patient) {
    if (_doctorId == null) return patient['isAssigned'] == true;
    final assignedId = patient['assignedDoctorId']?.toString();
    return patient['isAssigned'] == true && assignedId != _doctorId;
  }

  Future<void> _confirmAndAssign(Map<String, dynamic> patient) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assign patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Link this patient to your account?',
              style: TextStyle(
                color: Theme.of(ctx).textTheme.bodyMedium?.color,
              ),
            ),
            const SizedBox(height: 16),
            _DetailRow(label: 'Name', value: patient['name'] ?? 'Unknown'),
            _DetailRow(label: 'Email', value: patient['email'] ?? '—'),
            _DetailRow(
              label: 'Diabetes',
              value: _diabetesLabel(patient['diabetesType']),
            ),
            _DetailRow(
              label: 'Registered',
              value: _formatDate(patient['createdAt']?.toString()),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Assign to me'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _assignPatient(patient['_id'].toString());
    }
  }

  Future<void> _assignPatient(String patientId) async {
    setState(() => _isAssigning = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final doctorId = prefs.getString('user_id');

      await ApiService.post('/doctors/assign', {
        'doctorId': doctorId,
        'patientId': patientId,
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patient assigned successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_parseError(e)),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAssigning = false);
    }
  }

  Widget _buildEmptyState() {
    final query = _searchController.text.trim();
    String message;
    IconData icon;

    if (query.isEmpty) {
      message = 'Enter at least 2 characters of the patient\'s name to search.';
      icon = Icons.person_search_rounded;
    } else if (query.length < 2) {
      message = 'Keep typing — search starts after 2 characters.';
      icon = Icons.edit_rounded;
    } else {
      message = 'No patients found matching "$query".';
      icon = Icons.search_off_rounded;
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 48,
              color: Theme.of(context).colorScheme.primary.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.color
                    ?.withOpacity(0.7),
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> patient) {
    final assignedToMe = _isAssignedToMe(patient);
    final assignedToOther = _isAssignedToOther(patient);
    final canAssign = !assignedToMe && !assignedToOther && !_isAssigning;

    return Card(
      color: Theme.of(context).colorScheme.surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Text(
                    (patient['name'] as String?)?.substring(0, 1).toUpperCase() ??
                        '?',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient['name'] ?? 'Unknown',
                        style: TextStyle(
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                          fontWeight: FontWeight.w600,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        patient['email'] ?? '',
                        style: TextStyle(
                          color: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.color
                              ?.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.bloodtype_rounded,
                  label: _diabetesLabel(patient['diabetesType']),
                ),
                _InfoChip(
                  icon: Icons.calendar_today_rounded,
                  label: 'Joined ${_formatDate(patient['createdAt']?.toString())}',
                ),
              ],
            ),
            if (assignedToOther) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 18, color: Colors.orange.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Already assigned to Dr. ${patient['assignedDoctorName'] ?? 'another doctor'}',
                        style: TextStyle(
                          color: Colors.orange.shade800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (assignedToMe) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        size: 18, color: Colors.green.shade700),
                    const SizedBox(width: 8),
                    Text(
                      'Already assigned to you',
                      style: TextStyle(
                        color: Colors.green.shade800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: canAssign
                    ? () => _confirmAndAssign(patient)
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  disabledBackgroundColor:
                      Theme.of(context).disabledColor.withOpacity(0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: Text(
                  assignedToMe
                      ? 'Assigned'
                      : assignedToOther
                          ? 'Unavailable'
                          : 'Review & Assign',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Assign Patient'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FadeInDown(
              child: Text(
                'Search by patient name, review their details, then assign them to your care.',
                style: TextStyle(
                  color: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.color
                      ?.withOpacity(0.7),
                  fontSize: 15,
                ),
              ),
            ),
            const SizedBox(height: 24),
            FadeInDown(
              delay: const Duration(milliseconds: 100),
              child: TextField(
                controller: _searchController,
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  labelText: 'Patient Name',
                  hintText: 'e.g. John Doe',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Theme.of(context).colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (_isSearching)
              const Expanded(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_searchResults.isEmpty)
              Expanded(child: _buildEmptyState())
            else
              Expanded(
                child: FadeInUp(
                  child: ListView.builder(
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      final patient =
                          _searchResults[index] as Map<String, dynamic>;
                      return _buildPatientCard(patient);
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}
