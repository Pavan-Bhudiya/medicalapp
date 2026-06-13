import 'package:flutter/material.dart';
import '../../shared/services/api_service.dart';

class AddActivityScreen extends StatefulWidget {
  const AddActivityScreen({super.key});

  @override
  State<AddActivityScreen> createState() => _AddActivityScreenState();
}

class _AddActivityScreenState extends State<AddActivityScreen> {
  final _formKey = GlobalKey<FormState>();
  String _type = 'walk';
  int _duration = 30;
  String _intensity = 'medium';
  int _caloriesBurned = 120;
  bool _loading = false;

  final Map<String, int> _calorieRates = {'walk': 4, 'run': 10, 'gym': 6};

  void _updateCalories() {
    final rate = _calorieRates[_type] ?? 5;
    setState(() => _caloriesBurned = rate * _duration);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ApiService.post('/activities', {
        'type': _type,
        'duration': _duration,
        'intensity': _intensity,
        'caloriesBurned': _caloriesBurned,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Activity logged!'),
              backgroundColor: Color(0xFF22C55E)),
        );
        Navigator.pop(context, true);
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
        title: const Text('Log Activity'),
        backgroundColor: const Color(0xFF0D0D12),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: BackButton(
            color: Colors.white, onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Activity type selector
              const _Label('Activity Type'),
              const SizedBox(height: 8),
              _buildTypeSelector(),
              const SizedBox(height: 24),

              // Duration
              const _Label('Duration (minutes)'),
              const SizedBox(height: 8),
              TextFormField(
                initialValue: _duration.toString(),
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.white),
                decoration: _inputDeco('e.g. 30', Icons.timer_rounded),
                onChanged: (v) {
                  _duration = int.tryParse(v) ?? 0;
                  _updateCalories();
                },
                validator: (v) =>
                    v == null || int.tryParse(v) == null || int.parse(v) <= 0
                        ? 'Enter a valid duration'
                        : null,
              ),
              const SizedBox(height: 24),

              // Intensity
              const _Label('Intensity'),
              const SizedBox(height: 8),
              _buildIntensitySelector(),
              const SizedBox(height: 24),

              // Calories estimate
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFB923C).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: const Color(0xFFFB923C).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.local_fire_department_rounded,
                        color: Color(0xFFFB923C), size: 24),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Estimated calories burned',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 13)),
                    ),
                    Text('$_caloriesBurned kcal',
                        style: const TextStyle(
                            color: Color(0xFFFB923C),
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFB923C),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Save Activity',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    const types = [
      ('walk', 'Walk', Icons.directions_walk_rounded),
      ('run', 'Run', Icons.directions_run_rounded),
      ('gym', 'Gym', Icons.fitness_center_rounded),
    ];
    return Row(
      children: types.map((t) {
        final selected = _type == t.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() => _type = t.$1);
              _updateCalories();
            },
            child: Container(
              margin: EdgeInsets.only(right: t.$1 == 'gym' ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFFB923C).withOpacity(0.15)
                    : const Color(0xFF1A1A24),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? const Color(0xFFFB923C).withOpacity(0.6)
                      : Colors.white.withOpacity(0.06),
                ),
              ),
              child: Column(
                children: [
                  Icon(t.$3,
                      color: selected
                          ? const Color(0xFFFB923C)
                          : Colors.white38,
                      size: 22),
                  const SizedBox(height: 4),
                  Text(t.$2,
                      style: TextStyle(
                          color: selected
                              ? const Color(0xFFFB923C)
                              : Colors.white54,
                          fontSize: 12,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.normal)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildIntensitySelector() {
    const levels = [
      ('low', 'Low', Color(0xFF22C55E)),
      ('medium', 'Medium', Color(0xFFF59E0B)),
      ('high', 'High', Color(0xFFEF4444)),
    ];
    return Row(
      children: levels.map((l) {
        final selected = _intensity == l.$1;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _intensity = l.$1),
            child: Container(
              margin: EdgeInsets.only(right: l.$1 == 'high' ? 0 : 8),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: selected ? l.$3.withOpacity(0.15) : const Color(0xFF1A1A24),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? l.$3.withOpacity(0.6)
                      : Colors.white.withOpacity(0.06),
                ),
              ),
              child: Text(l.$2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: selected ? l.$3 : Colors.white54,
                      fontSize: 13,
                      fontWeight:
                          selected ? FontWeight.bold : FontWeight.normal)),
            ),
          ),
        );
      }).toList(),
    );
  }

  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Colors.white24),
      prefixIcon: Icon(icon, color: Colors.white38, size: 20),
      filled: true,
      fillColor: const Color(0xFF1A1A24),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFFB923C)),
      ),
      errorStyle: const TextStyle(color: Color(0xFFEF4444)),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: const TextStyle(
            color: Colors.white54,
            fontSize: 13,
            fontWeight: FontWeight.w500));
  }
}
