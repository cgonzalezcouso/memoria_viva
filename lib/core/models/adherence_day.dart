class AdherenceDay {
  const AdherenceDay({
    required this.dateKey,
    required this.medicationsTaken,
    required this.medicationsDue,
    required this.routineCompleted,
    required this.routineTotal,
    required this.cognitiveSessions,
  });

  final String dateKey;
  final int medicationsTaken;
  final int medicationsDue;
  final int routineCompleted;
  final int routineTotal;
  final int cognitiveSessions;

  bool get hasMedicationData => medicationsDue > 0;
  bool get hasRoutineData => routineTotal > 0;

  double get medicationRatio =>
      medicationsDue == 0 ? 0 : medicationsTaken / medicationsDue;

  double get routineRatio =>
      routineTotal == 0 ? 0 : routineCompleted / routineTotal;
}

class AdherenceWeek {
  const AdherenceWeek({
    required this.days,
    required this.weekStart,
    required this.weekEnd,
  });

  final List<AdherenceDay> days;
  final DateTime weekStart;
  final DateTime weekEnd;

  int get totalSessions =>
      days.fold(0, (sum, day) => sum + day.cognitiveSessions);

  int get medicationsTaken =>
      days.fold(0, (sum, day) => sum + day.medicationsTaken);

  int get medicationsDue =>
      days.fold(0, (sum, day) => sum + day.medicationsDue);

  int get routineCompleted =>
      days.fold(0, (sum, day) => sum + day.routineCompleted);

  int get routineTotal =>
      days.fold(0, (sum, day) => sum + day.routineTotal);
}
