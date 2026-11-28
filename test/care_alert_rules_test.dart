import 'package:flutter_test/flutter_test.dart';
import 'package:memoria_viva/core/services/care_alert_rules.dart';

void main() {
  test('no avisa antes de la media hora de margen', () {
    final drafts = buildCareAlertDrafts(
      now: DateTime(2026, 11, 28, 9, 20),
      dateKey: '2026-11-28',
      medications: [
        (id: 'med-1', name: 'Pastilla', scheduledTime: '09:00'),
      ],
      takenMedicationIds: const {},
      completedTasks: 0,
      totalTasks: 4,
    );

    expect(drafts, isEmpty);
  });

  test('avisa de una toma sin confirmar y de la rutina a última hora', () {
    final drafts = buildCareAlertDrafts(
      now: DateTime(2026, 11, 28, 18, 5),
      dateKey: '2026-11-28',
      medications: [
        (id: 'med-1', name: 'Pastilla', scheduledTime: '09:00'),
        (id: 'med-2', name: 'Cena', scheduledTime: '20:00'),
      ],
      takenMedicationIds: const {},
      completedTasks: 1,
      totalTasks: 4,
    );

    expect(drafts.map((draft) => draft.dedupeKey), [
      'med:med-1:2026-11-28',
      'routine:2026-11-28',
    ]);
  });

  test('una toma confirmada no genera aviso', () {
    final drafts = buildCareAlertDrafts(
      now: DateTime(2026, 11, 28, 12),
      dateKey: '2026-11-28',
      medications: [
        (id: 'med-1', name: 'Pastilla', scheduledTime: '09:00'),
      ],
      takenMedicationIds: const {'med-1'},
      completedTasks: 4,
      totalTasks: 4,
    );

    expect(drafts, isEmpty);
  });
}
