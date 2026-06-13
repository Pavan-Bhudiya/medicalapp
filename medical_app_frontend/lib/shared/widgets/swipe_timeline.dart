import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class SwipeTimelineScreen extends StatefulWidget {
  const SwipeTimelineScreen({super.key});

  @override
  State<SwipeTimelineScreen> createState() => _SwipeTimelineScreenState();
}

class _SwipeTimelineScreenState extends State<SwipeTimelineScreen> {
  List<dynamic> _glucoseEntries = [];
  List<dynamic> _mealEntries = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id') ?? ''; // store on login
    final glucose = await ApiService.get('/glucose/$userId');
    final meals = await ApiService.get('/meals/$userId');
    setState(() {
      _glucoseEntries = glucose;
      _mealEntries = meals;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Combine and sort by timestamp
    final all = [..._glucoseEntries, ..._mealEntries]..sort((a,b) => b['createdAt'].compareTo(a['createdAt']));
    return Scaffold(
      appBar: AppBar(title: const Text('Swipe Timeline')),
      body: ListView.builder(
        itemCount: all.length,
        itemBuilder: (context, index) {
          final item = all[index];
          final isGlucose = item.containsKey('level');
          return Dismissible(
            key: Key(item['_id']),
            onDismissed: (direction) async {
              await ApiService.delete(isGlucose ? '/glucose/${item['_id']}' : '/meals/${item['_id']}');
              setState(() => all.removeAt(index));
            },
            background: Container(color: Colors.red, alignment: Alignment.centerLeft, child: const Icon(Icons.delete)),
            child: ListTile(
              title: Text(isGlucose ? 'Glucose: ${item['level']} mg/dL' : item['foodName']),
              subtitle: Text(isGlucose ? item['type'] : '${item['carbsEstimate']}g carbs'),
              trailing: Text(DateTime.parse(item['createdAt']).toLocal().toString().substring(0,16)),
            ),
          );
        },
      ),
    );
  }
}