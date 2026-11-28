class CareAlert {
  const CareAlert({
    required this.id,
    required this.patientId,
    required this.alertType,
    required this.message,
    required this.alertDate,
    required this.dedupeKey,
    required this.createdAt,
    this.readAt,
  });

  final String id;
  final String patientId;
  final String alertType;
  final String message;
  final String alertDate;
  final String dedupeKey;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  CareAlert copyWith({DateTime? readAt}) {
    return CareAlert(
      id: id,
      patientId: patientId,
      alertType: alertType,
      message: message,
      alertDate: alertDate,
      dedupeKey: dedupeKey,
      createdAt: createdAt,
      readAt: readAt ?? this.readAt,
    );
  }

  factory CareAlert.fromJson(Map<String, dynamic> json) {
    return CareAlert(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      alertType: json['alert_type'] as String,
      message: json['message'] as String,
      alertDate: json['alert_date'] as String,
      dedupeKey: json['dedupe_key'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      readAt: json['read_at'] == null
          ? null
          : DateTime.parse(json['read_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'alert_type': alertType,
      'message': message,
      'alert_date': alertDate,
      'dedupe_key': dedupeKey,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      ...toInsertJson(),
      'read_at': readAt?.toUtc().toIso8601String(),
    };
  }
}
