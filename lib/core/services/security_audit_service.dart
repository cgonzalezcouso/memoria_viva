import '../../config/supabase_config.dart';
import '../models/security_audit_event.dart';

class SecurityAuditService {
  Future<List<SecurityAuditEvent>> fetchRecent({int limit = 20}) async {
    final client = SupabaseConfig.clientOrNull;
    if (client == null) return const [];

    final response = await client
        .from('security_audit_events')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);

    return (response as List)
        .map(
          (item) =>
              SecurityAuditEvent.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }
}
