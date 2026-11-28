import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../../shared/utils/calendar_utils.dart';
import '../constants/patient_ids.dart';
import '../models/hydration_log.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class HydrationService {
  HydrationService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();
  static const intervalKey = 'hydration_interval_hours';

  Future<int> loadIntervalHours() async {
    final raw = await _storage.loadStringList('prefs:$intervalKey');
    if (raw.isEmpty) return 2;
    return int.tryParse(raw.first) ?? 2;
  }

  Future<void> saveIntervalHours(int hours) async {
    final clamped = hours.clamp(1, 6);
    await _storage.saveStringList('prefs:$intervalKey', ['$clamped']);
  }

  Future<HydrationLog> fetchToday({required String patientId}) async {
    if (patientId == PatientIds.unlinked) {
      return _empty(PatientIds.unlinked);
    }
    final day = DateKeys.today();

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      return all.firstWhere(
        (item) => item.logDate == day,
        orElse: () => _empty(PatientIds.local),
      );
    }

    try {
      final response = await SupabaseConfig.client
          .from('hydration_logs')
          .select()
          .eq('patient_id', patientId)
          .eq('log_date', day)
          .maybeSingle();
      if (response == null) return _empty(patientId);
      return HydrationLog.fromJson(response);
    } catch (_) {
      return _empty(patientId);
    }
  }

  Future<HydrationLog> addGlass({required String patientId}) async {
    final current = await fetchToday(patientId: patientId);
    final updated = current.copyWith(
      glasses: (current.glasses + 1).clamp(0, 40),
      updatedAt: DateTime.now(),
    );
    return _save(patientId: patientId, log: updated);
  }

  Future<HydrationLog> _save({
    required String patientId,
    required HydrationLog log,
  }) async {
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de registrar hidratación.');
    }

    final stored = HydrationLog(
      id: log.id.isEmpty ? _uuid.v4() : log.id,
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      logDate: log.logDate == DateKeys.today() ? DateKeys.today() : log.logDate,
      glasses: log.glasses,
      updatedAt: DateTime.now(),
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      final next = [
        for (final item in all)
          if (item.logDate != stored.logDate) item,
        stored,
      ];
      await _storage.saveJsonMaps(
        'hydration:${PatientIds.local}',
        next.map((item) => item.toLocalJson()).toList(),
      );
      return stored;
    }

    final response = await SupabaseConfig.client
        .from('hydration_logs')
        .upsert(stored.toUpsertJson(), onConflict: 'patient_id,log_date')
        .select()
        .single();
    return HydrationLog.fromJson(response);
  }

  Future<List<HydrationLog>> _loadLocal() async {
    final rows = await _storage.loadJsonMaps('hydration:${PatientIds.local}');
    return rows.map(HydrationLog.fromJson).toList();
  }

  HydrationLog _empty(String patientId) {
    return HydrationLog(
      id: _uuid.v4(),
      patientId: patientId,
      logDate: DateKeys.today(),
      glasses: 0,
      updatedAt: DateTime.now(),
    );
  }
}
