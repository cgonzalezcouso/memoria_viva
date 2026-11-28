import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import '../models/errand.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class ErrandService {
  ErrandService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<List<Errand>> fetchErrands({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];

    if (storesLocally(patientId)) {
      final items = await _loadLocal();
      items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return items;
    }

    try {
      final response = await SupabaseConfig.client
          .from('errands')
          .select()
          .eq('patient_id', patientId)
          .order('created_at');
      return (response as List)
          .map((item) => Errand.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Errand> addErrand({
    required String patientId,
    required String title,
    String? createdBy,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw StateError('Escribe el encargo.');
    }
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de añadir encargos.');
    }

    final errand = Errand(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      title: trimmed,
      isDone: false,
      createdBy: storesLocally(patientId) ? PatientIds.local : createdBy,
      createdAt: DateTime.now(),
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      await _storage.saveJsonMaps(
        'errands:${PatientIds.local}',
        [...all, errand].map((item) => item.toLocalJson()).toList(),
      );
      return errand;
    }

    final response = await SupabaseConfig.client
        .from('errands')
        .insert(errand.toInsertJson())
        .select()
        .single();
    return Errand.fromJson(response);
  }

  Future<void> toggleDone(Errand errand, {required bool isDone}) async {
    if (storesLocally(errand.patientId)) {
      final all = await _loadLocal();
      await _storage.saveJsonMaps(
        'errands:${PatientIds.local}',
        [
          for (final item in all)
            if (item.id == errand.id) item.copyWith(isDone: isDone) else item,
        ].map((item) => item.toLocalJson()).toList(),
      );
      return;
    }

    await SupabaseConfig.client
        .from('errands')
        .update({'is_done': isDone})
        .eq('id', errand.id);
  }

  Future<void> deleteErrand(Errand errand) async {
    if (storesLocally(errand.patientId)) {
      final all = await _loadLocal();
      await _storage.saveJsonMaps(
        'errands:${PatientIds.local}',
        all
            .where((item) => item.id != errand.id)
            .map((item) => item.toLocalJson())
            .toList(),
      );
      return;
    }

    await SupabaseConfig.client.from('errands').delete().eq('id', errand.id);
  }

  Future<List<Errand>> _loadLocal() async {
    final rows = await _storage.loadJsonMaps('errands:${PatientIds.local}');
    return rows.map(Errand.fromJson).toList();
  }
}
