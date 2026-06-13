import 'package:flutter/material.dart';
import '../../shared/services/api_service.dart';
import '../../shared/widgets/intake_method_selector.dart';

class GlucoseScreen extends StatefulWidget {
  final int? initialLevel;
  final String? patientId;
  final bool isDoctorView;

  const GlucoseScreen({
    super.key,
    this.initialLevel,
    this.patientId,
    this.isDoctorView = false,
  });

  @override
  State<GlucoseScreen> createState() => _GlucoseScreenState();
}

class _GlucoseScreenState extends State<GlucoseScreen> {
  final _levelController = TextEditingController();
  String _type = 'random';
  bool _loading = false;
  List<dynamic> _readings = [];

  @override
  void initState() {
    super.initState();
    if (widget.initialLevel != null) {
      _levelController.text = widget.initialLevel.toString();
    }
    _loadReadings();
  }

  Future<void> _loadReadings() async {
    try {
      final path = widget.isDoctorView && widget.patientId != null
          ? '/glucose/${widget.patientId}'
          : '/glucose';
      final data = await ApiService.get(path);
      if (mounted) setState(() => _readings = data);
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  @override
  void dispose() {
    _levelController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final raw = _levelController.text.trim();
    if (raw.isEmpty || int.tryParse(raw) == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Enter a valid glucose level'),
            backgroundColor: Colors.red),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final Map<String, dynamic> body = {
        'level': int.parse(raw),
        'type': _type,
        'notes': 'Manual machine test',
      };
      if (widget.isDoctorView && widget.patientId != null) {
        body['userId'] = widget.patientId!;
      }
      await ApiService.post('/glucose', body);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Glucose logged!'),
              backgroundColor: Color(0xFF22C55E)),
        );
        _levelController.clear();
        _loadReadings();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        title: Text(widget.isDoctorView ? 'Patient Glucose Records' : 'Glucose Tracker'),
        backgroundColor: const Color(0xFF0D0D12),
        foregroundColor: Colors.white,
        leading: BackButton(color: Colors.white, onPressed: () => Navigator.pop(context)),
        elevation: 0,
      ),
      body: Column(
        children: [
          _buildQuickAdd(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: [
                Text('Recent Readings',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold)),
                Spacer(),
                Icon(Icons.history_rounded, color: Colors.white38, size: 20),
              ],
            ),
          ),
          Expanded(
            child: _readings.isEmpty
                ? const Center(child: Text('No readings found', style: TextStyle(color: Colors.white38)))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _readings.length,
                    itemBuilder: (context, index) {
                      final r = _readings[index];
                      final isAI = r['notes']?.toString().contains('Auto-generated') ?? false;
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1A1A24),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white.withOpacity(0.05)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: (isAI ? Colors.blue : const Color(0xFFEF4444)).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                isAI ? Icons.auto_awesome_rounded : Icons.bloodtype_rounded,
                                color: isAI ? Colors.blue : const Color(0xFFEF4444),
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${r['level']} mg/dL',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    r['type'].toString().replaceAll('_', ' ').toUpperCase(),
                                    style: TextStyle(
                                        color: Colors.white.withOpacity(0.4),
                                        fontSize: 12,
                                        letterSpacing: 0.5),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  isAI ? '🤖 AI Estimate' : '🩸 Manual',
                                  style: TextStyle(
                                      color: isAI ? Colors.blue : const Color(0xFFEF4444),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _formatDate(r['createdAt']),
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.3),
                                      fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return '';
    final date = DateTime.parse(dateStr).toLocal();
    final now = DateTime.now();
    if (date.day == now.day && date.month == now.month && date.year == now.year) {
      return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day}/${date.month}';
  }

  Widget _buildQuickAdd() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [const Color(0xFFEF4444).withOpacity(0.15), Colors.transparent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Log Manual Test',
              style: TextStyle(
                  color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _levelController,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: '000',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.1), fontSize: 24),
                    suffixText: 'mg/dL',
                    suffixStyle: const TextStyle(color: Colors.white38, fontSize: 14),
                    filled: true,
                    fillColor: Colors.black.withOpacity(0.2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                height: 56,
                width: 56,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.add_rounded, color: Colors.white, size: 30),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['fasting', 'after_meal', 'random'].map((t) {
                final selected = _type == t;
                return GestureDetector(
                  onTap: () => setState(() => _type = t),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFEF4444) : Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      t.replaceAll('_', ' ').toUpperCase(),
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.white54,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
