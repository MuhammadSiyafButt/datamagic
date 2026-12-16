import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around SharedPreferences for persisting user preferences
/// across app restarts.
///
/// Currently stores the logged-in user's display name. More preferences
/// (dark mode, last filter) can be added here as the app grows.
class PreferencesService {
  PreferencesService({SharedPreferences? prefs})
      : _prefsFuture = prefs != null
            ? Future<SharedPreferences>.value(prefs)
            : SharedPreferences.getInstance();

  final Future<SharedPreferences> _prefsFuture;

  static const String _keyDisplayName = 'user_display_name';

  /// Save the logged-in user's display name.
  Future<void> saveDisplayName(String name) async {
    final prefs = await _prefsFuture;
    await prefs.setString(_keyDisplayName, name);
  }

  /// Load the saved display name, or null if none has been saved.
  Future<String?> loadDisplayName() async {
    final prefs = await _prefsFuture;
    return prefs.getString(_keyDisplayName);
  }

  /// Clear the saved display name (used on logout).
  Future<void> clearDisplayName() async {
    final prefs = await _prefsFuture;
    await prefs.remove(_keyDisplayName);
  }
}
