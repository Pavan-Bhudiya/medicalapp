import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../shared/services/api_service.dart';

class ReportScreen extends StatefulWidget {
  final String? patientId;
  final bool isDoctorView;

  const ReportScreen({
    super.key,
    this.patientId,
    this.isDoctorView = false,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  Map<String, dynamic>? _report;
  bool _loading = true;
  bool _downloading = false;
  bool _sending = false;
  String _range = 'week';
  String _userId = '';

  static const _ranges = [
    _RangeOption('week', 'Last 7 Days'),
    _RangeOption('month', 'Last Month'),
    _RangeOption('year', 'Last Year'),
  ];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    if (widget.patientId != null) {
      _userId = widget.patientId!;
    } else {
      final prefs = await SharedPreferences.getInstance();
      _userId = prefs.getString('user_id') ?? '';
    }
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _report = null;
    });
    try {
      final data = await ApiService.get('/reports/$_userId?range=$_range');
      setState(() => _report = data as Map<String, dynamic>?);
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

  // ── Download PDF ──────────────────────────────────────────────────────────
  Future<void> _downloadPdf() async {
    setState(() => _downloading = true);
    try {
      final baseUrl = dotenv.env['URL'] ?? '';
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';
      // Build the PDF URL — backend streams the PDF when called with auth
      final pdfUrl =
          '$baseUrl/api/reports/$_userId/pdf?range=$_range';
      final uri = Uri.parse(pdfUrl);

      // We open it in an external browser/viewer which sends the auth cookie
      // via the URL. For proper auth we append the token as a query param
      // (backend needs to accept ?token= fallback — see note below).
      final authedUri = uri.replace(
          queryParameters: {...uri.queryParameters, 'token': token});

      if (await canLaunchUrl(authedUri)) {
        await launchUrl(authedUri, mode: LaunchMode.externalApplication);
      } else {
        throw Exception('Could not open PDF viewer');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  // ── Send report to doctor ─────────────────────────────────────────────────
  Future<void> _sendToDoctor() async {
    setState(() => _sending = true);
    try {
      // Fetch assigned doctor first
      final prefs = await SharedPreferences.getInstance();
      final patientId = _userId.isNotEmpty
          ? _userId
          : (prefs.getString('user_id') ?? '');

      dynamic doctorData;
      try {
        doctorData =
            await ApiService.get('/doctors/patient/$patientId/doctor');
      } catch (_) {
        doctorData = null;
      }

      if (doctorData == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No doctor assigned to your account'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      final doctorName = doctorData['name'] as String? ?? 'your doctor';
      final doctorEmail = doctorData['email'] as String? ?? '';

      // Build a summary from the loaded report
      final g = _report?['glucose'] as Map<String, dynamic>? ?? {};
      final m = _report?['medication'] as Map<String, dynamic>? ?? {};
      final a = _report?['activity'] as Map<String, dynamic>? ?? {};

      final summary = 'Health Report — $_range\n\n'
          'Glucose: avg ${(g['avgGlucose'] as num?)?.toStringAsFixed(1) ?? '—'} mg/dL, '
          '${g['totalReadings'] ?? 0} readings\n'
          'Low events: ${g['lowCount'] ?? 0}  High events: ${g['highCount'] ?? 0}\n\n'
          'Medication adherence: ${m['adherenceRate'] ?? '0'}%  '
          '(${m['takenOnTime'] ?? 0}/${m['totalDoses'] ?? 0} doses)\n\n'
          'Activity: ${a['totalActivities'] ?? 0} sessions, '
          '${a['totalCalories'] ?? 0} kcal burned\n\n'
          'Sent via DiabeTrack Care';

      if (doctorEmail.isNotEmpty) {
        final mailUri = Uri(
          scheme: 'mailto',
          path: doctorEmail,
          queryParameters: {
            'subject': 'DiabeTrack Health Report — $_range',
            'body': summary,
          },
        );
        if (await canLaunchUrl(mailUri)) {
          await launchUrl(mailUri);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Email draft opened for $doctorName'),
                backgroundColor: const Color(0xFF22C55E),
              ),
            );
          }
          return;
        }
      }

      // Fallback — show the summary in a dialog so patient can copy
      if (mounted) {
        _showSummaryDialog(doctorName, summary);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _showSummaryDialog(String doctorName, String summary) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A24),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Send to $doctorName',
            style: const TextStyle(color: Colors.white, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Could not open email app. Copy the summary below:',
              style: TextStyle(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0D0D12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: SelectableText(
                summary,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close',
                style: TextStyle(color: Colors.white54)),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        title: Text(widget.isDoctorView ? 'Patient Report' : 'Health Report'),
        backgroundColor: const Color(0xFF0D0D12),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: BackButton(
            color: Colors.white, onPressed: () => Navigator.pop(context)),
        actions: [
          // Send to doctor (patient view only)
          if (!widget.isDoctorView && _report != null)
            IconButton(
              tooltip: 'Send to Doctor',
              onPressed: _sending ? null : _sendToDoctor,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white54))
                  : const Icon(Icons.share_rounded, color: Colors.white70),
            ),
          // Download PDF
          if (_report != null)
            IconButton(
              tooltip: 'Download PDF',
              onPressed: _downloading ? null : _downloadPdf,
              icon: _downloading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white54))
                  : const Icon(Icons.picture_as_pdf_rounded,
                      color: Color(0xFFEF4444)),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // ── Range selector ─────────────────────────────────────────────
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: _ranges.map((r) {
                final selected = _range == r.value;
                return Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() => _range = r.value);
                      _loadReport();
                    },
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFF7F5AF0)
                            : const Color(0xFF1A1A24),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: selected
                                ? const Color(0xFF7F5AF0)
                                : Colors.white.withOpacity(0.08)),
                      ),
                      child: Text(
                        r.label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: selected ? Colors.white : Colors.white54,
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          // ── Action buttons bar (PDF + Send) ────────────────────────────
          if (_report != null)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: _ActionBar(
                      icon: Icons.picture_as_pdf_rounded,
                      label: _downloading ? 'Opening…' : 'Download PDF',
                      color: const Color(0xFFEF4444),
                      onTap: _downloading ? null : _downloadPdf,
                    ),
                  ),
                  if (!widget.isDoctorView) ...[
                    const SizedBox(width: 12),
                    Expanded(
                      child: _ActionBar(
                        icon: Icons.share_rounded,
                        label: _sending ? 'Sending…' : 'Send to Doctor',
                        color: const Color(0xFF2CB9FF),
                        onTap: _sending ? null : _sendToDoctor,
                      ),
                    ),
                  ],
                ],
              ),
            ),

          const SizedBox(height: 4),

          // ── Content ────────────────────────────────────────────────────
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFF7F5AF0)))
                : _report == null
                    ? const Center(
                        child: Text('No data available',
                            style: TextStyle(color: Colors.white54)))
                    : RefreshIndicator(
                        onRefresh: _loadReport,
                        color: const Color(0xFF7F5AF0),
                        backgroundColor: const Color(0xFF1A1A24),
                        child: SingleChildScrollView(
                          physics:
                              const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              _buildGlucoseCard(),
                              const SizedBox(height: 16),
                              _buildMedsCard(),
                              const SizedBox(height: 16),
                              _buildActivityCard(),
                              const SizedBox(height: 16),
                              _buildMealsCard(),
                              const SizedBox(height: 32),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  // ── Report cards ──────────────────────────────────────────────────────────

  Widget _buildGlucoseCard() {
    final g = _report?['glucose'] as Map<String, dynamic>? ?? {};
    final avg = (g['avgGlucose'] as num?)?.toStringAsFixed(1) ?? '—';
    final low = g['lowCount'] ?? 0;
    final high = g['highCount'] ?? 0;
    final total = g['totalReadings'] ?? 0;
    final avgVal = double.tryParse(avg) ?? 0;
    Color avgColor = const Color(0xFF22C55E);
    if (avgVal > 0 && avgVal < 70) avgColor = const Color(0xFFEF4444);
    if (avgVal > 180) avgColor = const Color(0xFFF59E0B);

    return _ReportCard(
      title: 'Glucose',
      icon: Icons.monitor_heart_rounded,
      accentColor: const Color(0xFFEF4444),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Stat(label: 'Average', value: '$avg mg/dL', color: avgColor),
              _Stat(
                  label: 'Readings',
                  value: '$total',
                  color: Colors.white70),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Stat(
                  label: 'Low Events',
                  value: '$low',
                  color: const Color(0xFF2CB9FF)),
              _Stat(
                  label: 'High Events',
                  value: '$high',
                  color: const Color(0xFFF59E0B)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMedsCard() {
    final m = _report?['medication'] as Map<String, dynamic>? ?? {};
    final adherence = m['adherenceRate'] ?? '0.0';
    final taken = m['takenOnTime'] ?? 0;
    final total = m['totalDoses'] ?? 0;
    final double rate = double.tryParse(adherence.toString()) ?? 0;
    final Color rateColor = rate >= 80
        ? const Color(0xFF22C55E)
        : rate >= 50
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);

    return _ReportCard(
      title: 'Medication Adherence',
      icon: Icons.medication_liquid_rounded,
      accentColor: const Color(0xFFA78BFA),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _Stat(
                  label: 'Adherence',
                  value: '$adherence%',
                  color: rateColor),
              _Stat(
                  label: 'Doses Taken',
                  value: '$taken / $total',
                  color: Colors.white70),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (rate / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: Colors.white12,
              valueColor: AlwaysStoppedAnimation<Color>(rateColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard() {
    final a = _report?['activity'] as Map<String, dynamic>? ?? {};
    return _ReportCard(
      title: 'Activity',
      icon: Icons.directions_run_rounded,
      accentColor: const Color(0xFFFB923C),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Stat(
              label: 'Sessions',
              value: '${a['totalActivities'] ?? 0}',
              color: const Color(0xFFFB923C)),
          _Stat(
              label: 'Total Calories',
              value: '${a['totalCalories'] ?? 0} kcal',
              color: Colors.white70),
        ],
      ),
    );
  }

  Widget _buildMealsCard() {
    final m = _report?['meals'] as Map<String, dynamic>? ?? {};
    final avgCarbs =
        (m['avgCarbs'] as num?)?.toStringAsFixed(1) ?? '0';
    return _ReportCard(
      title: 'Meals',
      icon: Icons.restaurant_rounded,
      accentColor: const Color(0xFF22C55E),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Stat(
              label: 'Meals Logged',
              value: '${m['totalMeals'] ?? 0}',
              color: const Color(0xFF22C55E)),
          _Stat(
              label: 'Avg Carbs',
              value: '$avgCarbs g',
              color: Colors.white70),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Action bar button
// ─────────────────────────────────────────────────────────────────────────────
class _ActionBar extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionBar({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: color.withOpacity(onTap == null ? 0.05 : 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: color.withOpacity(onTap == null ? 0.1 : 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: onTap == null ? Colors.white24 : color,
                size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: onTap == null ? Colors.white24 : color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────
class _RangeOption {
  final String value;
  final String label;
  const _RangeOption(this.value, this.label);
}

class _ReportCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final Widget child;

  const _ReportCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 18),
              ),
              const SizedBox(width: 10),
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ],
          ),
          const SizedBox(height: 20),
          child,
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _Stat(
      {required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 20)),
        const SizedBox(height: 4),
        Text(label,
            style:
                const TextStyle(color: Colors.white38, fontSize: 12)),
      ],
    );
  }
}
