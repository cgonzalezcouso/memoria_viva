import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/app_lock_config.dart';
import '../services/app_lock_service.dart';

final appLockServiceProvider = Provider<AppLockService>(
  (ref) => AppLockService(),
);

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

class AppLockState {
  const AppLockState({
    this.config = const AppLockConfig(),
    this.isLocked = false,
    this.hasPin = false,
    this.biometricsAvailable = false,
    this.ready = false,
  });

  final AppLockConfig config;
  final bool isLocked;
  final bool hasPin;
  final bool biometricsAvailable;
  final bool ready;

  AppLockState copyWith({
    AppLockConfig? config,
    bool? isLocked,
    bool? hasPin,
    bool? biometricsAvailable,
    bool? ready,
  }) {
    return AppLockState(
      config: config ?? this.config,
      isLocked: isLocked ?? this.isLocked,
      hasPin: hasPin ?? this.hasPin,
      biometricsAvailable:
          biometricsAvailable ?? this.biometricsAvailable,
      ready: ready ?? this.ready,
    );
  }
}

class AppLockController extends Notifier<AppLockState>
    with WidgetsBindingObserver {
  DateTime? _pausedAt;
  bool _observing = false;

  AppLockService get _service => ref.read(appLockServiceProvider);

  @override
  AppLockState build() {
    ref.onDispose(() {
      if (_observing) {
        WidgetsBinding.instance.removeObserver(this);
        _observing = false;
      }
    });

    Future.microtask(_bootstrap);
    return const AppLockState();
  }

  Future<void> _bootstrap() async {
    if (!_observing) {
      WidgetsBinding.instance.addObserver(this);
      _observing = true;
    }

    final config = await _service.loadConfig();
    final hasPin = await _service.hasPin();
    final biometrics = await _service.canCheckBiometrics();

    state = state.copyWith(
      config: config,
      hasPin: hasPin,
      biometricsAvailable: biometrics,
      isLocked: config.enabled && hasPin,
      ready: true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!this.state.config.enabled || !this.state.hasPin) return;

    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        // No usamos `inactive`: se dispara con diálogos/biometría.
        _pausedAt ??= DateTime.now();
      case AppLifecycleState.resumed:
        _handleResume();
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        return;
    }
  }

  void _handleResume() {
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (pausedAt == null) return;

    final elapsed = DateTime.now().difference(pausedAt).inSeconds;
    final threshold = state.config.lockAfterSeconds;
    if (elapsed >= threshold) {
      state = state.copyWith(isLocked: true);
    }
  }

  Future<void> enableWithPin(String pin, {bool biometric = false}) async {
    await _service.setPin(pin);
    final config = state.config.copyWith(
      enabled: true,
      biometricEnabled: biometric && state.biometricsAvailable,
    );
    await _service.saveConfig(config);
    state = state.copyWith(
      config: config,
      hasPin: true,
      isLocked: false,
    );
  }

  Future<void> disable(String pin) async {
    final ok = await _service.verifyPin(pin);
    if (!ok) {
      throw StateError('PIN incorrecto');
    }
    await _service.clearPin();
    const config = AppLockConfig();
    await _service.saveConfig(config);
    state = state.copyWith(
      config: config,
      hasPin: false,
      isLocked: false,
    );
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final config = state.config.copyWith(
      biometricEnabled: enabled && state.biometricsAvailable,
    );
    await _service.saveConfig(config);
    state = state.copyWith(config: config);
  }

  Future<void> setLockAfterSeconds(int seconds) async {
    final config = state.config.copyWith(lockAfterSeconds: seconds);
    await _service.saveConfig(config);
    state = state.copyWith(config: config);
  }

  Future<bool> unlockWithPin(String pin) async {
    final ok = await _service.verifyPin(pin);
    if (!ok) return false;
    state = state.copyWith(isLocked: false);
    return true;
  }

  Future<bool> unlockWithBiometrics() async {
    if (!state.config.biometricEnabled) return false;
    final ok = await _service.authenticateWithBiometrics();
    if (!ok) return false;
    state = state.copyWith(isLocked: false);
    return true;
  }

  void lockNow() {
    if (!state.config.enabled || !state.hasPin) return;
    state = state.copyWith(isLocked: true);
  }
}
