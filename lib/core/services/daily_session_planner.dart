import '../models/cognitive_activity_type.dart';
import '../models/cognitive_session.dart';
import '../../shared/utils/calendar_utils.dart';

class DailySessionSuggestion {
  const DailySessionSuggestion({
    required this.activityType,
    required this.reason,
  });

  final String activityType;
  final String reason;
}

abstract final class DailySessionPlanner {
  static DailySessionSuggestion suggest(
    List<CognitiveSession> sessions, {
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final doneToday = sessions
        .where((session) => DateKeys.isSameDay(session.completedAt, clock))
        .map((session) => session.activityType)
        .toSet();

    final pool = CognitiveActivityType.general;
    final pending = [
      for (final type in pool)
        if (!doneToday.contains(type)) type,
    ];
    final candidates = pending.isEmpty ? pool : pending;
    final alreadyPracticedToday = pending.isEmpty;

    final untried = [
      for (final type in candidates)
        if (_average(sessions, type) == null) type,
    ];

    if (untried.isNotEmpty) {
      final start = DateTime(clock.year, 1, 1);
      final index = clock.difference(start).inDays % untried.length;
      return DailySessionSuggestion(
        activityType: untried[index],
        reason: alreadyPracticedToday
            ? 'Hoy ya hay práctica hecha. Esta actividad todavía no la habías probado.'
            : 'Todavía no la has practicado. Es un buen comienzo para hoy.',
      );
    }

    final ranked = [...candidates]..sort((a, b) {
        final byScore = _average(sessions, a)!.compareTo(_average(sessions, b)!);
        if (byScore != 0) return byScore;
        return a.compareTo(b);
      });

    return DailySessionSuggestion(
      activityType: ranked.first,
      reason: alreadyPracticedToday
          ? 'Hoy ya hay práctica hecha. Esta es un repaso corto.'
          : 'Conviene repasarla: es de las que han salido peor.',
    );
  }

  static double? _average(List<CognitiveSession> sessions, String type) {
    final scores = [
      for (final session in sessions)
        if (session.activityType == type) session.score,
    ];
    if (scores.isEmpty) return null;
    final total = scores.fold<int>(0, (sum, score) => sum + score);
    return total / scores.length;
  }
}
