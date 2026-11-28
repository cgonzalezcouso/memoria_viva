import '../../config/env.dart';
import '../constants/patient_ids.dart';

bool storesLocally(String patientId) {
  return !Env.isSupabaseConfigured || !PatientIds.canSyncToSupabase(patientId);
}

bool isDuplicateError(Object error) {
  final text = error.toString().toLowerCase();
  return text.contains('23505') || text.contains('duplicate');
}
