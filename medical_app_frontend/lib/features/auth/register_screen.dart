import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/responsive.dart';
import '../../shared/services/auth_provider.dart';
import 'auth_service.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String _diabetesType = 'type1';
  String _role = 'patient';
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final response = await AuthService.register(
        _nameController.text.trim(),
        _emailController.text.trim(),
        _passwordController.text,
        _role == 'patient' ? _diabetesType : null,
        _role,
      );
      // Backend returns accessToken & refreshToken on success
      if (response['accessToken'] != null) {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        await authProvider.login(
          response['accessToken'],
          response['refreshToken'],
          response['user']['role'],
          response['user']['id'].toString(),
          userName: response['user']['name'] ?? '',
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Registration successful!'), backgroundColor: Colors.green),
          );
          Navigator.pushReplacementNamed(context, '/home');
        }
      } else {
        throw Exception(response['message'] ?? 'Registration failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWide = !Responsive.isMobile(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D1B2A), Color(0xFF0D0D12)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.pagePadding(context),
              vertical: 32,
            ),
            child: FadeInUp(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: Responsive.value(context,
                      mobile: 420.0, tablet: 520.0, desktop: 580.0),
                ),
                child: Form(
                  key: _formKey,
                  child: Card(
                    elevation: isWide ? 24 : 12,
                    color: Theme.of(context).colorScheme.surface,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(32)),
                    child: Padding(
                      padding: EdgeInsets.all(isWide ? 40.0 : 28.0),
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.12),
                            ),
                            child: Icon(Icons.person_add_rounded,
                                size: 36, color: Theme.of(context).colorScheme.primary),
                          ),
                          const SizedBox(height: 20),
                          Text('Create Account',
                              style: TextStyle(
                                  color: Theme.of(context).textTheme.bodyLarge?.color,
                                  fontSize: isWide ? 28.0 : 24.0,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text('Join DiabeTrack Care',
                              style: TextStyle(
                                  color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                                  fontSize: 14)),
                          const SizedBox(height: 32),
                          // On wide screens show name+email side by side
                          if (isWide)
                            Row(
                              children: [
                                Expanded(
                                  child: _buildField(
                                    controller: _nameController,
                                    label: 'Full Name',
                                    icon: Icons.person_outline_rounded,
                                    validator: (v) => v == null || v.isEmpty
                                        ? 'Name required'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: _buildField(
                                    controller: _emailController,
                                    label: 'Email',
                                    icon: Icons.email_outlined,
                                    keyboardType: TextInputType.emailAddress,
                                    validator: (v) =>
                                        v == null || !v.contains('@')
                                            ? 'Valid email required'
                                            : null,
                                  ),
                                ),
                              ],
                            )
                          else ...[
                            _buildField(
                              controller: _nameController,
                              label: 'Full Name',
                              icon: Icons.person_outline_rounded,
                              validator: (v) => v == null || v.isEmpty
                                  ? 'Name required'
                                  : null,
                            ),
                            const SizedBox(height: 16),
                            _buildField(
                              controller: _emailController,
                              label: 'Email',
                              icon: Icons.email_outlined,
                              keyboardType: TextInputType.emailAddress,
                              validator: (v) =>
                                  v == null || !v.contains('@')
                                      ? 'Valid email required'
                                      : null,
                            ),
                          ],
                          const SizedBox(height: 16),
                          _buildField(
                            controller: _passwordController,
                            label: 'Password',
                            icon: Icons.lock_outline_rounded,
                            obscure: _obscurePassword,
                            suffixIcon: IconButton(
                              icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_rounded
                                      : Icons.visibility_rounded,
                                  color: Colors.white38),
                              onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                            ),
                            validator: (v) => v == null || v.length < 6
                                ? 'Password must be at least 6 characters'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          // Role selection first
                          _buildDropdown<String>(
                            value: _role,
                            label: 'Role',
                            icon: Icons.badge_rounded,
                            items: const [
                              DropdownMenuItem(value: 'patient', child: Text('Patient')),
                              DropdownMenuItem(value: 'doctor', child: Text('Doctor')),
                            ],
                            onChanged: (v) => setState(() => _role = v!),
                          ),
                          const SizedBox(height: 16),
                          // Only show diabetes type if patient
                          if (_role == 'patient') ...[
                            _buildDropdown<String>(
                              value: _diabetesType,
                              label: 'Diabetes Type',
                              icon: Icons.bloodtype_rounded,
                              items: const [
                                DropdownMenuItem(value: 'type1', child: Text('Type 1 Diabetes')),
                                DropdownMenuItem(value: 'type2', child: Text('Type 2 Diabetes')),
                              ],
                              onChanged: (v) => setState(() => _diabetesType = v!),
                            ),
                            const SizedBox(height: 16),
                          ],
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _register,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF22C55E),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30)),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white))
                                  : const Text('Register',
                                      style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold)),
                            ),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Already have an account? ',
                                  style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6))),
                              GestureDetector(
                                onTap: () => Navigator.pushReplacement(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const LoginScreen())),
                                child: Text('Login',
                                    style: TextStyle(
                                        color: Theme.of(context).colorScheme.primary,
                                        fontWeight: FontWeight.bold)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)),
      prefixIcon: Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4), size: 20),
      filled: true,
      fillColor: Theme.of(context).scaffoldBackgroundColor,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Theme.of(context).dividerColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Theme.of(context).dividerColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
      ),
      errorStyle: TextStyle(color: Theme.of(context).colorScheme.error),
    );
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscure,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      decoration: _inputDeco(label, icon).copyWith(suffixIcon: suffixIcon),
      validator: validator,
    );
  }

  Widget _buildDropdown<T>({
    required T value,
    required String label,
    required IconData icon,
    required List<DropdownMenuItem<T>> items,
    required void Function(T?) onChanged,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      dropdownColor: Theme.of(context).colorScheme.surface,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      decoration: _inputDeco(label, icon),
      items: items,
      onChanged: onChanged,
    );
  }
}
