class FamilyMessage {
  const FamilyMessage({
    required this.id,
    required this.patientId,
    required this.authorId,
    required this.authorName,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String patientId;
  final String authorId;
  final String authorName;
  final String body;
  final DateTime createdAt;

  factory FamilyMessage.fromJson(Map<String, dynamic> json) {
    return FamilyMessage(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      authorId: json['author_id'] as String,
      authorName: json['author_name'] as String? ?? 'Familiar',
      body: json['body'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'author_id': authorId,
      'author_name': authorName,
      'body': body,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() => {'id': id, ...toInsertJson()};
}
