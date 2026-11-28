class SleepEntry {
  const SleepEntry({
    required this.id,
    required this.patientId,
    required this.sleepDate,
    required this.quality,
    this.bedtime,
    this.wakeTime,
    required this.createdAt,
  });

  final String id;
  final String patientId;
  final String sleepDate;
  final String quality;
  final String? bedtime;
  final String? wakeTime;
  final DateTime createdAt;

  String get qualityLabel => switch (quality) {
        'bien' => 'Bien',
        'mal' => 'Mal',
        _ => 'Regular',
      };

  factory SleepEntry.fromJson(Map<String, dynamic> json) {
    return SleepEntry(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      sleepDate: json['sleep_date'] as String,
      quality: json['quality'] as String,
      bedtime: json['bedtime'] as String?,
      wakeTime: json['wake_time'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toUpsertJson() {
    return {
      'patient_id': patientId,
      'sleep_date': sleepDate,
      'quality': quality,
      'bedtime': bedtime,
      'wake_time': wakeTime,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() => {'id': id, ...toUpsertJson()};
}
