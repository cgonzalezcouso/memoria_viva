import 'appointment_status.dart';

class Appointment {
  const Appointment({
    required this.id,
    required this.patientId,
    required this.title,
    required this.scheduledAt,
    this.location,
    this.notes,
    this.status = AppointmentStatus.scheduled,
    this.confirmedAt,
  });

  final String id;
  final String patientId;
  final String title;
  final DateTime scheduledAt;
  final String? location;
  final String? notes;
  final String status;
  final DateTime? confirmedAt;

  bool get isPending => status == AppointmentStatus.scheduled;
  bool get isAttended => status == AppointmentStatus.attended;
  bool get isPostponed => status == AppointmentStatus.postponed;

  Appointment copyWith({
    String? status,
    DateTime? confirmedAt,
    bool clearConfirmedAt = false,
  }) {
    return Appointment(
      id: id,
      patientId: patientId,
      title: title,
      scheduledAt: scheduledAt,
      location: location,
      notes: notes,
      status: status ?? this.status,
      confirmedAt: clearConfirmedAt ? null : (confirmedAt ?? this.confirmedAt),
    );
  }

  factory Appointment.fromJson(Map<String, dynamic> json) {
    return Appointment(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      title: json['title'] as String,
      scheduledAt: DateTime.parse(json['scheduled_at'] as String),
      location: json['location'] as String?,
      notes: json['notes'] as String?,
      status: json['status'] as String? ?? AppointmentStatus.scheduled,
      confirmedAt: json['confirmed_at'] == null
          ? null
          : DateTime.parse(json['confirmed_at'] as String),
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'title': title,
      'scheduled_at': scheduledAt.toUtc().toIso8601String(),
      'location': location,
      'notes': notes,
      'status': status,
      'confirmed_at': confirmedAt?.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toUpdateJson() {
    return {
      'status': status,
      'confirmed_at': confirmedAt?.toUtc().toIso8601String(),
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      ...toInsertJson(),
    };
  }
}
