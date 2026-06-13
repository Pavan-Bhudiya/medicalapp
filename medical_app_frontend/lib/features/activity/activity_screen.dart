import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../shared/services/api_service.dart';
import '../../models/activity.dart';
import 'add_activity_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  List<Activity> _activities = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadActivities();
  }

  Future<void> _loadActivities() async {
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id') ?? '';
      final data = await ApiService.get('/activities/$userId');
      setState(() {
        _activities =
            (data as List).map((j) => Activity.fromJson(j)).toList();
      });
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
        title: const Text('Activities'),
        backgroundColor: const Color(0xFF0D0D12),
        foregroundColor: Colors.white,
        leading: Navigator.canPop(context)
            ? BackButton(color: Colors.white, onPressed: () => Navigator.pop(context))
            : null,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddActivityScreen()),
          );
          if (result == true) _loadActivities();
        },
        backgroundColor: const Color(0xFFFB923C),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Add Activity',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFFFB923C)))
          : RefreshIndicator(
              onRefresh: _loadActivities,
              color: const Color(0xFFFB923C),
              backgroundColor: const Color(0xFF1A1A24),
              child: _activities.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.directions_run_rounded,
                              color: Colors.white24, size: 64),
                          const SizedBox(height: 16),
                          const Text('No activities yet',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 16)),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const AddActivityScreen()),
                              );
                              if (result == true) _loadActivities();
                            },
                            child: const Text('Log your first activity',
                                style: TextStyle(color: Color(0xFFFB923C))),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _activities.length,
                      itemBuilder: (_, i) {
                        final a = _activities[i];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1A1A24),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: Colors.white.withOpacity(0.06)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: _getColor(a.type).withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(_getIcon(a.type),
                                    color: _getColor(a.type), size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(a.type.toUpperCase(),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14)),
                                    const SizedBox(height: 4),
                                    Text(
                                        '${a.duration} min · ${a.intensity} intensity',
                                        style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 12)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${a.caloriesBurned} kcal',
                                      style: const TextStyle(
                                          color: Color(0xFFFB923C),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13)),
                                  Text(_formatDate(a.createdAt),
                                      style: const TextStyle(
                                          color: Colors.white38,
                                          fontSize: 11)),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'walk':
        return Icons.directions_walk_rounded;
      case 'run':
        return Icons.directions_run_rounded;
      case 'gym':
        return Icons.fitness_center_rounded;
      default:
        return Icons.sports_score_rounded;
    }
  }

  Color _getColor(String type) {
    switch (type) {
      case 'walk':
        return const Color(0xFF22C55E);
      case 'run':
        return const Color(0xFFFB923C);
      case 'gym':
        return const Color(0xFFA78BFA);
      default:
        return Colors.grey;
    }
  }

  String _formatDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
}
