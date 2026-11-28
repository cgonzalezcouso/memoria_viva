import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../../shared/utils/calendar_utils.dart';
import '../constants/patient_ids.dart';
import '../models/mood_entry.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class MoodService {
  MoodService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<MoodEntry?> fetchToday({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return null;
    final day = DateKeys.today();

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      for (final item in all) {
        if (item.entryDate == day) return item;
      }
      return null;
    }

    try {
      final response = await SupabaseConfig.client
          .from('mood_entries')
          .select()
          .eq('patient_id', patientId)
          .eq('entry_date', day)
          .maybeSingle();
      if (response == null) return null;
      return MoodEntry.fromJson(response);
    } catch (_) {
      return null;
    }
  }

  Future<MoodEntry> saveToday({
    required String patientId,
    required int mood,
    String? note,
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de guardar el ánimo.');
    }
    if (mood < 1 || mood > 5) {
      throw StateError('Elige un estado de ánimo válido.');
    }

    final entry = MoodEntry(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      entryDate: DateKeys.today(),
      mood: mood,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      createdAt: DateTime.now(),
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      final next = [
        for (final item in all)
          if (item.entryDate != entry.entryDate) item,
        entry,
      ];
      await _storage.saveJsonMaps(
        'mood:${PatientIds.local}',
        next.map((item) => item.toLocalJson()).toList(),
      );
      return entry;
    }

    final response = await SupabaseConfig.client
        .from('mood_entries')
        .upsert(entry.toUpsertJson(), onConflict: 'patient_id,entry_date')
        .select()
        .single();
    return MoodEntry.fromJson(response);
  }

  Future<List<MoodEntry>> _loadLocal() async {
    final rows = await _storage.loadJsonMaps('mood:${PatientIds.local}');
    return rows.map(MoodEntry.fromJson).toList();
  }
}
