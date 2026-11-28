import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import '../models/family_message.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class FamilyChatService {
  FamilyChatService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<List<FamilyMessage>> fetchMessages({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];

    if (storesLocally(patientId)) {
      final messages = await _loadLocal();
      messages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return messages;
    }

    try {
      final response = await SupabaseConfig.client
          .from('family_messages')
          .select()
          .eq('patient_id', patientId)
          .order('created_at')
          .limit(100);
      return (response as List)
          .map((item) => FamilyMessage.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<FamilyMessage> sendMessage({
    required String patientId,
    required String authorId,
    required String authorName,
    required String body,
  }) async {
    final trimmed = body.trim();
    if (trimmed.isEmpty) {
      throw StateError('Escribe un mensaje.');
    }
    if (trimmed.length > 400) {
      throw StateError('El mensaje puede tener hasta 400 caracteres.');
    }
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de escribir.');
    }

    final message = FamilyMessage(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      authorId: storesLocally(patientId) ? PatientIds.local : authorId,
      authorName: authorName.trim().isEmpty ? 'Familiar' : authorName.trim(),
      body: trimmed,
      createdAt: DateTime.now(),
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal();
      await _storage.saveJsonMaps(
        'chat:${PatientIds.local}',
        [...all, message].map((item) => item.toLocalJson()).toList(),
      );
      return message;
    }

    final response = await SupabaseConfig.client
        .from('family_messages')
        .insert(message.toInsertJson())
        .select()
        .single();
    return FamilyMessage.fromJson(response);
  }

  Future<List<FamilyMessage>> _loadLocal() async {
    final rows = await _storage.loadJsonMaps('chat:${PatientIds.local}');
    return rows.map(FamilyMessage.fromJson).toList();
  }
}
