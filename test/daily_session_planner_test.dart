import 'package:flutter_test/flutter_test.dart';
import 'package:memoria_viva/core/models/cognitive_activity_type.dart';
import 'package:memoria_viva/core/models/cognitive_session.dart';
import 'package:memoria_viva/core/services/daily_session_planner.dart';

void main() {
  test('sin sesiones elige una actividad general según el día', () {
    final suggestion = DailySessionPlanner.suggest(
      const [],
      now: DateTime(2026, 1, 1),
    );

    expect(suggestion.activityType, CognitiveActivityType.general.first);
    expect(suggestion.reason, contains('Todavía no'));
  });

  test('prioriza la actividad con peor puntuación', () {
    final yesterday = DateTime(2026, 3, 1, 10);
    final sessions = [
      for (final type in CognitiveActivityType.general)
        CognitiveSession(
          id: type,
          patientId: 'p1',
          activityType: type,
          score: type == CognitiveActivityType.memoria ? 20 : 90,
          durationSeconds: 60,
          completedAt: yesterday,
        ),
    ];

    final suggestion = DailySessionPlanner.suggest(
      sessions,
      now: DateTime(2026, 3, 2, 9),
    );

    expect(suggestion.activityType, CognitiveActivityType.memoria);
    expect(suggestion.reason, contains('peor'));
  });
}
