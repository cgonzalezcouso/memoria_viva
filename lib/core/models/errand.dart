class Errand {
  const Errand({
    required this.id,
    required this.patientId,
    required this.title,
    required this.isDone,
    this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String patientId;
  final String title;
  final bool isDone;
  final String? createdBy;
  final DateTime createdAt;

  Errand copyWith({bool? isDone}) {
    return Errand(
      id: id,
      patientId: patientId,
      title: title,
      isDone: isDone ?? this.isDone,
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }

  factory Errand.fromJson(Map<String, dynamic> json) {
    return Errand(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      title: json['title'] as String,
      isDone: json['is_done'] as bool? ?? false,
      createdBy: json['created_by'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'title': title,
      'is_done': isDone,
      'created_by': createdBy,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() => {'id': id, ...toInsertJson()};
}
