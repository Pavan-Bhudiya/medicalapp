import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../../shared/services/api_service.dart';

class AddMealScreen extends StatefulWidget {
  const AddMealScreen({super.key});

  @override
  State<AddMealScreen> createState() => _AddMealScreenState();
}

class _AddMealScreenState extends State<AddMealScreen> {
  final _formKey = GlobalKey<FormState>();
  final _foodNameCtrl = TextEditingController();
  final _carbsCtrl = TextEditingController();
  final _caloriesCtrl = TextEditingController();
  final _glucoseImpactCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _mealType = 'breakfast';
  bool _loading = false;
  bool _autoUpdateGlucose = true;
  XFile? _imageFile;
  Uint8List? _imageBytes;
  final _picker = ImagePicker();

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageFile = pickedFile;
        _imageBytes = bytes;
        _loading = true;
      });
      // Actual AI Analysis
      await _analyzeMeal(bytes);
    }
  }

  Future<void> _analyzeMeal(Uint8List bytes) async {
    try {
      final base64Image = base64Encode(bytes);

      final response = await ApiService.post('/meals/analyze', {
        'imageBase64': base64Image,
      });

      if (mounted) {
        setState(() {
          _foodNameCtrl.text = response['foodName']?.toString() ?? "";
          _carbsCtrl.text = response['carbsEstimate']?.toString() ?? "0";
          _caloriesCtrl.text = response['calories']?.toString() ?? "0";
          _glucoseImpactCtrl.text = response['estimatedGlucoseImpact']?.toString() ?? "0";
          _notesCtrl.text = response['notes']?.toString() ?? "";
          _loading = false;
        });
      }
    } catch (e, stack) {
      debugPrint('AI Analysis Error: $e');
      debugPrint('Stacktrace: $stack');
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('AI Analysis failed: $e'), backgroundColor: Colors.orange),
        );
      }
    }
  }
  @override
  void dispose() {
    _foodNameCtrl.dispose();
    _carbsCtrl.dispose();
    _caloriesCtrl.dispose();
    _glucoseImpactCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ApiService.post('/meals', {
        'foodName': _foodNameCtrl.text.trim(),
        'carbsEstimate': double.tryParse(_carbsCtrl.text) ?? 0,
        'calories': double.tryParse(_caloriesCtrl.text) ?? 0,
        'estimatedGlucoseImpact': double.tryParse(_glucoseImpactCtrl.text) ?? 0,
        'autoUpdateGlucose': _autoUpdateGlucose,
        'notes': _notesCtrl.text.trim(),
        'mealType': _mealType,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Meal logged!'),
            backgroundColor: Color(0xFF22C55E),
          ),
        );
        Navigator.pop(context, true);
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Add Meal'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Theme.of(context).textTheme.bodyLarge?.color,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image Picker Section
              Center(
                child: GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: double.infinity,
                    height: 180,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Theme.of(context).dividerColor),
                      image: _imageBytes != null
                          ? DecorationImage(image: MemoryImage(_imageBytes!), fit: BoxFit.cover)
                          : null,
                    ),
                    child: _imageBytes == null
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo_rounded, size: 40, color: Theme.of(context).colorScheme.primary),
                              const SizedBox(height: 8),
                              const Text('Upload photo for AI analysis', style: TextStyle(color: Colors.white54)),
                            ],
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              if (_loading && _imageBytes != null)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                        SizedBox(width: 12),
                        Text('AI is analyzing your meal...', style: TextStyle(color: Colors.blueAccent)),
                      ],
                    ),
                  ),
                ),
              _buildField(
                controller: _foodNameCtrl,
                label: 'Food Name',
                icon: Icons.fastfood_rounded,
                validator: (v) =>
                    v == null || v.isEmpty ? 'Food name is required' : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildField(
                      controller: _carbsCtrl,
                      label: 'Carbs (g)',
                      icon: Icons.grain_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildField(
                      controller: _caloriesCtrl,
                      label: 'Calories',
                      icon: Icons.local_fire_department_rounded,
                      keyboardType: TextInputType.number,
                      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildField(
                controller: _glucoseImpactCtrl,
                label: 'Predicted Glucose Impact (mg/dL)',
                icon: Icons.bloodtype_rounded,
                keyboardType: TextInputType.number,
                validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Auto-update Glucose Log', style: TextStyle(color: Colors.white70, fontSize: 14)),
                subtitle: const Text('Sync AI predicted impact to your daily records', style: TextStyle(color: Colors.white38, fontSize: 12)),
                value: _autoUpdateGlucose,
                activeColor: const Color(0xFF22C55E),
                contentPadding: EdgeInsets.zero,
                onChanged: (v) => setState(() => _autoUpdateGlucose = v),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _mealType,
                dropdownColor: Theme.of(context).colorScheme.surface,
                style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
                decoration: _inputDecoration('Meal Type', Icons.schedule_rounded),
                items: const [
                  DropdownMenuItem(value: 'breakfast', child: Text('Breakfast')),
                  DropdownMenuItem(value: 'lunch', child: Text('Lunch')),
                  DropdownMenuItem(value: 'dinner', child: Text('Dinner')),
                  DropdownMenuItem(value: 'snack', child: Text('Snack')),
                ],
                onChanged: (v) => setState(() => _mealType = v!),
              ),
              const SizedBox(height: 16),
              _buildField(
                controller: _notesCtrl,
                label: 'Notes (optional)',
                icon: Icons.notes_rounded,
                maxLines: 3,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22C55E),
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
                      : const Text('Save Meal',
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

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color),
      decoration: _inputDecoration(label, icon),
      validator: validator,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)),
      prefixIcon: Icon(icon, color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.4), size: 20),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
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
    );
  }
}
