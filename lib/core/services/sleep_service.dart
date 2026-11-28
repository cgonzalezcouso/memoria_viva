import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../../shared/utils/calendar_utils.dart';
import '../constants/patient_ids.dart';
import '../models/sleep_entry.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class SleepService {
  SleepService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<SleepEntry?> fetchToday({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return null;
    final day = DateKeys.today();

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      for (final item in all) {
        if (item.sleepDate == day) return item;
      }
      return null;
    }

    try {
      final response = await SupabaseConfig.client
          .from('sleep_entries')
          .select()
          .eq('patient_id', patientId)
          .eq('sleep_date', day)
          .maybeSingle();
      if (response == null) return null;
      return SleepEntry.fromJson(response);
    } catch (_) {
      return null;
    }
  }

  Future<SleepEntry> saveToday({
    required String patientId,
    required String quality,
    String? bedtime,
    String? wakeTime,
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de guardar el sueño.');
    }
    if (!const {'bien', 'regular', 'mal'}.contains(quality)) {
      throw StateError('Elige cómo dormiste.');
    }

    final entry = SleepEntry(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      sleepDate: DateKeys.today(),
      quality: quality,
      bedtime: _blankToNull(bedtime),
      wakeTime: _blankToNull(wakeTime),
      createdAt: DateTime.now(),
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      final next = [
        for (final item in all)
          if (item.sleepDate != entry.sleepDate) item,
        entry,
      ];
      await _storage.saveJsonMaps(
        'sleep:${PatientIds.local}',
        next.map((item) => item.toLocalJson()).toList(),
      );
      return entry;
    }

    final response = await SupabaseConfig.client
        .from('sleep_entries')
        .upsert(entry.toUpsertJson(), onConflict: 'patient_id,sleep_date')
        .select()
        .single();
    return SleepEntry.fromJson(response);
  }

  Future<List<SleepEntry>> _loadLocal() async {
    final rows = await _storage.loadJsonMaps('sleep:${PatientIds.local}');
    return rows.map(SleepEntry.fromJson).toList();
  }

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
