import '../models/home_display_mode.dart';
import 'local_care_storage.dart';

class HomeDisplayModeService {
  HomeDisplayModeService(this._storage);

  static const _key = 'home_display_mode';
  static const _legacyPersonOnlyKey = 'person_only_home_mode';
  static const _simplifiedPromptKey = 'home_simplified_prompt_seen';

  final LocalCareStorage _storage;

  Future<HomeDisplayMode> load() async {
    final stored = await _storage.loadStringList('prefs:$_key');
    if (stored.isNotEmpty) {
      return HomeDisplayMode.fromStorage(stored.first);
    }
    final legacy = await _storage.loadFlag(_legacyPersonOnlyKey);
    return legacy ? HomeDisplayMode.personOnly : HomeDisplayMode.normal;
  }

  Future<void> save(HomeDisplayMode mode) async {
    await _storage.saveStringList('prefs:$_key', [mode.name]);
    await _storage.saveFlag(
      _legacyPersonOnlyKey,
      mode == HomeDisplayMode.personOnly,
    );
  }

  Future<bool> hasSeenSimplifiedPrompt() =>
      _storage.loadFlag(_simplifiedPromptKey);

  Future<void> markSimplifiedPromptSeen() =>
      _storage.saveFlag(_simplifiedPromptKey, true);
}
