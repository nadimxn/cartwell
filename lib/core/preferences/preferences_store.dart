import 'package:shared_preferences/shared_preferences.dart';

/// Small settings that must survive a restart.
abstract interface class PreferencesStore {
  Future<String?> themeMode();
  Future<void> setThemeMode(String name);
  Future<String?> signedInUserId();
  Future<void> setSignedInUserId(String? id);
}

class SharedPreferencesStore implements PreferencesStore {
  SharedPreferencesStore([SharedPreferencesAsync? prefs])
    : _prefs = prefs ?? SharedPreferencesAsync();

  static const _themeKey = 'theme_mode';
  static const _userKey = 'signed_in_user_id';

  final SharedPreferencesAsync _prefs;

  @override
  Future<String?> themeMode() => _prefs.getString(_themeKey);

  @override
  Future<void> setThemeMode(String name) => _prefs.setString(_themeKey, name);

  @override
  Future<String?> signedInUserId() => _prefs.getString(_userKey);

  @override
  Future<void> setSignedInUserId(String? id) =>
      id == null ? _prefs.remove(_userKey) : _prefs.setString(_userKey, id);
}
