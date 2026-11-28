class AppLockConfig {
  const AppLockConfig({
    this.enabled = false,
    this.biometricEnabled = false,
    this.lockAfterSeconds = 60,
  });

  final bool enabled;
  final bool biometricEnabled;

  /// 0 = al salir de la app; 60/300 = tras ese tiempo en segundo plano.
  final int lockAfterSeconds;

  AppLockConfig copyWith({
    bool? enabled,
    bool? biometricEnabled,
    int? lockAfterSeconds,
  }) {
    return AppLockConfig(
      enabled: enabled ?? this.enabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      lockAfterSeconds: lockAfterSeconds ?? this.lockAfterSeconds,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'biometric_enabled': biometricEnabled,
        'lock_after_seconds': lockAfterSeconds,
      };

  factory AppLockConfig.fromJson(Map<String, dynamic> json) {
    return AppLockConfig(
      enabled: json['enabled'] as bool? ?? false,
      biometricEnabled: json['biometric_enabled'] as bool? ?? false,
      lockAfterSeconds: json['lock_after_seconds'] as int? ?? 60,
    );
  }
}
