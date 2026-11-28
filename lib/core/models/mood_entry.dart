class MoodEntry {
  const MoodEntry({
    required this.id,
    required this.patientId,
    required this.entryDate,
    required this.mood,
    this.note,
    required this.createdAt,
  });

  final String id;
  final String patientId;
  final String entryDate;
  final int mood;
  final String? note;
  final DateTime createdAt;

  static const labels = {
    1: 'Mal',
    2: 'Regular',
    3: 'Normal',
    4: 'Bien',
    5: 'Muy bien',
  };

  static const emojis = {
    1: '😞',
    2: '😕',
    3: '😐',
    4: '🙂',
    5: '😄',
  };

  String get label => labels[mood] ?? 'Normal';
  String get emoji => emojis[mood] ?? '😐';

  factory MoodEntry.fromJson(Map<String, dynamic> json) {
    return MoodEntry(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      entryDate: json['entry_date'] as String,
      mood: json['mood'] as int,
      note: json['note'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toUpsertJson() {
    return {
      'patient_id': patientId,
      'entry_date': entryDate,
      'mood': mood,
      'note': note,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() => {'id': id, ...toUpsertJson()};
}
