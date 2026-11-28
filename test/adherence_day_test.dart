import 'package:flutter_test/flutter_test.dart';
import 'package:memoria_viva/core/models/adherence_day.dart';

void main() {
  test('ratios diarios calculan proporciones', () {
    const day = AdherenceDay(
      dateKey: '2026-11-28',
      medicationsTaken: 1,
      medicationsDue: 2,
      routineCompleted: 3,
      routineTotal: 4,
      cognitiveSessions: 1,
    );

    expect(day.medicationRatio, 0.5);
    expect(day.routineRatio, 0.75);
    expect(day.hasMedicationData, isTrue);
    expect(day.hasRoutineData, isTrue);
  });

  test('semana agrega totales', () {
    final week = AdherenceWeek(
      weekStart: DateTime(2026, 11, 22),
      weekEnd: DateTime(2026, 11, 28),
      days: const [
        AdherenceDay(
          dateKey: '2026-11-27',
          medicationsTaken: 1,
          medicationsDue: 2,
          routineCompleted: 2,
          routineTotal: 4,
          cognitiveSessions: 1,
        ),
        AdherenceDay(
          dateKey: '2026-11-28',
          medicationsTaken: 2,
          medicationsDue: 2,
          routineCompleted: 4,
          routineTotal: 4,
          cognitiveSessions: 0,
        ),
      ],
    );

    expect(week.medicationsTaken, 3);
    expect(week.medicationsDue, 4);
    expect(week.routineCompleted, 6);
    expect(week.routineTotal, 8);
    expect(week.totalSessions, 1);
  });
}
