enum TextSizeOption {
  normal('Normal', 1.0),
  large('Grande', 1.15),
  extraLarge('Muy grande', 1.35);

  const TextSizeOption(this.label, this.scaleFactor);

  final String label;
  final double scaleFactor;

  static TextSizeOption fromKey(String key) {
    return TextSizeOption.values.firstWhere(
      (option) => option.name == key,
      orElse: () => TextSizeOption.normal,
    );
  }
}

class AppAccessibilitySettings {
  const AppAccessibilitySettings({
    this.highContrast = false,
    this.textSize = TextSizeOption.normal,
    this.boldText = false,
    this.reduceMotion = false,
    this.readAloud = false,
    this.hapticFeedback = true,
    this.visualAlerts = true,
    this.silentNotifications = false,
  });

  /// Contraste alto (colores intensos y bordes marcados).
  final bool highContrast;

  /// Escala tipográfica de la app.
  final TextSizeOption textSize;

  /// Texto en negrita para mejorar legibilidad.
  final bool boldText;

  /// Reduce o elimina animaciones.
  final bool reduceMotion;

  /// Lee enunciados y resultados en voz alta (TTS).
  final bool readAloud;

  /// Vibración como refuerzo no sonoro.
  final bool hapticFeedback;

  /// Avisos visuales claros (banners) en ejercicios y alertas.
  final bool visualAlerts;

  /// Notificaciones de medicación sin sonido (solo visual/vibración).
  final bool silentNotifications;

  double get textScaleFactor => textSize.scaleFactor;

  AppAccessibilitySettings copyWith({
    bool? highContrast,
    TextSizeOption? textSize,
    bool? boldText,
    bool? reduceMotion,
    bool? readAloud,
    bool? hapticFeedback,
    bool? visualAlerts,
    bool? silentNotifications,
  }) {
    return AppAccessibilitySettings(
      highContrast: highContrast ?? this.highContrast,
      textSize: textSize ?? this.textSize,
      boldText: boldText ?? this.boldText,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      readAloud: readAloud ?? this.readAloud,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      visualAlerts: visualAlerts ?? this.visualAlerts,
      silentNotifications: silentNotifications ?? this.silentNotifications,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'high_contrast': highContrast,
      'text_size': textSize.name,
      'bold_text': boldText,
      'reduce_motion': reduceMotion,
      'read_aloud': readAloud,
      'haptic_feedback': hapticFeedback,
      'visual_alerts': visualAlerts,
      'silent_notifications': silentNotifications,
    };
  }

  factory AppAccessibilitySettings.fromJson(Map<String, dynamic> json) {
    return AppAccessibilitySettings(
      highContrast: json['high_contrast'] as bool? ?? false,
      textSize: TextSizeOption.fromKey(json['text_size'] as String? ?? 'normal'),
      boldText: json['bold_text'] as bool? ?? false,
      reduceMotion: json['reduce_motion'] as bool? ?? false,
      readAloud: json['read_aloud'] as bool? ?? false,
      hapticFeedback: json['haptic_feedback'] as bool? ?? true,
      visualAlerts: json['visual_alerts'] as bool? ?? true,
      silentNotifications: json['silent_notifications'] as bool? ?? false,
    );
  }
}
