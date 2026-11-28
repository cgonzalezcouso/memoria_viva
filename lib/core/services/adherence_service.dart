import '../../config/supabase_config.dart';
import '../../shared/utils/calendar_utils.dart';
import '../constants/patient_ids.dart';
import '../models/adherence_day.dart';
import '../models/medication.dart';
import '../models/medication_intake.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class AdherenceService {
  AdherenceService(this._storage);

  final LocalCareStorage _storage;

  Future<AdherenceWeek> buildWeek({
    required String patientId,
    required List<Medication> medications,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final weekStart = today.subtract(const Duration(days: 6));
    final weekEnd = today.add(const Duration(days: 1));
    final activeMeds = medications.where((med) => med.active).toList();

    final intakes = await _fetchIntakes(
      patientId: patientId,
      from: DateKeys.day(weekStart),
      to: DateKeys.day(today),
    );
    final routines = await _fetchRoutineCounts(
      patientId: patientId,
      from: DateKeys.day(weekStart),
      to: DateKeys.day(today),
    );
    final sessions = await _fetchSessionCounts(
      patientId: patientId,
      weekStart: weekStart,
      weekEnd: weekEnd,
    );

    final days = <AdherenceDay>[];
    for (var offset = 0; offset < 7; offset++) {
      final day = weekStart.add(Duration(days: offset));
      final key = DateKeys.day(day);
      final taken = intakes
          .where((intake) => intake.intakeDate == key && intake.isTaken)
          .map((intake) => intake.medicationId)
          .toSet()
          .length;
      final routine = routines[key] ?? (completed: 0, total: 0);
      days.add(
        AdherenceDay(
          dateKey: key,
          medicationsTaken: taken,
          medicationsDue: activeMeds.length,
          routineCompleted: routine.completed,
          routineTotal: routine.total,
          cognitiveSessions: sessions[key] ?? 0,
        ),
      );
    }

    return AdherenceWeek(
      days: days,
      weekStart: weekStart,
      weekEnd: today,
    );
  }

  Future<List<MedicationIntake>> _fetchIntakes({
    required String patientId,
    required String from,
    required String to,
  }) async {
    if (patientId == PatientIds.unlinked) return const [];

    if (storesLocally(patientId)) {
      final rows = await _storage.loadJsonMaps(
        'medication_intakes:${PatientIds.local}',
      );
      return rows
          .map(MedicationIntake.fromJson)
          .where((intake) => intake.intakeDate.compareTo(from) >= 0)
          .where((intake) => intake.intakeDate.compareTo(to) <= 0)
          .toList();
    }

    try {
      final response = await SupabaseConfig.client
          .from('medication_intakes')
          .select()
          .eq('patient_id', patientId)
          .gte('intake_date', from)
          .lte('intake_date', to);
      return (response as List)
          .map((item) => MedicationIntake.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, ({int completed, int total})>> _fetchRoutineCounts({
    required String patientId,
    required String from,
    required String to,
  }) async {
    final result = <String, ({int completed, int total})>{};
    if (patientId == PatientIds.unlinked) return result;

    if (storesLocally(patientId)) {
      final start = DateTime.parse(from);
      final end = DateTime.parse(to);
      for (var day = start;
          !day.isAfter(end);
          day = day.add(const Duration(days: 1))) {
        final key = DateKeys.day(day);
        final tasks = await _storage.loadRoutineTasks(PatientIds.local, key);
        if (tasks.isEmpty) continue;
        result[key] = (
          completed: tasks.where((task) => task.isCompleted).length,
          total: tasks.length,
        );
      }
      return result;
    }

    try {
      final response = await SupabaseConfig.client
          .from('routine_tasks')
          .select('task_date, is_completed')
          .eq('patient_id', patientId)
          .gte('task_date', from)
          .lte('task_date', to);

      final totals = <String, int>{};
      final completed = <String, int>{};
      for (final raw in response as List) {
        final row = raw as Map<String, dynamic>;
        final key = row['task_date'] as String;
        totals[key] = (totals[key] ?? 0) + 1;
        if (row['is_completed'] as bool? ?? false) {
          completed[key] = (completed[key] ?? 0) + 1;
        }
      }
      for (final entry in totals.entries) {
        result[entry.key] = (
          completed: completed[entry.key] ?? 0,
          total: entry.value,
        );
      }
    } catch (_) {
      // Sin rutinas remotas.
    }
    return result;
  }

  Future<Map<String, int>> _fetchSessionCounts({
    required String patientId,
    required DateTime weekStart,
    required DateTime weekEnd,
  }) async {
    final counts = <String, int>{};
    if (patientId == PatientIds.unlinked) return counts;

    if (storesLocally(patientId)) {
      final local = await _storage.loadCognitiveSessions(PatientIds.local);
      for (final session in local) {
        if (session.completedAt.isBefore(weekStart) ||
            !session.completedAt.isBefore(weekEnd)) {
          continue;
        }
        final key = DateKeys.day(session.completedAt);
        counts[key] = (counts[key] ?? 0) + 1;
      }
      return counts;
    }

    try {
      final response = await SupabaseConfig.client
          .from('cognitive_sessions')
          .select('completed_at')
          .eq('patient_id', patientId)
          .gte('completed_at', weekStart.toUtc().toIso8601String())
          .lt('completed_at', weekEnd.toUtc().toIso8601String());

      for (final raw in response as List) {
        final completedAt =
            DateTime.parse((raw as Map)['completed_at'] as String);
        final key = DateKeys.day(completedAt);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    } catch (_) {
      // Sin sesiones remotas.
    }
    return counts;
  }
}
