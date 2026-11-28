import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cognitive_difficulty.dart';
import '../services/adaptive_difficulty_service.dart';
import 'app_providers.dart';

final cognitiveDifficultyProvider =
    NotifierProvider<CognitiveDifficultyController, CognitiveDifficulty>(
  CognitiveDifficultyController.new,
);

final adaptiveDifficultyEnabledProvider =
    NotifierProvider<AdaptiveDifficultyEnabledController, bool>(
  AdaptiveDifficultyEnabledController.new,
);

final adaptiveDifficultySuggestionProvider =
    Provider<AdaptiveDifficultySuggestion?>((ref) {
  final enabled = ref.watch(adaptiveDifficultyEnabledProvider);
  if (!enabled) return null;
  final current = ref.watch(cognitiveDifficultyProvider);
  final sessions = ref.watch(recentSessionsProvider).value ?? const [];
  return AdaptiveDifficultyService.suggest(
    current: current,
    recentSessions: sessions,
  );
});

class CognitiveDifficultyController extends Notifier<CognitiveDifficulty> {
  @override
  CognitiveDifficulty build() {
    _load();
    return CognitiveDifficulty.medio;
  }

  Future<void> _load() async {
    final stored =
        await ref.read(localCareStorageProvider).loadCognitiveDifficulty();
    state = stored;
  }

  Future<void> set(CognitiveDifficulty difficulty) async {
    state = difficulty;
    await ref.read(localCareStorageProvider).saveCognitiveDifficulty(difficulty);
  }

  Future<void> applySuggestion(AdaptiveDifficultySuggestion suggestion) async {
    await set(suggestion.recommended);
  }
}

class AdaptiveDifficultyEnabledController extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(AdaptiveDifficultyService.autoKey) ?? true;
  }

  Future<void> setEnabled(bool enabled) async {
    state = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AdaptiveDifficultyService.autoKey, enabled);
  }
}
