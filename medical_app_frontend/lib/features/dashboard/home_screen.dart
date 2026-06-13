import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:animate_do/animate_do.dart';
import '../../core/utils/responsive.dart';
import '../../shared/services/api_service.dart';
import '../../shared/services/auth_provider.dart';
import '../../shared/widgets/app_drawer.dart';
import '../../features/glucose/glucose_screen.dart';
import '../../features/meals/meal_list_screen.dart';
import '../../features/activity/activity_screen.dart';
import '../../features/medication/medication_screen.dart';
import '../../features/doctors/patient_list_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  Map<String, dynamic>? _latestGlucose;
  List<dynamic> _medications = [];
  List<dynamic> _recentMeals = [];
  List<dynamic> _recentActivities = [];
  List<dynamic> _recentPatients = [];
  Map<String, dynamic>? _doctor;

  bool _isLoading = true;
  String? _error;

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchAll());
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  List<dynamic> _alerts = [];
  int _unreadCount = 0;

  Future<void> _fetchAlerts() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final data = await ApiService.get('/alerts/${auth.userId}');
      if (mounted) {
        setState(() {
          _alerts = data is List ? data : [];
          _unreadCount = _alerts.where((a) => a['isRead'] == false).length;
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchAll() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final userId = auth.userId;
    final role = auth.role;

    try {
      _fetchAlerts(); // Fetch alerts in parallel
      if (role == 'patient') {
        final results = await Future.wait([
          ApiService.get('/glucose/$userId').catchError((_) => <dynamic>[]),
          ApiService.get('/medications/$userId').catchError((_) => <dynamic>[]),
          ApiService.get('/meals/$userId').catchError((_) => <dynamic>[]),
          ApiService.get('/activities/$userId').catchError((_) => <dynamic>[]),
          ApiService.get('/doctors/patient/$userId/doctor')
              .catchError((_) => null),
        ]);
        final glucoseList = results[0] is List ? results[0] as List : [];
        final meds = results[1] is List ? results[1] as List : [];
        final meals = results[2] is List ? results[2] as List : [];
        final activities = results[3] is List ? results[3] as List : [];
        setState(() {
          _latestGlucose = glucoseList.isNotEmpty
              ? glucoseList.first as Map<String, dynamic>
              : null;
          _medications = meds.take(3).toList();
          _recentMeals = meals.take(2).toList();
          _recentActivities = activities.take(2).toList();
          _doctor =
              results[4] is Map ? results[4] as Map<String, dynamic> : null;
        });
      } else {
        final patients =
            await ApiService.get('/doctors/$userId/patients').catchError(
          (_) => <dynamic>[],
        );
        setState(() {
          _recentPatients = patients is List ? patients.take(5).toList() : [];
        });
      }
      _fadeCtrl.forward(from: 0);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Build
  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final role = auth.role;
    final userName = auth.userName.isNotEmpty ? auth.userName : 'User';
    final drawer = AppDrawer(role: role);

    final bodyContent = SafeArea(
      child: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF2CB9FF)))
          : RefreshIndicator(
              onRefresh: _fetchAll,
              color: const Color(0xFF2CB9FF),
              backgroundColor: const Color(0xFF1A1A24),
              child: CustomScrollView(
                slivers: [
                  _buildAppBar(context, userName, role),
                  SliverToBoxAdapter(
                    child: FadeTransition(
                      opacity: _fadeAnim,
                      child: ResponsiveCenter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            if (_error != null) _buildErrorBanner(),
                            if (role == 'patient')
                              _buildPatientContent(context)
                            else
                              _buildDoctorContent(context, userName),
                            const SizedBox(height: 24),
                            _buildSectionLabel('Quick Actions'),
                            const SizedBox(height: 12),
                            _buildQuickActions(role),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );

    // On desktop show persistent side nav; on mobile/tablet use drawer
    if (Responsive.showSideNav(context)) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: Row(
          children: [
            SizedBox(width: 260, child: drawer),
            VerticalDivider(
                width: 1, thickness: 1, color: Theme.of(context).dividerColor),
            Expanded(child: bodyContent),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      drawer: drawer,
      body: bodyContent,
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Patient layout — single col on mobile, two-col on tablet+
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPatientContent(BuildContext context) {
    final isWide = !Responsive.isMobile(context);

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeInDown(duration: const Duration(milliseconds: 400), child: _buildGlucoseBanner()),
        const SizedBox(height: 24),
        FadeInUp(delay: const Duration(milliseconds: 100), child: _buildSectionLabel('Quick Stats')),
        const SizedBox(height: 12),
        FadeInUp(delay: const Duration(milliseconds: 200), child: _buildStatsGrid(context)),
        const SizedBox(height: 24),
        FadeInUp(delay: const Duration(milliseconds: 300), child: _buildSectionLabel('Medications Today')),
        const SizedBox(height: 12),
        FadeInUp(delay: const Duration(milliseconds: 400), child: _buildMedicationCards()),
      ],
    );

    final rightCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeInUp(delay: const Duration(milliseconds: 100), child: _buildSectionLabel('Recent Activity')),
        const SizedBox(height: 12),
        FadeInUp(delay: const Duration(milliseconds: 200), child: _buildActivityCards()),
        if (_doctor != null) ...[
          const SizedBox(height: 24),
          FadeInUp(delay: const Duration(milliseconds: 300), child: _buildSectionLabel('Your Doctor')),
          const SizedBox(height: 12),
          FadeInUp(delay: const Duration(milliseconds: 400), child: _buildDoctorCard()),
        ],
      ],
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: leftCol),
          const SizedBox(width: 24),
          Expanded(flex: 2, child: rightCol),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leftCol,
        const SizedBox(height: 24),
        rightCol,
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Doctor layout — single col on mobile, two-col on tablet+
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildDoctorContent(BuildContext context, String userName) {
    final isWide = !Responsive.isMobile(context);

    final banner = FadeInDown(duration: const Duration(milliseconds: 400), child: _buildDoctorWelcomeBanner(userName));
    final patientSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeInUp(delay: const Duration(milliseconds: 100), child: _buildSectionLabel('Your Patients')),
        const SizedBox(height: 12),
        FadeInUp(delay: const Duration(milliseconds: 200), child: _buildPatientList()),
      ],
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                banner,
                const SizedBox(height: 24),
                patientSection,
              ],
            ),
          ),
          const SizedBox(width: 24),
          // Right panel — placeholder for future doctor stats
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionLabel('Patient Overview'),
                const SizedBox(height: 12),
                _buildDoctorStatsGrid(context),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        banner,
        const SizedBox(height: 24),
        patientSection,
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // App bar
  // ─────────────────────────────────────────────────────────────────────────
  SliverAppBar _buildAppBar(
      BuildContext context, String userName, String role) {
    final showMenu = !Responsive.showSideNav(context);
    return SliverAppBar(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      surfaceTintColor: Colors.transparent,
      pinned: true,
      floating: false,
      expandedHeight: 110,
      automaticallyImplyLeading: false,
      leading: showMenu
          ? Builder(
              builder: (ctx) => IconButton(
                icon: Icon(Icons.menu_rounded, color: Theme.of(context).textTheme.bodyLarge?.color),
                onPressed: () => Scaffold.of(ctx).openDrawer(),
              ),
            )
          : null,
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.notifications_outlined, color: Theme.of(context).textTheme.bodyLarge?.color?.withOpacity(0.7)),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                );
                _fetchAlerts(); // Refresh count when coming back
              },
            ),
            if (_unreadCount > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                  child: Text(
                    '$_unreadCount',
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          padding: EdgeInsets.fromLTRB(
              Responsive.pagePadding(context), 0,
              Responsive.pagePadding(context), 12),
          alignment: Alignment.bottomLeft,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_greeting(),
                  style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.7),
                      fontSize: 14)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      userName,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        fontSize: Responsive.value(context,
                            mobile: 22.0, tablet: 26.0, desktop: 28.0),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  _RoleBadge(role: role),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Error banner
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildErrorBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_rounded,
              color: Color(0xFFEF4444), size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Could not load some data. Pull to refresh.',
              style: TextStyle(
                  color: const Color(0xFFEF4444).withOpacity(0.9),
                  fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Glucose banner
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildGlucoseBanner() {
    final level = _latestGlucose?['level'] as int?;
    final type = _latestGlucose?['type'] as String? ?? '';

    Color statusColor;
    String statusLabel;
    IconData statusIcon;

    if (level == null) {
      statusColor = const Color(0xFF6B7280);
      statusLabel = 'No reading yet';
      statusIcon = Icons.add_chart_rounded;
    } else if (level < 70) {
      statusColor = const Color(0xFFEF4444);
      statusLabel = 'LOW — Check immediately';
      statusIcon = Icons.arrow_downward_rounded;
    } else if (level > 180) {
      statusColor = const Color(0xFFF59E0B);
      statusLabel = 'HIGH — Take action';
      statusIcon = Icons.arrow_upward_rounded;
    } else {
      statusColor = const Color(0xFF22C55E);
      statusLabel = 'In range';
      statusIcon = Icons.check_circle_rounded;
    }

    return GestureDetector(
      onTap: () => _push(const GlucoseScreen()),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              statusColor.withOpacity(0.25),
              statusColor.withOpacity(0.08),
            ],
          ),
          border: Border.all(color: statusColor.withOpacity(0.35)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Latest Glucose',
                      style: TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        level?.toString() ?? '—',
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          height: 1,
                        ),
                      ),
                      if (level != null) ...[
                        const SizedBox(width: 6),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text('mg/dL',
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 14)),
                        ),
                      ],
                    ],
                  ),
                  if (type.isNotEmpty)
                    Text(type.replaceAll('_', ' ').toUpperCase(),
                        style: TextStyle(
                            color: statusColor.withOpacity(0.7),
                            fontSize: 11,
                            letterSpacing: 1)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 14),
                      const SizedBox(width: 4),
                      Text(statusLabel,
                          style: TextStyle(
                              color: statusColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Icon(Icons.chevron_right_rounded,
                    color: Colors.white24, size: 20),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Stats grid — column count adapts to screen width
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildStatsGrid(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 640
            ? 4
            : width >= 480
                ? 3
                : 2;
        const extent = 112.0;
        final pendingMeds =
            _medications.where((m) => m['status'] == 'pending').length;
        final todayActivity = _recentActivities.isNotEmpty
            ? (_recentActivities.first['caloriesBurned'] ?? 0)
            : 0;
        final mealCount = _recentMeals.length;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: cols,
          mainAxisExtent: extent,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            _StatCard(
              label: 'Medications',
              value: '$pendingMeds pending',
              icon: Icons.medication_liquid_rounded,
              accentColor: const Color(0xFFA78BFA),
              onTap: () => _push(const MedicationScreen()),
            ),
            _StatCard(
              label: 'Calories Burned',
              value: '$todayActivity kcal',
              icon: Icons.local_fire_department_rounded,
              accentColor: const Color(0xFFFB923C),
              onTap: () => _push(const ActivityScreen()),
            ),
            _StatCard(
              label: 'Meals Logged',
              value: '$mealCount today',
              icon: Icons.restaurant_rounded,
              accentColor: const Color(0xFF22C55E),
              onTap: () => _push(MealListScreen()),
            ),
            _StatCard(
              label: 'Activities',
              value: '${_recentActivities.length} logged',
              icon: Icons.directions_run_rounded,
              accentColor: const Color(0xFF2CB9FF),
              onTap: () => _push(const ActivityScreen()),
            ),
          ],
        );
      },
    );
  }

  // Doctor overview stats
  Widget _buildDoctorStatsGrid(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 520
            ? 3
            : width >= 280
                ? 2
                : 1;
        const extent = 112.0;

        return GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: cols,
          mainAxisExtent: extent,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          children: [
            _StatCard(
              label: 'Total Patients',
              value: '${_recentPatients.length}',
              icon: Icons.people_rounded,
              accentColor: const Color(0xFF2CB9FF),
              onTap: () => _push(const PatientListScreen()),
            ),
            _StatCard(
              label: 'Type 1',
              value:
                  '${_recentPatients.where((p) => p['diabetesType'] == 'type1').length}',
              icon: Icons.monitor_heart_rounded,
              accentColor: const Color(0xFFEF4444),
              onTap: () => _push(const PatientListScreen()),
            ),
            _StatCard(
              label: 'Type 2',
              value:
                  '${_recentPatients.where((p) => p['diabetesType'] == 'type2').length}',
              icon: Icons.bloodtype_rounded,
              accentColor: const Color(0xFFF59E0B),
              onTap: () => _push(const PatientListScreen()),
            ),
          ],
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Medication cards
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildMedicationCards() {
    if (_medications.isEmpty) {
      return _EmptyCard(
        message: 'No medications added yet',
        onTap: () => _push(const MedicationScreen()),
      );
    }
    return Column(
      children: _medications.map((m) {
        final status = m['status'] as String? ?? 'pending';
        final Color statusColor;
        switch (status) {
          case 'taken':
            statusColor = const Color(0xFF22C55E);
            break;
          case 'missed':
            statusColor = const Color(0xFFEF4444);
            break;
          default:
            statusColor = const Color(0xFFF59E0B);
        }
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A24),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFA78BFA).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.medication_rounded,
                    color: Color(0xFFA78BFA), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m['name'] ?? '',
                        style: TextStyle(
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    Text(m['dosage'] ?? '',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(status.toUpperCase(),
                    style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Activity cards
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildActivityCards() {
    if (_recentActivities.isEmpty) {
      return _EmptyCard(
        message: 'No activities logged yet',
        onTap: () => _push(const ActivityScreen()),
      );
    }
    return Column(
      children: _recentActivities.map((a) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A24),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Theme.of(context).dividerColor),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: const Color(0xFFFB923C).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.directions_run_rounded,
                    color: Color(0xFFFB923C), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text((a['type'] ?? '').toString().toUpperCase(),
                        style: TextStyle(
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    Text(
                        '${a['duration'] ?? 0} min · ${a['intensity'] ?? ''} intensity',
                        style: const TextStyle(
                            color: Colors.white54, fontSize: 12)),
                  ],
                ),
              ),
              Text('${a['caloriesBurned'] ?? 0} kcal',
                  style: const TextStyle(
                      color: Color(0xFFFB923C),
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Doctor card
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildDoctorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Theme.of(context).dividerColor),

      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: const Color(0xFF2CB9FF).withOpacity(0.15),
            child: const Icon(Icons.local_hospital_rounded,
                color: Color(0xFF2CB9FF)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_doctor!['name'] ?? 'Doctor',
                    style: TextStyle(
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        fontWeight: FontWeight.bold,
                        fontSize: 15)),
                if (_doctor!['email'] != null)
                  Text(_doctor!['email'],
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Doctor welcome banner
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildDoctorWelcomeBanner(String name) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF2CB9FF).withOpacity(0.2),
            const Color(0xFF2CB9FF).withOpacity(0.05),
          ],
        ),
        border:
            Border.all(color: const Color(0xFF2CB9FF).withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.local_hospital_rounded,
              color: Color(0xFF2CB9FF), size: 36),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Dr. $name',
                    style: TextStyle(
                        color: Theme.of(context).textTheme.bodyLarge?.color,
                        fontWeight: FontWeight.bold,
                        fontSize: 18)),
                Text(
                  '${_recentPatients.length} patient(s) assigned',
                  style:
                      const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Patient list (doctor view)
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildPatientList() {
    if (_recentPatients.isEmpty) {
      return _EmptyCard(
        message: 'No patients assigned yet',
        onTap: () => _push(const PatientListScreen()),
      );
    }
    return Column(
      children: _recentPatients.map((p) {
        return GestureDetector(
          onTap: () => _push(const PatientListScreen()),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A24),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor:
                      const Color(0xFF2CB9FF).withOpacity(0.15),
                  child: Text(
                    (p['name'] ?? '?')[0].toUpperCase(),
                    style: const TextStyle(
                        color: Color(0xFF2CB9FF),
                        fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(p['name'] ?? '',
                          style: TextStyle(
                              color: Theme.of(context).textTheme.bodyLarge?.color,
                              fontWeight: FontWeight.w600,
                              fontSize: 14)),
                      Text(p['diabetesType'] ?? '',
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: Colors.white24),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Quick actions — Wrap adapts to any width automatically
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildQuickActions(String role) {
    final actions = role == 'patient'
        ? [
            _QuickAction(
              icon: Icons.add_chart_rounded,
              label: 'Log Glucose',
              color: const Color(0xFFEF4444),
              onTap: () => _push(const GlucoseScreen()),
            ),
            _QuickAction(
              icon: Icons.fastfood_rounded,
              label: 'Add Meal',
              color: const Color(0xFF22C55E),
              onTap: () => _push(MealListScreen()),
            ),
            _QuickAction(
              icon: Icons.directions_run_rounded,
              label: 'Log Activity',
              color: const Color(0xFFFB923C),
              onTap: () => _push(const ActivityScreen()),
            ),
            _QuickAction(
              icon: Icons.medication_rounded,
              label: 'Medications',
              color: const Color(0xFFA78BFA),
              onTap: () => _push(const MedicationScreen()),
            ),
          ]
        : [
            _QuickAction(
              icon: Icons.people_rounded,
              label: 'My Patients',
              color: const Color(0xFF2CB9FF),
              onTap: () => _push(const PatientListScreen()),
            ),
            _QuickAction(
              icon: Icons.add_chart_rounded,
              label: 'Log Glucose',
              color: const Color(0xFFEF4444),
              onTap: () => _push(const GlucoseScreen()),
            ),
          ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = Responsive.isMobile(context);
        const spacing = 10.0;
        final columns = isMobile ? 2 : (constraints.maxWidth / 150).floor().clamp(2, 4);
        final tileWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: actions
              .map(
                (a) => SizedBox(
                  width: tileWidth,
                  child: _QuickActionTile(action: a),
                ),
              )
              .toList(),
        );
      },
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Helpers
  // ─────────────────────────────────────────────────────────────────────────
  Widget _buildSectionLabel(String label) {
    return Text(label,
        style: TextStyle(
            color: Theme.of(context).textTheme.titleLarge?.color,
            fontSize: 17,
            fontWeight: FontWeight.bold));
  }

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFF1A1A24),
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning,';
    if (h < 17) return 'Good afternoon,';
    return 'Good evening,';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final isDoctor = role == 'doctor';
    final color =
        isDoctor ? const Color(0xFF2CB9FF) : const Color(0xFF22C55E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(role.toUpperCase(),
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: accentColor, size: 16),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.color
                          ?.withOpacity(0.7),
                      fontSize: 10,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  final VoidCallback onTap;

  const _EmptyCard({required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Theme.of(context).dividerColor),
        ),
        child: Column(
          children: [
            Icon(Icons.add_circle_outline_rounded,
                color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.3),
                size: 30),
            const SizedBox(height: 8),
            Text(message,
                style: TextStyle(
                    color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
                    fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class _QuickActionTile extends StatelessWidget {
  final _QuickAction action;
  const _QuickActionTile({required this.action});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: action.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: action.color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: action.color.withOpacity(0.25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(action.icon, color: action.color, size: 24),
            const SizedBox(height: 8),
            Text(
              action.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: action.color.withOpacity(0.9),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
