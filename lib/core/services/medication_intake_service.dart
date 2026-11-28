import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import '../models/medication_intake.dart';
import '../../shared/utils/calendar_utils.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class MedicationIntakeService {
  MedicationIntakeService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<List<MedicationIntake>> fetchForDate({
    required String patientId,
    String? dateKey,
  }) async {
    if (patientId == PatientIds.unlinked) return const [];
    final day = dateKey ?? DateKeys.today();

    if (storesLocally(patientId)) {
      final all = await _loadLocal(patientId);
      return all.where((intake) => intake.intakeDate == day).toList();
    }

    try {
      final response = await SupabaseConfig.client
          .from('medication_intakes')
          .select()
          .eq('patient_id', patientId)
          .eq('intake_date', day);

      return (response as List)
          .map((item) => MedicationIntake.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<MedicationIntake> markTaken({
    required String patientId,
    required String medicationId,
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de registrar la toma.');
    }

    final now = DateTime.now();
    final intake = MedicationIntake(
      id: _uuid.v4(),
      medicationId: medicationId,
      patientId: patientId == PatientIds.local ? PatientIds.local : patientId,
      intakeDate: DateKeys.day(now),
      status: 'taken',
      recordedAt: now,
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal(PatientIds.local);
      final updated = [
        for (final existing in all)
          if (existing.medicationId != medicationId ||
              existing.intakeDate != intake.intakeDate)
            existing,
        intake,
      ];
      await _saveLocal(PatientIds.local, updated);
      return intake;
    }

    final response = await SupabaseConfig.client
        .from('medication_intakes')
        .upsert(intake.toInsertJson(), onConflict: 'medication_id,intake_date')
        .select()
        .single();

    return MedicationIntake.fromJson(response);
  }

  Future<List<MedicationIntake>> _loadLocal(String patientId) async {
    final rows = await _storage.loadJsonMaps('medication_intakes:$patientId');
    return rows.map(MedicationIntake.fromJson).toList();
  }

  Future<void> _saveLocal(String patientId, List<MedicationIntake> intakes) {
    return _storage.saveJsonMaps(
      'medication_intakes:$patientId',
      intakes.map((intake) => intake.toLocalJson()).toList(),
    );
  }
}
