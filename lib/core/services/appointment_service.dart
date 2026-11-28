import 'package:uuid/uuid.dart';

import '../../config/supabase_config.dart';
import '../../shared/utils/calendar_utils.dart';
import '../constants/patient_ids.dart';
import '../models/appointment.dart';
import '../models/appointment_status.dart';
import 'local_care_storage.dart';
import 'storage_mode.dart';

class AppointmentService {
  AppointmentService(this._storage);

  final LocalCareStorage _storage;
  static const _uuid = Uuid();

  Future<List<Appointment>> fetchUpcoming({required String patientId}) async {
    if (patientId == PatientIds.unlinked) return const [];
    final start = DateTime.now();
    final startOfToday = DateTime(start.year, start.month, start.day);

    if (storesLocally(patientId)) {
      final appointments = await _loadLocal(PatientIds.local);
      final upcoming = appointments
          .where((item) => !item.scheduledAt.toLocal().isBefore(startOfToday))
          .toList()
        ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
      return upcoming;
    }

    try {
      final response = await SupabaseConfig.client
          .from('appointments')
          .select()
          .eq('patient_id', patientId)
          .gte('scheduled_at', startOfToday.toUtc().toIso8601String())
          .order('scheduled_at');

      return (response as List)
          .map((item) => Appointment.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<Appointment>> fetchForDate({
    required String patientId,
    required DateTime day,
  }) async {
    final all = await fetchUpcoming(patientId: patientId);
    return forDay(all, day);
  }

  Future<Appointment> addAppointment({
    required String patientId,
    required String title,
    required DateTime scheduledAt,
    String? location,
    String? notes,
  }) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) {
      throw StateError('Indica de qué es la cita.');
    }
    if (patientId == PatientIds.unlinked) {
      throw StateError('Vincula una persona antes de añadir una cita.');
    }

    final appointment = Appointment(
      id: _uuid.v4(),
      patientId: storesLocally(patientId) ? PatientIds.local : patientId,
      title: trimmed,
      scheduledAt: scheduledAt,
      location: _blankToNull(location),
      notes: _blankToNull(notes),
    );

    if (storesLocally(patientId)) {
      final all = await _loadLocal(PatientIds.local);
      await _saveLocal(PatientIds.local, [...all, appointment]);
      return appointment;
    }

    final response = await SupabaseConfig.client
        .from('appointments')
        .insert(appointment.toInsertJson())
        .select()
        .single();
    return Appointment.fromJson(response);
  }

  Future<Appointment> confirmAppointment({
    required Appointment appointment,
    required String status,
  }) async {
    if (status != AppointmentStatus.attended &&
        status != AppointmentStatus.postponed) {
      throw StateError('Estado de cita no válido.');
    }

    final updated = appointment.copyWith(
      status: status,
      confirmedAt: DateTime.now(),
    );

    if (storesLocally(appointment.patientId)) {
      final all = await _loadLocal(PatientIds.local);
      await _saveLocal(
        PatientIds.local,
        [
          for (final item in all)
            if (item.id == appointment.id) updated else item,
        ],
      );
      return updated;
    }

    final response = await SupabaseConfig.client
        .from('appointments')
        .update(updated.toUpdateJson())
        .eq('id', appointment.id)
        .select()
        .single();
    return Appointment.fromJson(response);
  }

  Future<void> deleteAppointment(Appointment appointment) async {
    if (storesLocally(appointment.patientId)) {
      final all = await _loadLocal(PatientIds.local);
      await _saveLocal(
        PatientIds.local,
        all.where((item) => item.id != appointment.id).toList(),
      );
      return;
    }

    await SupabaseConfig.client
        .from('appointments')
        .delete()
        .eq('id', appointment.id);
  }

  List<Appointment> forDay(List<Appointment> appointments, DateTime day) {
    return appointments
        .where((item) => DateKeys.isSameDay(item.scheduledAt, day))
        .toList();
  }

  Future<List<Appointment>> _loadLocal(String patientId) async {
    final rows = await _storage.loadJsonMaps('appointments:$patientId');
    return rows.map(Appointment.fromJson).toList();
  }

  Future<void> _saveLocal(String patientId, List<Appointment> appointments) {
    return _storage.saveJsonMaps(
      'appointments:$patientId',
      appointments.map((item) => item.toLocalJson()).toList(),
    );
  }

  String? _blankToNull(String? value) {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }
}
