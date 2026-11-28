import 'package:flutter_test/flutter_test.dart';
import 'package:memoria_viva/core/models/cognitive_difficulty.dart';
import 'package:memoria_viva/core/models/cognitive_session.dart';
import 'package:memoria_viva/core/services/adaptive_difficulty_service.dart';

void main() {
  CognitiveSession session(int score, {required DateTime at}) {
    return CognitiveSession(
      id: 's-$score-${at.millisecondsSinceEpoch}',
      patientId: 'local',
      activityType: 'memoria',
      score: score,
      durationSeconds: 120,
      completedAt: at,
    );
  }

  test('sugiere bajar el nivel tras puntuaciones bajas', () {
    final now = DateTime(2026, 3, 20, 10);
    final suggestion = AdaptiveDifficultyService.suggest(
      current: CognitiveDifficulty.medio,
      recentSessions: [
        session(20, at: now),
        session(30, at: now.subtract(const Duration(days: 1))),
        session(40, at: now.subtract(const Duration(days: 2))),
      ],
    );

    expect(suggestion, isNotNull);
    expect(suggestion!.recommended, CognitiveDifficulty.suave);
  });

  test('sugiere subir el nivel tras puntuaciones altas', () {
    final now = DateTime(2026, 3, 20, 10);
    final suggestion = AdaptiveDifficultyService.suggest(
      current: CognitiveDifficulty.medio,
      recentSessions: [
        session(90, at: now),
        session(95, at: now.subtract(const Duration(days: 1))),
        session(88, at: now.subtract(const Duration(days: 2))),
      ],
    );

    expect(suggestion, isNotNull);
    expect(suggestion!.recommended, CognitiveDifficulty.intenso);
  });

  test('no sugiere con menos de tres sesiones', () {
    final now = DateTime(2026, 3, 20, 10);
    final suggestion = AdaptiveDifficultyService.suggest(
      current: CognitiveDifficulty.medio,
      recentSessions: [
        session(90, at: now),
        session(95, at: now.subtract(const Duration(days: 1))),
      ],
    );

    expect(suggestion, isNull);
  });
}
