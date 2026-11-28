import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import '../models/daily_note.dart';
import '../../shared/utils/calendar_utils.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class DailyNoteService {
  DailyNoteService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<List<DailyNote>> fetchNotes({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];

    if (storesLocally(patientId)) {
      final notes = await _loadLocal(PatientIds.local);
      notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return notes;
    }

    try {
      final response = await SupabaseConfig.client
          .from('daily_notes')
          .select()
          .eq('patient_id', patientId)
          .order('created_at', ascending: false)
          .limit(40);

      return (response as List)
          .map((item) => DailyNote.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<DailyNote> addNote({
    required String patientId,
    required String authorId,
    required String authorName,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw StateError('Escribe una nota antes de guardarla.');
    }
    if (trimmed.length > 500) {
      throw StateError('La nota puede tener hasta 500 caracteres.');
    }
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de escribir una nota.');
    }

    final now = DateTime.now();
    final note = DailyNote(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      authorId: storesLocally(patientId) ? PatientIds.local : authorId,
      authorName: authorName.trim().isEmpty ? 'Familiar' : authorName.trim(),
      body: trimmed,
      noteDate: DateKeys.day(now),
      createdAt: now,
    );

    if (storesLocally(patientId)) {
      final notes = await _loadLocal(PatientIds.local);
      await _saveLocal(PatientIds.local, [note, ...notes]);
      return note;
    }

    final response = await SupabaseConfig.client
        .from('daily_notes')
        .insert(note.toInsertJson())
        .select()
        .single();
    return DailyNote.fromJson(response);
  }

  Future<void> deleteNote(DailyNote note) async {
    if (storesLocally(note.patientId)) {
      final notes = await _loadLocal(PatientIds.local);
      await _saveLocal(
        PatientIds.local,
        notes.where((item) => item.id != note.id).toList(),
      );
      return;
    }

    await SupabaseConfig.client.from('daily_notes').delete().eq('id', note.id);
  }

  Future<List<DailyNote>> _loadLocal(String patientId) async {
    final rows = await _storage.loadJsonMaps('daily_notes:$patientId');
    return rows.map(DailyNote.fromJson).toList();
  }

  Future<void> _saveLocal(String patientId, List<DailyNote> notes) {
    return _storage.saveJsonMaps(
      'daily_notes:$patientId',
      notes.map((note) => note.toLocalJson()).toList(),
    );
  }
}
