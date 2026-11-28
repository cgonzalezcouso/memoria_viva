class HydrationLog {
  const HydrationLog({
    required this.id,
    required this.patientId,
    required this.logDate,
    required this.glasses,
    required this.updatedAt,
  });

  final String id;
  final String patientId;
  final String logDate;
  final int glasses;
  final DateTime updatedAt;

  HydrationLog copyWith({int? glasses, DateTime? updatedAt}) {
    return HydrationLog(
      id: id,
      patientId: patientId,
      logDate: logDate,
      glasses: glasses ?? this.glasses,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory HydrationLog.fromJson(Map<String, dynamic> json) {
    return HydrationLog(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      logDate: json['log_date'] as String,
      glasses: json['glasses'] as int? ?? 0,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toUpsertJson() {
    return {
      'patient_id': patientId,
      'log_date': logDate,
      'glasses': glasses,
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() => {'id': id, ...toUpsertJson()};
}
