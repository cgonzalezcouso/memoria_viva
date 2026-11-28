enum SecurityAuditEventType {
  linkCreated,
  linkRemoved,
  reportEmailSent,
  linkCodeCreated,
  linkCodesInvalidated,
  unknown;

  static SecurityAuditEventType fromValue(String value) {
    switch (value) {
      case 'link_created':
        return SecurityAuditEventType.linkCreated;
      case 'link_removed':
        return SecurityAuditEventType.linkRemoved;
      case 'report_email_sent':
        return SecurityAuditEventType.reportEmailSent;
      case 'link_code_created':
        return SecurityAuditEventType.linkCodeCreated;
      case 'link_codes_invalidated':
        return SecurityAuditEventType.linkCodesInvalidated;
      default:
        return SecurityAuditEventType.unknown;
    }
  }

  String get label {
    switch (this) {
      case SecurityAuditEventType.linkCreated:
        return 'Vínculo creado';
      case SecurityAuditEventType.linkRemoved:
        return 'Vínculo eliminado';
      case SecurityAuditEventType.reportEmailSent:
        return 'Informe enviado por correo';
      case SecurityAuditEventType.linkCodeCreated:
        return 'Código de vinculación generado';
      case SecurityAuditEventType.linkCodesInvalidated:
        return 'Códigos invalidados al cerrar sesión';
      case SecurityAuditEventType.unknown:
        return 'Evento de seguridad';
    }
  }
}

class SecurityAuditEvent {
  const SecurityAuditEvent({
    required this.id,
    required this.type,
    required this.createdAt,
    this.actorId,
    this.patientId,
    this.caregiverId,
    this.metadata = const {},
  });

  final String id;
  final SecurityAuditEventType type;
  final DateTime createdAt;
  final String? actorId;
  final String? patientId;
  final String? caregiverId;
  final Map<String, dynamic> metadata;

  factory SecurityAuditEvent.fromJson(Map<String, dynamic> json) {
    return SecurityAuditEvent(
      id: json['id'] as String,
      type: SecurityAuditEventType.fromValue(json['event_type'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      actorId: json['actor_id'] as String?,
      patientId: json['patient_id'] as String?,
      caregiverId: json['caregiver_id'] as String?,
      metadata: (json['metadata'] as Map<String, dynamic>?) ?? const {},
    );
  }
}
