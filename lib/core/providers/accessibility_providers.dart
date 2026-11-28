import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/accessibility_settings.dart';
import 'app_providers.dart';

final accessibilitySettingsProvider =
    AsyncNotifierProvider<AccessibilitySettingsController, AppAccessibilitySettings>(
  AccessibilitySettingsController.new,
);

class AccessibilitySettingsController extends AsyncNotifier<AppAccessibilitySettings> {
  @override
  Future<AppAccessibilitySettings> build() async {
    return ref.read(localCareStorageProvider).loadAccessibilitySettings();
  }

  Future<void> _persist(AppAccessibilitySettings updated) async {
    state = AsyncData(updated);
    await ref.read(localCareStorageProvider).saveAccessibilitySettings(updated);
  }

  Future<void> setHighContrast(bool enabled) async {
    await _persist(state.requireValue.copyWith(highContrast: enabled));
  }

  Future<void> setTextSize(TextSizeOption textSize) async {
    await _persist(state.requireValue.copyWith(textSize: textSize));
  }

  Future<void> setBoldText(bool enabled) async {
    await _persist(state.requireValue.copyWith(boldText: enabled));
  }

  Future<void> setReduceMotion(bool enabled) async {
    await _persist(state.requireValue.copyWith(reduceMotion: enabled));
  }

  Future<void> setReadAloud(bool enabled) async {
    await _persist(state.requireValue.copyWith(readAloud: enabled));
    if (enabled) {
      await ref.read(speechServiceProvider).initialize();
      await ref.read(speechServiceProvider).speak(
            'Lectura en voz alta activada',
          );
    } else {
      await ref.read(speechServiceProvider).stop();
    }
  }

  Future<void> setHapticFeedback(bool enabled) async {
    await _persist(state.requireValue.copyWith(hapticFeedback: enabled));
  }

  Future<void> setVisualAlerts(bool enabled) async {
    await _persist(state.requireValue.copyWith(visualAlerts: enabled));
  }

  Future<void> setSilentNotifications(bool enabled) async {
    await _persist(state.requireValue.copyWith(silentNotifications: enabled));
    // Reprograma recordatorios con/sin sonido según el nuevo ajuste.
    ref.invalidate(medicationsProvider);
  }
}
