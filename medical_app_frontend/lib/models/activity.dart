class Activity {
  final String id;
  final String type; // 'walk', 'run', 'gym'
  final int duration; // minutes
  final String intensity; // 'low', 'medium', 'high'
  final int caloriesBurned;
  final DateTime createdAt;

  Activity({
    required this.id,
    required this.type,
    required this.duration,
    required this.intensity,
    required this.caloriesBurned,
    required this.createdAt,
  });

  factory Activity.fromJson(Map<String, dynamic> json) => Activity(
        id: json['_id'],
        type: json['type'],
        duration: json['duration'],
        intensity: json['intensity'] ?? 'medium',
        caloriesBurned: json['caloriesBurned'] ?? 0,
        createdAt: DateTime.parse(json['createdAt']),
      );
}