abstract final class AppointmentStatus {
  static const scheduled = 'scheduled';
  static const attended = 'attended';
  static const postponed = 'postponed';

  static String label(String status) {
    return switch (status) {
      attended => 'Asistida',
      postponed => 'Aplazada',
      _ => 'Pendiente',
    };
  }
}
