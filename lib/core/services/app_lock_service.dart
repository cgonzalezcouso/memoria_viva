import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_lock_config.dart';

class AppLockService {
  AppLockService({
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication();

  static const _configKey = 'app_lock_config';
  static const _pinHashKey = 'app_lock_pin_hash';

  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  Future<AppLockConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_configKey);
    if (raw == null) return const AppLockConfig();
    try {
      return AppLockConfig.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } catch (_) {
      return const AppLockConfig();
    }
  }

  Future<void> saveConfig(AppLockConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_configKey, jsonEncode(config.toJson()));
  }

  Future<bool> hasPin() async {
    final hash = await _secureStorage.read(key: _pinHashKey);
    return hash != null && hash.isNotEmpty;
  }

  Future<void> setPin(String pin) async {
    final normalized = pin.trim();
    if (!_isValidPin(normalized)) {
      throw ArgumentError('El PIN debe tener entre 4 y 6 dígitos.');
    }
    await _secureStorage.write(
      key: _pinHashKey,
      value: _hashPin(normalized),
    );
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _secureStorage.read(key: _pinHashKey);
    if (stored == null) return false;
    return stored == _hashPin(pin.trim());
  }

  Future<void> clearPin() async {
    await _secureStorage.delete(key: _pinHashKey);
  }

  Future<bool> canCheckBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) return false;
      return await _localAuth.canCheckBiometrics;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Desbloquea Memoria Viva',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException {
      return false;
    }
  }

  bool _isValidPin(String pin) =>
      RegExp(r'^\d{4,6}$').hasMatch(pin);

  String _hashPin(String pin) =>
      sha256.convert(utf8.encode('memoria_viva_pin:$pin')).toString();
}
