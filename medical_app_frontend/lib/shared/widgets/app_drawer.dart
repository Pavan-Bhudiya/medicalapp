import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme_provider.dart';
import '../../core/utils/responsive.dart';
import '../../features/activity/activity_screen.dart';
import '../../features/doctors/doctor_list_screen.dart';
import '../../features/doctors/patient_list_screen.dart';
import '../../features/doctors/assign_patient_screen.dart';
import '../../features/emergency/emergency_contacts_screen.dart';
import '../../features/glucose/glucose_screen.dart';
import '../../features/meals/meal_list_screen.dart';
import '../../features/medication/medication_screen.dart';
import '../../features/pharmacy/pharmacy_screen.dart';
import '../../features/prescription/prescription_screen.dart';
import '../../features/reports/report_screen.dart';
import '../../features/mfa/mfa_setup_screen.dart';
import '../../features/auth/auth_service.dart';

class AppDrawer extends StatelessWidget {
  final String role;

  const AppDrawer({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    final isDoctor = role == 'doctor';
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDark = themeProvider.isDarkMode;

    return Drawer(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // ── Header ──────────────────────────────────────────────────────
          Container(
            width: double.infinity,
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 20,
              left: 20,
              right: 20,
              bottom: 20,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                ),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (isDoctor
                                ? const Color(0xFF2CB9FF)
                                : const Color(0xFF22C55E))
                            .withOpacity(0.15),
                      ),
                      child: Icon(
                        isDoctor
                            ? Icons.local_hospital_rounded
                            : Icons.person_rounded,
                        color: isDoctor
                            ? const Color(0xFF2CB9FF)
                            : const Color(0xFF22C55E),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DiabeTrack Care',
                            style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: (isDoctor
                                      ? const Color(0xFF2CB9FF)
                                      : const Color(0xFF22C55E))
                                  .withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              role.toUpperCase(),
                              style: TextStyle(
                                color: isDoctor
                                    ? const Color(0xFF2CB9FF)
                                    : const Color(0xFF22C55E),
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Theme Toggle
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark
                      ? Colors.white.withOpacity(0.05)
                      : Colors.black.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                            size: 18,
                            color: isDark ? Colors.amber[300] : Colors.orange[400],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isDark ? 'Dark Mode' : 'Light Mode',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).textTheme.bodyMedium?.color,
                            ),
                          ),
                        ],
                      ),
                      Switch(
                        value: isDark,
                        onChanged: (val) => themeProvider.toggleTheme(),
                        activeColor: const Color(0xFF7F5AF0),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Menu items ───────────────────────────────────────────────────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                _DrawerItem(
                  icon: Icons.monitor_heart_rounded,
                  label: 'Glucose',
                  color: const Color(0xFFEF4444),
                  onTap: () => _nav(context, const GlucoseScreen()),
                ),
                _DrawerItem(
                  icon: Icons.restaurant_rounded,
                  label: 'Meals',
                  color: const Color(0xFF22C55E),
                  onTap: () => _nav(context, const MealListScreen()),
                ),
                _DrawerItem(
                  icon: Icons.directions_run_rounded,
                  label: 'Activities',
                  color: const Color(0xFFFB923C),
                  onTap: () => _nav(context, const ActivityScreen()),
                ),
                _DrawerItem(
                  icon: Icons.medication_liquid_rounded,
                  label: 'Medications',
                  color: const Color(0xFFA78BFA),
                  onTap: () => _nav(context, const MedicationScreen()),
                ),
                _DrawerItem(
                  icon: Icons.description_rounded,
                  label: 'Prescriptions',
                  color: const Color(0xFF7F5AF0),
                  onTap: () => _nav(context, const PrescriptionScreen()),
                ),
                _DrawerItem(
                  icon: Icons.local_pharmacy_rounded,
                  label: 'Pharmacies',
                  color: const Color(0xFF2CB9FF),
                  onTap: () => _nav(context, const PharmacyScreen()),
                ),
                _DrawerItem(
                  icon: Icons.analytics_rounded,
                  label: 'Reports',
                  color: const Color(0xFF7F5AF0),
                  onTap: () => _nav(context, const ReportScreen()),
                ),
                _DrawerItem(
                  icon: Icons.emergency_rounded,
                  label: 'Emergency Contacts',
                  color: const Color(0xFFEF4444),
                  onTap: () =>
                      _nav(context, const EmergencyContactsScreen()),
                ),
                _DrawerItem(
                  icon: Icons.shield_rounded,
                  label: 'Two-Factor Auth',
                  color: isDark ? Colors.white38 : Colors.black38,
                  onTap: () => _nav(context, const MfaSetupScreen()),
                ),

                // ── Role-specific ──────────────────────────────────────
                if (isDoctor) ...[
                  const _DrawerDivider(label: 'Doctor Tools'),
                  _DrawerItem(
                    icon: Icons.people_rounded,
                    label: 'My Patients',
                    color: const Color(0xFF2CB9FF),
                    onTap: () =>
                        _nav(context, const PatientListScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.person_add_rounded,
                    label: 'Assign Patient',
                    color: const Color(0xFF22C55E),
                    onTap: () =>
                        _nav(context, const AssignPatientScreen()),
                  ),
                  _DrawerItem(
                    icon: Icons.description_rounded,
                    label: 'Write Prescription',
                    color: const Color(0xFF7F5AF0),
                    onTap: () => _nav(
                      context,
                      const PrescriptionScreen(isDoctorView: true),
                    ),
                  ),
                ],

                if (!isDoctor) ...[
                  const _DrawerDivider(label: 'My Care Team'),
                  _DrawerItem(
                    icon: Icons.local_hospital_rounded,
                    label: 'My Doctor',
                    color: const Color(0xFF2CB9FF),
                    onTap: () =>
                        _nav(context, const DoctorListScreen()),
                  ),
                ],
              ],
            ),
          ),

          // ── Download & Logout ──────────────────────────────────────────
          Container(
            decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(color: Theme.of(context).dividerColor)),
            ),
            child: Column(
              children: [
                if (kIsWeb)
                  _DrawerItem(
                    icon: Icons.download_rounded,
                    label: Responsive.isMobile(context)
                        ? 'Download Android APK'
                        : Responsive.isTablet(context)
                            ? 'Download Tablet App'
                            : 'Download Windows App',
                    color: const Color(0xFF6366F1),
                    onTap: () async {
                      String url = '';
                      if (Responsive.isMobile(context)) {
                        url = 'https://your-hosting.com/app-mobile-release.apk';
                      } else if (Responsive.isTablet(context)) {
                        url = 'https://your-hosting.com/app-tablet-release.apk';
                      } else {
                        url = 'https://your-hosting.com/app-windows-setup.exe';
                      }

                      final uri = Uri.parse(url);
                      if (await canLaunchUrl(uri)) {
                        await launchUrl(uri, mode: LaunchMode.externalApplication);
                      } else {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Download link not available yet.')),
                          );
                        }
                      }
                    },
                  ),
                _DrawerItem(
                  icon: Icons.logout_rounded,
                  label: 'Logout',
                  color: const Color(0xFFEF4444),
                  onTap: () async {
                    await AuthService.logout();
                    if (context.mounted) {
                      Navigator.pushNamedAndRemoveUntil(
                          context, '/login', (_) => false);
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _nav(BuildContext context, Widget screen) {
    Navigator.pop(context);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      title: Text(
        label,
        style: TextStyle(
          color: Theme.of(context).textTheme.bodyMedium?.color,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _DrawerDivider extends StatelessWidget {
  final String label;
  const _DrawerDivider({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: Text(
        label.toUpperCase(),
        style: TextStyle(
          color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.5),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}
