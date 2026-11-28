import 'appointment.dart';
import 'daily_note.dart';
import 'medication.dart';
import 'medication_intake.dart';
import 'routine_task.dart';

class DaySummary {
  const DaySummary({
    required this.date,
    required this.tasks,
    required this.medications,
    required this.intakes,
    required this.appointments,
    required this.notes,
    required this.cognitiveSessionsCount,
  });

  final DateTime date;
  final List<RoutineTask> tasks;
  final List<Medication> medications;
  final List<MedicationIntake> intakes;
  final List<Appointment> appointments;
  final List<DailyNote> notes;
  final int cognitiveSessionsCount;
}
