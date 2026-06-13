import 'package:flutter/material.dart';
import 'package:animate_do/animate_do.dart';
import '../../shared/services/api_service.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  List<dynamic> _contacts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ApiService.get('/emergency');
      setState(() => _contacts = data is List ? data : []);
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

  Future<void> _delete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A24),
        title: const Text('Remove Contact',
            style: TextStyle(color: Colors.white)),
        content: const Text('Remove this emergency contact?',
            style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Remove',
                  style: TextStyle(color: Color(0xFFEF4444)))),
        ],
      ),
    );
    if (confirmed == true) {
      try {
        await ApiService.delete('/emergency/$id');
        _load();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final relCtrl = TextEditingController();
    bool isPrimary = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFF1A1A24),
          title: const Text('Add Emergency Contact',
              style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _DialogField(
                    controller: nameCtrl,
                    label: 'Full Name',
                    icon: Icons.person_rounded),
                const SizedBox(height: 12),
                _DialogField(
                    controller: phoneCtrl,
                    label: 'Phone Number',
                    icon: Icons.phone_rounded,
                    keyboardType: TextInputType.phone),
                const SizedBox(height: 12),
                _DialogField(
                    controller: relCtrl,
                    label: 'Relationship',
                    icon: Icons.people_rounded),
                const SizedBox(height: 4),
                SwitchListTile(
                  value: isPrimary,
                  activeColor: const Color(0xFFEF4444),
                  onChanged: (v) => setDlg(() => isPrimary = v),
                  title: const Text('Primary contact',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel',
                    style: TextStyle(color: Colors.white54))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444)),
              onPressed: () async {
                if (nameCtrl.text.isEmpty || phoneCtrl.text.isEmpty) return;
                try {
                  await ApiService.post('/emergency', {
                    'name': nameCtrl.text.trim(),
                    'phoneNumber': phoneCtrl.text.trim(),
                    'relationship': relCtrl.text.trim(),
                    'isPrimary': isPrimary,
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  _load();
                } catch (e) {
                  if (ctx.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(e.toString()),
                          backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Text('Add', style: TextStyle(color: Colors.white)),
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
        title: const Text('Emergency Contacts'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
      ),
      floatingActionButton: FadeInRight(
        child: FloatingActionButton.extended(
          onPressed: _showAddDialog,
          backgroundColor: Theme.of(context).colorScheme.error,
          icon: const Icon(Icons.person_add_rounded, color: Colors.white),
          label: const Text('Add Contact',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: Theme.of(context).colorScheme.error))
          : RefreshIndicator(
              onRefresh: _load,
              color: Theme.of(context).colorScheme.error,
              backgroundColor: Theme.of(context).colorScheme.surface,
              child: _contacts.isEmpty
                  ? Center(
                      child: FadeIn(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.emergency_rounded,
                                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.2),
                                size: 64),
                            const SizedBox(height: 16),
                            Text('No emergency contacts added',
                                style: TextStyle(
                                    color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                                    fontSize: 16)),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _showAddDialog,
                              child: Text('Add one now',
                                  style:
                                      TextStyle(color: Theme.of(context).colorScheme.error)),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _contacts.length,
                      itemBuilder: (_, i) {
                        final c = _contacts[i] as Map<String, dynamic>;
                        final isPrimary =
                            c['isPrimary'] as bool? ?? false;
                        return FadeInUp(
                          delay: Duration(milliseconds: i * 100),
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                  color: isPrimary
                                      ? Theme.of(context).colorScheme.error.withOpacity(0.35)
                                      : Theme.of(context).dividerColor),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: Theme.of(context).colorScheme.error
                                      .withOpacity(0.15),
                                  child: Text(
                                    (c['name'] ?? '?')[0].toUpperCase(),
                                    style: TextStyle(
                                        color: Theme.of(context).colorScheme.error,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(c['name'] ?? '',
                                              style: TextStyle(
                                                  color: Theme.of(context).textTheme.bodyLarge?.color,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 15)),
                                          if (isPrimary) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Theme.of(context).colorScheme.error
                                                    .withOpacity(0.15),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              child: Text('PRIMARY',
                                                  style: TextStyle(
                                                      color: Theme.of(context).colorScheme.error,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.bold)),
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                          '${c['phoneNumber'] ?? ''} · ${c['relationship'] ?? ''}',
                                          style: TextStyle(
                                              color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                                              fontSize: 12)),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete_outline_rounded,
                                      color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4),
                                      size: 20),
                                  onPressed: () =>
                                      _delete(c['_id'] as String? ?? ''),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}

class _DialogField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;

  const _DialogField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white54),
        prefixIcon: Icon(icon, color: Colors.white38, size: 18),
        filled: true,
        fillColor: const Color(0xFF0D0D12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFFEF4444)),
        ),
      ),
    );
  }
}
