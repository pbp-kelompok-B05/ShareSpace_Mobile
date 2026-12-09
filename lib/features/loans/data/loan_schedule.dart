class LoanSchedule {
  const LoanSchedule({
    required this.locationId,
    required this.scheduleType,
    required this.scheduledTime,
    required this.notes,
  });

  final String locationId;
  final String scheduleType;
  final DateTime scheduledTime;
  final String notes;

  factory LoanSchedule.fromJson(Map<String, dynamic> json) {
    return LoanSchedule(
      locationId: json['cod_location'] as String,
      scheduleType: json['schedule_type'] as String,
      scheduledTime: DateTime.parse(json['scheduled_time'] as String),
      notes: json['notes'] as String,
    );
  }
}
