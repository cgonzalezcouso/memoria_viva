import 'local_care_storage.dart';

class PersonOnlyModeService {
  PersonOnlyModeService(this._storage);

  static const _key = 'person_only_home_mode';

  final LocalCareStorage _storage;

  Future<bool> isEnabled() => _storage.loadFlag(_key);

  Future<void> setEnabled(bool enabled) => _storage.saveFlag(_key, enabled);
}
