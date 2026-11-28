import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import '../models/appointment.dart';
import '../models/care_alert.dart';
import '../models/medication.dart';
import '../models/medication_intake.dart';
import '../models/routine_task.dart';
import '../../shared/utils/calendar_utils.dart';
import 'care_alert_rules.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class CareAlertService {
  CareAlertService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();
  static const _notifiedKey = 'care_alert_notified_ids';

  Future<List<CareAlert>> fetchRecent({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];

    final alerts = await _load(patientId);
    alerts.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (alerts.length <= 40) return alerts;
    return alerts.sublist(0, 40);
  }

  Future<List<CareAlert>> unseenUnread(List<CareAlert> alerts) async {
    final unread = alerts.where((alert) => alert.isUnread).toList();
    if (unread.isEmpty) return const [];
    final seen = await _storage.loadStringList(_notifiedKey);
    return unread.where((alert) => !seen.contains(alert.id)).toList();
  }

  Future<void> rememberNotified(List<CareAlert> alerts) async {
    if (alerts.isEmpty) return;
    final seen = await _storage.loadStringList(_notifiedKey);
    final merged = {...seen, ...alerts.map((alert) => alert.id)}.toList();
    final capped = merged.length > 200
        ? merged.sublist(merged.length - 200)
        : merged;
    await _storage.saveStringList(_notifiedKey, capped);
  }

  Future<List<CareAlert>> evaluate({
    required String patientId,
    required List<Medication> medications,
    required List<MedicationIntake> intakes,
    required List<RoutineTask> tasks,
    List<Appointment> appointments = const [],
    DateTime? now,
  }) async {
    if (patientId == PatientIds.unlinked) return const [];

    final clock = now ?? DateTime.now();
    final dateKey = DateKeys.day(clock);
    final takenIds = intakes
        .where((intake) => intake.isTaken && intake.intakeDate == dateKey)
        .map((intake) => intake.medicationId)
        .toSet();
    final drafts = buildCareAlertDrafts(
      now: clock,
      dateKey: dateKey,
      medications: [
        for (final medication in medications.where((item) => item.active))
          (
            id: medication.id,
            name: medication.name,
            scheduledTime: medication.scheduledTime,
          ),
      ],
      takenMedicationIds: takenIds,
      completedTasks: tasks.where((task) => task.isCompleted).length,
      totalTasks: tasks.length,
      appointments: [
        for (final item in appointments.where((a) => a.isPending))
          (
            id: item.id,
            title: item.title,
            scheduledAt: item.scheduledAt,
          ),
      ],
    );

    final existing = await _loadForDate(patientId, dateKey);
    final wanted = drafts.map((draft) => draft.dedupeKey).toSet();
    final created = <CareAlert>[];

    for (final alert in existing) {
      if (alert.isUnread && !wanted.contains(alert.dedupeKey)) {
        await markRead(alert);
      }
    }

    for (final draft in drafts) {
      final already = existing.any((alert) => alert.dedupeKey == draft.dedupeKey);
      if (already) continue;
      final alert = await _insert(
        patientId: patientId,
        draft: draft,
        dateKey: dateKey,
        createdAt: clock,
      );
      if (alert != null) created.add(alert);
    }

    return created;
  }

  Future<void> markRead(CareAlert alert) async {
    final readAt = DateTime.now().toUtc().toIso8601String();

    if (storesLocally(alert.patientId)) {
      final all = await _load(alert.patientId);
      final updated = [
        for (final item in all)
          if (item.id == alert.id) item.copyWith(readAt: DateTime.now()) else item,
      ];
      await _save(alert.patientId, updated);
      return;
    }

    try {
      await SupabaseConfig.client
          .from('caregiver_alerts')
          .update({'read_at': readAt})
          .eq('id', alert.id);
    } catch (_) {
      // El aviso sigue visible si la red falla.
    }
  }

  Future<void> markAllRead({required String patientId}) async {
    final alerts = await fetchRecent(patientId: patientId);
    for (final alert in alerts.where((item) => item.isUnread)) {
      await markRead(alert);
    }
  }

  Future<List<CareAlert>> _load(String patientId) async {
    if (storesLocally(patientId)) {
      final rows = await _storage.loadJsonMaps('care_alerts:$patientId');
      return rows.map(CareAlert.fromJson).toList();
    }

    try {
      final response = await SupabaseConfig.client
          .from('caregiver_alerts')
          .select()
          .eq('patient_id', patientId)
          .order('created_at', ascending: false)
          .limit(40);

      return (response as List)
          .map((item) => CareAlert.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<CareAlert>> _loadForDate(String patientId, String dateKey) async {
    final alerts = await _load(patientId);
    return alerts.where((alert) => alert.alertDate == dateKey).toList();
  }

  Future<void> _save(String patientId, List<CareAlert> alerts) {
    return _storage.saveJsonMaps(
      'care_alerts:$patientId',
      alerts.map((alert) => alert.toLocalJson()).toList(),
    );
  }

  Future<CareAlert?> _insert({
    required String patientId,
    required CareAlertDraft draft,
    required String dateKey,
    required DateTime createdAt,
  }) async {
    final alert = CareAlert(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      alertType: draft.alertType,
      message: draft.message,
      alertDate: dateKey,
      dedupeKey: draft.dedupeKey,
      createdAt: createdAt,
    );

    if (storesLocally(patientId)) {
      final all = await _load(PatientIds.local);
      if (all.any((item) => item.dedupeKey == draft.dedupeKey)) return null;
      await _save(PatientIds.local, [...all, alert]);
      return alert;
    }

    try {
      final response = await SupabaseConfig.client
          .from('caregiver_alerts')
          .insert(alert.toInsertJson())
          .select()
          .single();
      return CareAlert.fromJson(response);
    } catch (error) {
      if (isDuplicateError(error)) return null;
      return null;
    }
  }
}
