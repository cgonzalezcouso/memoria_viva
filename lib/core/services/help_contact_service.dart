import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../constants/patient_ids.dart';
import '../models/help_contact.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class HelpContactService {
  HelpContactService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<List<HelpContact>> fetchContacts({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];

    if (storesLocally(patientId)) {
      return _loadLocal(PatientIds.local);
    }

    try {
      final response = await SupabaseConfig.client
          .from('help_contacts')
          .select()
          .eq('patient_id', patientId)
          .order('created_at');

      return (response as List)
          .map((item) => HelpContact.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<HelpContact> addContact({
    required String patientId,
    required String displayName,
    required String phone,
    String? relationship,
    bool isPrimary = false,
  }) async {
    final name = displayName.trim();
    final number = phone.trim();
    if (name.isEmpty || number.isEmpty) {
      throw StateError('Indica un nombre y un teléfono.');
    }
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de guardar un contacto.');
    }

    final contact = HelpContact(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      displayName: name,
      phone: number,
      relationship: relationship?.trim().isEmpty ?? true
          ? null
          : relationship!.trim(),
      isPrimary: isPrimary,
    );

    if (storesLocally(patientId)) {
      var all = await _loadLocal(PatientIds.local);
      if (isPrimary) {
        all = [for (final item in all) _withoutPrimary(item)];
      }
      final saved = isPrimary || all.isEmpty
          ? HelpContact(
              id: contact.id,
              patientId: contact.patientId,
              displayName: contact.displayName,
              phone: contact.phone,
              relationship: contact.relationship,
              isPrimary: true,
            )
          : contact;
      await _saveLocal(PatientIds.local, [...all, saved]);
      return saved;
    }

    if (isPrimary) {
      await _clearRemotePrimary(patientId);
    } else {
      final existing = await fetchContacts(patientId: patientId);
      if (existing.isEmpty) {
        final primaryContact = HelpContact(
          id: contact.id,
          patientId: contact.patientId,
          displayName: contact.displayName,
          phone: contact.phone,
          relationship: contact.relationship,
          isPrimary: true,
        );
        final response = await SupabaseConfig.client
            .from('help_contacts')
            .insert(primaryContact.toInsertJson())
            .select()
            .single();
        return HelpContact.fromJson(response);
      }
    }
    final response = await SupabaseConfig.client
        .from('help_contacts')
        .insert(contact.toInsertJson())
        .select()
        .single();
    return HelpContact.fromJson(response);
  }

  Future<void> deleteContact(HelpContact contact) async {
    if (storesLocally(contact.patientId)) {
      final all = await _loadLocal(PatientIds.local);
      await _saveLocal(
        PatientIds.local,
        all.where((item) => item.id != contact.id).toList(),
      );
      return;
    }

    await SupabaseConfig.client.from('help_contacts').delete().eq('id', contact.id);
  }

  HelpContact _withoutPrimary(HelpContact contact) {
    return HelpContact(
      id: contact.id,
      patientId: contact.patientId,
      displayName: contact.displayName,
      phone: contact.phone,
      relationship: contact.relationship,
      isPrimary: false,
    );
  }

  Future<void> _clearRemotePrimary(String patientId) async {
    await SupabaseConfig.client
        .from('help_contacts')
        .update({'is_primary': false})
        .eq('patient_id', patientId)
        .eq('is_primary', true);
  }

  Future<List<HelpContact>> _loadLocal(String patientId) async {
    final rows = await _storage.loadJsonMaps('help_contacts:$patientId');
    return rows.map(HelpContact.fromJson).toList();
  }

  Future<void> _saveLocal(String patientId, List<HelpContact> contacts) {
    return _storage.saveJsonMaps(
      'help_contacts:$patientId',
      contacts.map((contact) => contact.toLocalJson()).toList(),
    );
  }
}
