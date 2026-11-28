class MedicationIntake {
  const MedicationIntake({
    required this.id,
    required this.medicationId,
    required this.patientId,
    required this.intakeDate,
    required this.status,
    required this.recordedAt,
  });

  final String id;
  final String medicationId;
  final String patientId;
  final String intakeDate;
  final String status;
  final DateTime recordedAt;

  bool get isTaken => status == 'taken';

  factory MedicationIntake.fromJson(Map<String, dynamic> json) {
    return MedicationIntake(
      id: json['id'] as String,
      medicationId: json['medication_id'] as String,
      patientId: json['patient_id'] as String,
      intakeDate: json['intake_date'] as String,
      status: json['status'] as String? ?? 'taken',
      recordedAt: DateTime.parse(json['recorded_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'medication_id': medicationId,
      'patient_id': patientId,
      'intake_date': intakeDate,
      'status': status,
      'recorded_at': recordedAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      ...toInsertJson(),
    };
  }
}
