import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/services/api_service.dart';
import '../pharmacy/pharmacy_screen.dart';

class PrescriptionScreen extends StatefulWidget {
  final String? patientId;
  final String? patientName; // Added patient name for context
  final bool isDoctorView;

  const PrescriptionScreen({
    super.key,
    this.patientId,
    this.patientName,
    this.isDoctorView = false,
  });

  @override
  State<PrescriptionScreen> createState() => _PrescriptionScreenState();
}

class _PrescriptionScreenState extends State<PrescriptionScreen> {
  List<dynamic> _prescriptions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<String> _getUserId() async {
    if (widget.patientId != null) return widget.patientId!;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id') ?? '';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final userId = await _getUserId();
      final data = await ApiService.get('/prescriptions/$userId');
      setState(() =>
          _prescriptions = data is List ? data : []);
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

  /// Mark a prescription as viewed (patient only) then refresh.
  Future<void> _markViewed(String id) async {
    try {
      await ApiService.put('/prescriptions/$id/view', {});
      _load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(widget.isDoctorView
            ? 'Prescriptions: ${widget.patientName ?? "Patient"}'
            : 'My Prescriptions'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
      ),
      body: _loading
          ? Center(
              child:
                  CircularProgressIndicator(color: Theme.of(context).colorScheme.primary))
          : RefreshIndicator(
              onRefresh: _load,
              color: Theme.of(context).colorScheme.primary,
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: _prescriptions.isEmpty
                  ? _buildEmpty()
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _prescriptions.length,
                      itemBuilder: (_, i) => FadeInUp(
                        delay: Duration(milliseconds: i * 100),
                        child: _PrescriptionCard(
                          prescription:
                              _prescriptions[i] as Map<String, dynamic>,
                          isDoctorView: widget.isDoctorView,
                          onMarkViewed: _markViewed,
                          onSendToPharmacy: (p) => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PharmacyScreen(prescription: p),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
      // Doctor: FAB to create a new prescription update
      floatingActionButton: widget.isDoctorView
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateDialog(context),
              backgroundColor: const Color(0xFF7F5AF0),
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text('New Prescription',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.description_outlined,
              color: Colors.white24, size: 64),
          const SizedBox(height: 16),
          Text(
            widget.isDoctorView
                ? 'No prescriptions created yet'
                : 'No prescription updates from your doctor',
            style: const TextStyle(color: Colors.white54, fontSize: 15),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          if (widget.isDoctorView)
            TextButton(
              onPressed: () => _showCreateDialog(context),
              child: const Text('Create one now',
                  style: TextStyle(color: Color(0xFF7F5AF0))),
            ),
        ],
      ),
    );
  }

  // ── Doctor: create new prescription dialog ──────────────────────────────
  void _showCreateDialog(BuildContext context) {
    final medCtrl = TextEditingController();
    final oldDoseCtrl = TextEditingController();
    final newDoseCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool sending = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('New Prescription Update',
              style: TextStyle(color: Colors.white, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DlgField(
                    ctrl: medCtrl,
                    label: 'Medication Name',
                    icon: Icons.medication_rounded),
                const SizedBox(height: 12),
                _DlgField(
                    ctrl: oldDoseCtrl,
                    label: 'Previous Dosage',
                    icon: Icons.undo_rounded),
                const SizedBox(height: 12),
                _DlgField(
                    ctrl: newDoseCtrl,
                    label: 'New Dosage *',
                    icon: Icons.upgrade_rounded),
                const SizedBox(height: 12),
                _DlgField(
                    ctrl: noteCtrl,
                    label: 'Note (optional)',
                    icon: Icons.notes_rounded,
                    maxLines: 3),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7F5AF0)),
              onPressed: sending
                  ? null
                  : () async {
                      if (newDoseCtrl.text.trim().isEmpty) return;
                      setDlg(() => sending = true);
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        final patientId = widget.patientId ??
                            prefs.getString('user_id') ??
                            '';
                        await ApiService.post('/prescriptions', {
                          'userId': patientId,
                          'medicationName': medCtrl.text.trim(),
                          'oldDosage': oldDoseCtrl.text.trim(),
                          'newDosage': newDoseCtrl.text.trim(),
                          'note': noteCtrl.text.trim(),
                        });
                        if (ctx.mounted) Navigator.pop(ctx);
                        _load();
                      } catch (e) {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                              content: Text(e.toString()),
                              backgroundColor: Colors.red));
                        }
                      } finally {
                        setDlg(() => sending = false);
                      }
                    },
              child: sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Text('Send',
                      style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Prescription card
// ─────────────────────────────────────────────────────────────────────────────
class _PrescriptionCard extends StatelessWidget {
  final Map<String, dynamic> prescription;
  final bool isDoctorView;
  final Future<void> Function(String id) onMarkViewed;
  final void Function(Map<String, dynamic> p) onSendToPharmacy;

  const _PrescriptionCard({
    required this.prescription,
    required this.isDoctorView,
    required this.onMarkViewed,
    required this.onSendToPharmacy,
  });

  @override
  Widget build(BuildContext context) {
    final p = prescription;
    final id = p['_id'] as String? ?? '';
    final medName = p['medicationName'] as String? ?? '';
    final oldDose = p['oldDosage'] as String? ?? '';
    final newDose = p['newDosage'] as String? ?? '';
    final note = p['note'] as String? ?? '';
    final status = p['status'] as String? ?? 'pending';
    final doctorName =
        (p['doctorId'] is Map ? p['doctorId']['name'] : null) as String? ??
            'Your Doctor';
    final isPending = status == 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPending
              ? Theme.of(context).colorScheme.primary.withOpacity(0.5)
              : Theme.of(context).dividerColor,
          width: isPending ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.description_rounded,
                      color: Theme.of(context).colorScheme.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(medName,
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                      const SizedBox(height: 3),
                      Text('From $doctorName',
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                              fontSize: 12)),
                    ],
                  ),
                ),
                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPending
                        ? Theme.of(context).colorScheme.primary.withOpacity(0.15)
                        : const Color(0xFF22C55E).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isPending ? 'NEW' : 'VIEWED',
                    style: TextStyle(
                      color: isPending
                          ? Theme.of(context).colorScheme.primary
                          : const Color(0xFF22C55E),
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Dosage change row
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Previous',
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4),
                              fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(
                        oldDose.isNotEmpty ? oldDose : '—',
                        style: TextStyle(
                            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                            fontSize: 14,
                            decoration: TextDecoration.lineThrough),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_rounded,
                    color: Theme.of(context).colorScheme.primary, size: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('New Dosage',
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4),
                              fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(newDose,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Note
          if (note.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.notes_rounded,
                      color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4),
                      size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(note,
                        style: TextStyle(
                            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7),
                            fontSize: 13,
                            height: 1.4)),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 12),
          const Divider(color: Colors.white12, height: 1),

          // Action buttons — patient only
          if (!isDoctorView)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                children: [
                  if (isPending)
                    TextButton.icon(
                      onPressed: () => onMarkViewed(id),
                      icon: const Icon(Icons.check_circle_outline_rounded,
                          size: 16, color: Color(0xFF22C55E)),
                      label: const Text('Mark as Read',
                          style: TextStyle(
                              color: Color(0xFF22C55E), fontSize: 12)),
                    ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: () => onSendToPharmacy(p),
                    icon: const Icon(Icons.local_pharmacy_rounded,
                        size: 16, color: Color(0xFF2CB9FF)),
                    label: const Text('Send to Pharmacy',
                        style: TextStyle(
                            color: Color(0xFF2CB9FF), fontSize: 12)),
                  ),
                ],
              ),
            ),

          if (isDoctorView) const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dialog text field helper
// ─────────────────────────────────────────────────────────────────────────────
class _DlgField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final IconData icon;
  final int maxLines;

  const _DlgField({
    required this.ctrl,
    required this.label,
    required this.icon,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon:
            Icon(icon, color: Colors.white38, size: 18),
        filled: true,
        fillColor: const Color(0xFF0D0D12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF7F5AF0)),
        ),
      ),
    );
  }
}
