import '../models/cognitive_difficulty.dart';
import '../models/cognitive_session.dart';

class AdaptiveDifficultySuggestion {
  const AdaptiveDifficultySuggestion({
    required this.recommended,
    required this.reason,
  });

  final CognitiveDifficulty recommended;
  final String reason;
}

abstract final class AdaptiveDifficultyService {
  static const autoKey = 'adaptive_difficulty_enabled';

  static AdaptiveDifficultySuggestion? suggest({
    required CognitiveDifficulty current,
    required List<CognitiveSession> recentSessions,
  }) {
    final recent = [...recentSessions]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    final sample = recent.take(3).toList();
    if (sample.length < 3) return null;

    final average =
        sample.fold<int>(0, (sum, item) => sum + item.score) / sample.length;

    if (average < 45 && current != CognitiveDifficulty.suave) {
      final next = current == CognitiveDifficulty.intenso
          ? CognitiveDifficulty.medio
          : CognitiveDifficulty.suave;
      return AdaptiveDifficultySuggestion(
        recommended: next,
        reason:
            'Las últimas sesiones han sido difíciles. Prueba el nivel ${next.label}.',
      );
    }

    if (average > 85 && current != CognitiveDifficulty.intenso) {
      final next = current == CognitiveDifficulty.suave
          ? CognitiveDifficulty.medio
          : CognitiveDifficulty.intenso;
      return AdaptiveDifficultySuggestion(
        recommended: next,
        reason:
            'Las últimas sesiones van muy bien. Puedes probar el nivel ${next.label}.',
      );
    }

    return null;
  }
}
