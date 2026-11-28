class DailyNote {
  const DailyNote({
    required this.id,
    required this.patientId,
    required this.authorId,
    required this.authorName,
    required this.body,
    required this.noteDate,
    required this.createdAt,
  });

  final String id;
  final String patientId;
  final String authorId;
  final String authorName;
  final String body;
  final String noteDate;
  final DateTime createdAt;

  factory DailyNote.fromJson(Map<String, dynamic> json) {
    return DailyNote(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      authorId: json['author_id'] as String,
      authorName: json['author_name'] as String? ?? 'Familiar',
      body: json['body'] as String,
      noteDate: json['note_date'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'author_id': authorId,
      'author_name': authorName,
      'body': body,
      'note_date': noteDate,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      ...toInsertJson(),
    };
  }
}
