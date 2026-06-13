import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../shared/services/api_service.dart';

class PharmacyScreen extends StatefulWidget {
  /// When opened from a prescription card, this carries the prescription data
  /// so the patient can send it directly to their chosen pharmacy.
  final Map<String, dynamic>? prescription;

  const PharmacyScreen({super.key, this.prescription});

  @override
  State<PharmacyScreen> createState() => _PharmacyScreenState();
}

class _PharmacyScreenState extends State<PharmacyScreen> {
  List<dynamic> _pharmacies = [];
  Map<String, dynamic>? _preferred;
  bool _loading = true;
  bool _settingPreferred = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        ApiService.get('/pharmacies'),
        ApiService.get('/pharmacies/preferred').catchError((_) => null),
      ]);
      setState(() {
        _pharmacies = results[0] is List ? results[0] as List : [];
        _preferred =
            results[1] is Map ? results[1] as Map<String, dynamic> : null;
      });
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

  Future<void> _setPreferred(String pharmacyId) async {
    setState(() => _settingPreferred = true);
    try {
      await ApiService.post('/pharmacies/preferred', {'pharmacyId': pharmacyId});
      await _loadAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Preferred pharmacy updated'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _settingPreferred = false);
    }
  }

  /// Send prescription to a pharmacy — shows the contact popup then lets user
  /// call or WhatsApp the pharmacy directly.
  void _sendPrescription(
      BuildContext context, Map<String, dynamic> pharmacy) {
    final prescription = widget.prescription;
    final medName =
        prescription?['medicationName'] as String? ?? 'your prescription';
    final newDose =
        prescription?['newDosage'] as String? ?? '';
    final note = prescription?['note'] as String? ?? '';

    // Build WhatsApp message
    final message = Uri.encodeComponent(
      'Hello ${pharmacy['name']},\n\n'
      'I would like to order: *$medName* — $newDose\n'
      '${note.isNotEmpty ? 'Note: $note\n' : ''}'
      '\nSent via DiabeTrack Care',
    );

    showDialog(
      context: context,
      builder: (_) => _ContactPharmacyDialog(
        pharmacy: pharmacy,
        whatsappMessage: message,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSendMode = widget.prescription != null;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D12),
      appBar: AppBar(
        title: Text(isSendMode ? 'Send to Pharmacy' : 'Pharmacies'),
        backgroundColor: const Color(0xFF0D0D12),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: BackButton(
            color: Colors.white, onPressed: () => Navigator.pop(context)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2CB9FF)))
          : RefreshIndicator(
              onRefresh: _loadAll,
              color: const Color(0xFF2CB9FF),
              backgroundColor: const Color(0xFF1A1A24),
              child: CustomScrollView(
                slivers: [
                  // Prescription summary banner (only in send mode)
                  if (isSendMode)
                    SliverToBoxAdapter(
                        child: _buildPrescriptionBanner()),

                  // Preferred pharmacy section
                  if (_preferred != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _SectionLabel('My Preferred Pharmacy'),
                            const SizedBox(height: 10),
                            _PharmacyCard(
                              pharmacy: _preferred!,
                              isPreferred: true,
                              isSendMode: isSendMode,
                              isSettingPreferred: false,
                              onSetPreferred: _setPreferred,
                              onSend: () =>
                                  _sendPrescription(context, _preferred!),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ),
                      ),
                    ),

                  // All pharmacies list
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: _SectionLabel(
                          _pharmacies.isEmpty
                              ? 'No pharmacies listed'
                              : 'All Pharmacies (${_pharmacies.length})'),
                    ),
                  ),

                  _pharmacies.isEmpty
                      ? SliverFillRemaining(
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.local_pharmacy_outlined,
                                    color: Colors.white24, size: 64),
                                const SizedBox(height: 16),
                                const Text('No pharmacies available yet',
                                    style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 15)),
                                const SizedBox(height: 8),
                                Text(
                                  'Ask your administrator to add pharmacies.',
                                  style: TextStyle(
                                      color: Colors.white.withOpacity(0.3),
                                      fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        )
                      : SliverPadding(
                          padding: const EdgeInsets.all(16),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) {
                                final p =
                                    _pharmacies[i] as Map<String, dynamic>;
                                final isPreferred =
                                    _preferred?['_id'] == p['_id'];
                                return Padding(
                                  padding:
                                      const EdgeInsets.only(bottom: 12),
                                  child: _PharmacyCard(
                                    pharmacy: p,
                                    isPreferred: isPreferred,
                                    isSendMode: isSendMode,
                                    isSettingPreferred: _settingPreferred,
                                    onSetPreferred: _setPreferred,
                                    onSend: () =>
                                        _sendPrescription(context, p),
                                  ),
                                );
                              },
                              childCount: _pharmacies.length,
                            ),
                          ),
                        ),
                ],
              ),
            ),
    );
  }

  Widget _buildPrescriptionBanner() {
    final p = widget.prescription!;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF7F5AF0).withOpacity(0.2),
            const Color(0xFF7F5AF0).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: const Color(0xFF7F5AF0).withOpacity(0.35)),
      ),
      child: Row(
        children: [
          const Icon(Icons.description_rounded,
              color: Color(0xFF7F5AF0), size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p['medicationName'] ?? '',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                Text('New dosage: ${p['newDosage'] ?? '—'}',
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Pharmacy card
// ─────────────────────────────────────────────────────────────────────────────
class _PharmacyCard extends StatelessWidget {
  final Map<String, dynamic> pharmacy;
  final bool isPreferred;
  final bool isSendMode;
  final bool isSettingPreferred;
  final Future<void> Function(String id) onSetPreferred;
  final VoidCallback onSend;

  const _PharmacyCard({
    required this.pharmacy,
    required this.isPreferred,
    required this.isSendMode,
    required this.isSettingPreferred,
    required this.onSetPreferred,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    final id = pharmacy['_id'] as String? ?? '';
    final name = pharmacy['name'] as String? ?? '';
    final location = pharmacy['location'] as String? ?? '';
    final address = pharmacy['address'] as String? ?? '';
    final phone = pharmacy['phone'] as String? ?? '';
    final whatsapp = pharmacy['whatsapp'] as String?;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isPreferred
              ? const Color(0xFF22C55E).withOpacity(0.4)
              : Colors.white.withOpacity(0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2CB9FF).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.local_pharmacy_rounded,
                      color: Color(0xFF2CB9FF), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(name,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                          ),
                          if (isPreferred)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFF22C55E)
                                    .withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text('PREFERRED',
                                  style: TextStyle(
                                      color: Color(0xFF22C55E),
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded,
                              color: Colors.white38, size: 13),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              address.isNotEmpty ? '$location — $address' : location,
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12, height: 1),

          // Action buttons row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                // Call
                if (phone.isNotEmpty)
                  _ActionBtn(
                    icon: Icons.call_rounded,
                    label: 'Call',
                    color: const Color(0xFF22C55E),
                    onTap: () => _launch('tel:$phone'),
                  ),
                // WhatsApp
                if (whatsapp != null && whatsapp.isNotEmpty)
                  _ActionBtn(
                    icon: Icons.chat_rounded,
                    label: 'WhatsApp',
                    color: const Color(0xFF25D366),
                    onTap: () => _launch(
                        'https://wa.me/${whatsapp.replaceAll('+', '').replaceAll(' ', '')}'),
                  ),
                const Spacer(),
                // Set as preferred
                if (!isPreferred)
                  _ActionBtn(
                    icon: Icons.star_outline_rounded,
                    label: 'Set Preferred',
                    color: const Color(0xFFF59E0B),
                    onTap: isSettingPreferred
                        ? null
                        : () => onSetPreferred(id),
                  ),
                // Send prescription
                if (isSendMode)
                  _ActionBtn(
                    icon: Icons.send_rounded,
                    label: 'Send Here',
                    color: const Color(0xFF7F5AF0),
                    onTap: onSend,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Contact pharmacy dialog — shown after "Send Here" is tapped
// ─────────────────────────────────────────────────────────────────────────────
class _ContactPharmacyDialog extends StatelessWidget {
  final Map<String, dynamic> pharmacy;
  final String whatsappMessage;

  const _ContactPharmacyDialog({
    required this.pharmacy,
    required this.whatsappMessage,
  });

  @override
  Widget build(BuildContext context) {
    final name = pharmacy['name'] as String? ?? 'Pharmacy';
    final phone = pharmacy['phone'] as String? ?? '';
    final whatsapp = pharmacy['whatsapp'] as String?;
    final whatsappNum =
        whatsapp?.replaceAll('+', '').replaceAll(' ', '') ?? '';

    return Dialog(
      backgroundColor: const Color(0xFF1A1A24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2CB9FF).withOpacity(0.12),
              ),
              child: const Icon(Icons.local_pharmacy_rounded,
                  color: Color(0xFF2CB9FF), size: 32),
            ),
            const SizedBox(height: 16),
            Text('Contact $name',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
              'Your prescription has been prepared. Contact the pharmacy to arrange collection or delivery.',
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.55),
                  fontSize: 13,
                  height: 1.5),
            ),
            const SizedBox(height: 24),

            // WhatsApp button
            if (whatsappNum.isNotEmpty)
              _ContactButton(
                icon: Icons.chat_rounded,
                label: 'Message on WhatsApp',
                color: const Color(0xFF25D366),
                onTap: () async {
                  final uri = Uri.parse(
                      'https://wa.me/$whatsappNum?text=$whatsappMessage');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri,
                        mode: LaunchMode.externalApplication);
                  }
                },
              ),

            const SizedBox(height: 12),

            // Call button
            if (phone.isNotEmpty)
              _ContactButton(
                icon: Icons.call_rounded,
                label: 'Call $name',
                color: const Color(0xFF2CB9FF),
                onTap: () async {
                  final uri = Uri.parse('tel:$phone');
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri,
                        mode: LaunchMode.externalApplication);
                  }
                },
              ),

            const SizedBox(height: 16),

            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done',
                  style: TextStyle(color: Colors.white54)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Small helpers
// ─────────────────────────────────────────────────────────────────────────────
class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 15, color: onTap == null ? Colors.white24 : color),
      label: Text(label,
          style: TextStyle(
              color: onTap == null ? Colors.white24 : color, fontSize: 12)),
    );
  }
}

class _ContactButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ContactButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color.withOpacity(0.15),
          foregroundColor: color,
          elevation: 0,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: color.withOpacity(0.35)),
        ),
        icon: Icon(icon, size: 18),
        label: Text(label,
            style:
                const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold));
  }
}
