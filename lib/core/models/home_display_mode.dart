enum HomeDisplayMode {
  normal,
  personOnly,
  visit;

  String get label => switch (this) {
        normal => 'Completo',
        personOnly => 'Solo persona',
        visit => 'Visita',
      };

  String get description => switch (this) {
        normal => 'Todas las opciones de Hoy.',
        personOnly => 'Ayuda, medicación, rutina y sesión.',
        visit => 'Álbum, sesión y notas. Sin medicación sensible.',
      };

  static HomeDisplayMode fromStorage(String? value) {
    return HomeDisplayMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => HomeDisplayMode.normal,
    );
  }
}
