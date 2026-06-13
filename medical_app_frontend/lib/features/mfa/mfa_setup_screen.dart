import 'package:flutter/material.dart';
import '../../shared/services/api_service.dart';
import '../../shared/widgets/loading_button.dart';

class MfaSetupScreen extends StatefulWidget {
  const MfaSetupScreen({super.key});

  @override
  State<MfaSetupScreen> createState() => _MfaSetupScreenState();
}

class _MfaSetupScreenState extends State<MfaSetupScreen> {
  bool _mfaEnabled = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadMfaStatus();
  }

  Future<void> _loadMfaStatus() async {
    // fetch current MFA status from backend
    try {
      final res = await ApiService.get('/auth/mfa/status');
      setState(() => _mfaEnabled = res['enabled']);
    } catch (e) {}
  }

  Future<void> _toggleMfa() async {
    setState(() => _loading = true);
    try {
      if (!_mfaEnabled) {
        // Enable MFA: send verification code
        await ApiService.post('/auth/mfa/enable', {});
        // Show dialog to enter code
        _showCodeDialog();
      } else {
        await ApiService.post('/auth/mfa/disable', {});
        setState(() => _mfaEnabled = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('MFA disabled')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showCodeDialog() {
    final codeController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify Email'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('A verification code has been sent to your email.'),
            const SizedBox(height: 16),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(labelText: '6-digit code'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final code = codeController.text.trim();
              if (code.length != 6) return;
              try {
                await ApiService.post('/auth/mfa/verify-enable', {'code': code});
                setState(() => _mfaEnabled = true);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('MFA enabled successfully')));
                  Navigator.pop(ctx);
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
              }
            },
            child: const Text('Verify'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Multi-Factor Authentication')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: const Text('Enable MFA'),
              subtitle: const Text('Receive a code via email to verify your identity on login.'),
              value: _mfaEnabled,
              onChanged: (_) => _toggleMfa(),
            ),
            const SizedBox(height: 20),
            if (_mfaEnabled)
              const Card(
                color: Colors.green,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('MFA is active. You will need a code from your email to log in.'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}