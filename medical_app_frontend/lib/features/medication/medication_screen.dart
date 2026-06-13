import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/services/api_service.dart';
import 'add_medication_screen.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen> {
  List<dynamic> _meds = [];
  bool _loading = true;

  bool _isPatient = true;

  @override
  void initState() {
    super.initState();
    _checkRole();
    _loadMeds();
  }

  Future<void> _checkRole() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _isPatient = prefs.getString('role') == 'patient');
  }

  Future<void> _loadMeds() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';
      final data = await ApiService.get('/medications/$userId');
      setState(() => _meds = data is List ? data : []);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _updateStatus(String id, String status) async {
    try {
      await ApiService.put('/medications/$id', {'status': status});
      _loadMeds();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        title: const Text('Medications'),
        backgroundColor: const Color(0xFF0D0D12),
        foregroundColor: Colors.white,
      ),
      floatingActionButton: _isPatient
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final added = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddMedicationScreen()),
                );
                if (added == true) _loadMeds();
              },
              backgroundColor: Theme.of(context).colorScheme.primary,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('Add Med',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFA78BFA)))
          : RefreshIndicator(
              onRefresh: _loadMeds,
              color: const Color(0xFFA78BFA),
              backgroundColor: const Color(0xFF1A1A24),
              child: _meds.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _meds.length,
                      itemBuilder: (_, i) => _MedCard(
                        med: _meds[i],
                        onStatusChange: _updateStatus,
                      ),
                    ),
            ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.medication_liquid_rounded,
              color: Colors.white24, size: 64),
          const SizedBox(height: 16),
          const Text('No medications added yet',
              style: TextStyle(color: Colors.white54, fontSize: 16)),
          const SizedBox(height: 8),
          if (!_isPatient)
            TextButton(
              onPressed: () async {
                final added = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddMedicationScreen()),
                );
                if (added == true) _loadMeds();
              },
              child: const Text('Add your first medication',
                  style: TextStyle(color: Color(0xFFA78BFA))),
            ),
        ],
      ),
    );
  }
}

class _MedCard extends StatelessWidget {
  final Map<String, dynamic> med;
  final Future<void> Function(String id, String status) onStatusChange;

  const _MedCard({required this.med, required this.onStatusChange});

  @override
  Widget build(BuildContext context) {
    final status = med['status'] as String? ?? 'pending';
    final id = med['_id'] as String? ?? '';

    final Color statusColor;
    final IconData statusIcon;
    switch (status) {
      case 'taken':
        statusColor = const Color(0xFF22C55E);
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'missed':
        statusColor = const Color(0xFFEF4444);
        statusIcon = Icons.cancel_rounded;
        break;
      default:
        statusColor = const Color(0xFFF59E0B);
        statusIcon = Icons.access_time_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFA78BFA).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medication_rounded,
                color: Color(0xFFA78BFA), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(med['name'] ?? '',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 15)),
                const SizedBox(height: 4),
                Text('${med['dosage'] ?? ''} · ${med['scheduleTime'] ?? ''}',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          // Status button with dropdown
          PopupMenuButton<String>(
            color: const Color(0xFF1A1A24),
            onSelected: (val) => onStatusChange(id, val),
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'taken',
                child: Text('Mark Taken',
                    style: TextStyle(color: Color(0xFF22C55E))),
              ),
              const PopupMenuItem(
                value: 'missed',
                child: Text('Mark Missed',
                    style: TextStyle(color: Color(0xFFEF4444))),
              ),
              const PopupMenuItem(
                value: 'pending',
                child: Text('Reset to Pending',
                    style: TextStyle(color: Color(0xFFF59E0B))),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, color: statusColor, size: 14),
                  const SizedBox(width: 4),
                  Text(status.toUpperCase(),
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(width: 2),
                  Icon(Icons.arrow_drop_down_rounded,
                      color: statusColor, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
