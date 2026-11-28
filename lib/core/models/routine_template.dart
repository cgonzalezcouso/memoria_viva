class RoutineTemplate {
  const RoutineTemplate({
    required this.id,
    required this.patientId,
    required this.title,
    required this.scheduledTime,
    this.notes,
    this.daysOfWeek = const [1, 2, 3, 4, 5, 6, 7],
    this.active = true,
  });

  final String id;
  final String patientId;
  final String title;
  final String scheduledTime;
  final String? notes;
  final List<int> daysOfWeek;
  final bool active;

  static const dayLabels = {
    1: 'L',
    2: 'M',
    3: 'X',
    4: 'J',
    5: 'V',
    6: 'S',
    7: 'D',
  };

  String get daysLabel {
    final sorted = [...daysOfWeek]..sort();
    return sorted.map((day) => dayLabels[day] ?? '').where((label) => label.isNotEmpty).join(' ');
  }

  factory RoutineTemplate.fromJson(Map<String, dynamic> json) {
    return RoutineTemplate(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      title: json['title'] as String,
      scheduledTime: json['scheduled_time'] as String,
      notes: json['notes'] as String?,
      daysOfWeek: _parseDays(json['days_of_week']),
      active: json['active'] as bool? ?? true,
    );
  }

  static List<int> _parseDays(dynamic raw) {
    if (raw is List) {
      return raw.map((day) => (day as num).toInt()).toList();
    }
    if (raw is String) {
      return RegExp(r'\d+')
          .allMatches(raw)
          .map((match) => int.parse(match.group(0)!))
          .toList();
    }
    return const [1, 2, 3, 4, 5, 6, 7];
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'title': title,
      'scheduled_time': scheduledTime,
      'notes': notes,
      'days_of_week': daysOfWeek,
      'active': active,
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      ...toInsertJson(),
    };
  }
}
