
import 'package:shared_preferences/shared_preferences.dart';

class PrefsService {
  static const String _registeredKey = 'isRegistered';
  static const String _userNameKey = 'userName';
  static const String _userIdKey = 'backendUserId';

  static Future<void> registerUser(
      String name, {
        int? backendUserId,
      }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_registeredKey, true);
    await prefs.setString(_userNameKey, name);

    if (backendUserId != null) {
      await prefs.setInt(_userIdKey, backendUserId);
    }
  }

  static Future<bool> isRegistered() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_registeredKey) ?? false;
  }

  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  static Future<int?> getBackendUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_registeredKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userIdKey);
  }
}
