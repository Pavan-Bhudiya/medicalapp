class DoctorPatient {
  final String id;
  final String doctorId;
  final String patientId;
  final String doctorName;
  final String patientName;
  final DateTime sinceDate;

  DoctorPatient({
    required this.id,
    required this.doctorId,
    required this.patientId,
    required this.doctorName,
    required this.patientName,
    required this.sinceDate,
  });

  factory DoctorPatient.fromJson(Map<String, dynamic> json) => DoctorPatient(
    id: json['_id'],
    doctorId: json['doctorId']['_id'] ?? json['doctorId'],
    patientId: json['patientId']['_id'] ?? json['patientId'],
    doctorName: json['doctorId']['name'] ?? '',
    patientName: json['patientId']['name'] ?? '',
    sinceDate: DateTime.parse(json['sinceDate']),
  );
}