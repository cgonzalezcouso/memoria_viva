class CareAlertDraft {
  const CareAlertDraft({
    required this.alertType,
    required this.message,
    required this.dedupeKey,
  });

  final String alertType;
  final String message;
  final String dedupeKey;
}

List<CareAlertDraft> buildCareAlertDrafts({
  required DateTime now,
  required String dateKey,
  required List<({String id, String name, String scheduledTime})> medications,
  required Set<String> takenMedicationIds,
  required int completedTasks,
  required int totalTasks,
  List<({String id, String title, DateTime scheduledAt})> appointments =
      const [],
}) {
  final drafts = <CareAlertDraft>[];

  for (final medication in medications) {
    if (takenMedicationIds.contains(medication.id)) continue;
    if (!isMedicationOverdue(medication.scheduledTime, now)) continue;
    drafts.add(
      CareAlertDraft(
        alertType: 'medication_missed',
        dedupeKey: 'med:${medication.id}:$dateKey',
        message:
            'Sin confirmación de ${medication.name} (${medication.scheduledTime}).',
      ),
    );
  }

  if (now.hour >= 18 && totalTasks > 0 && completedTasks * 2 < totalTasks) {
    drafts.add(
      CareAlertDraft(
        alertType: 'routine_incomplete',
        dedupeKey: 'routine:$dateKey',
        message: 'La rutina de hoy va por $completedTasks de $totalTasks.',
      ),
    );
  }

  final startOfToday = DateTime(now.year, now.month, now.day);
  final endWindow = startOfToday.add(const Duration(days: 2));
  for (final appointment in appointments) {
    final when = appointment.scheduledAt.toLocal();
    if (when.isBefore(startOfToday) || !when.isBefore(endWindow)) continue;
    final clock =
        '${when.hour.toString().padLeft(2, '0')}:${when.minute.toString().padLeft(2, '0')}';
    final isTomorrow = when.day != now.day;
    drafts.add(
      CareAlertDraft(
        alertType: 'appointment_tomorrow',
        dedupeKey: 'appt:${appointment.id}:$dateKey',
        message: isTomorrow
            ? 'Mañana a las $clock: ${appointment.title}.'
            : 'Hoy a las $clock: ${appointment.title}.',
      ),
    );
  }

  return drafts;
}

bool isMedicationOverdue(String scheduledTime, DateTime now) {
  final parts = scheduledTime.split(':');
  if (parts.length != 2) return false;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return false;
  final due = DateTime(now.year, now.month, now.day, hour, minute)
      .add(const Duration(minutes: 30));
  return !now.isBefore(due);
}
