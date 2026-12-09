import 'package:shared_preferences/shared_preferences.dart';

class SessionPrefs {
  static const _keyRole = 'role';
  static const _keyClassDiv = 'classDivision';
  static const _keyLoggedIn = 'isLoggedIn';

  static Future<void> save({required String role, String? classDivision}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyLoggedIn, true);
    await prefs.setString(_keyRole, role);
    if (classDivision != null) {
      await prefs.setString(_keyClassDiv, classDivision);
    } else {
      await prefs.remove(_keyClassDiv);
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<Map<String, String?>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final loggedIn = prefs.getBool(_keyLoggedIn) ?? false;
    if (!loggedIn) return null;
    return {
      'role': prefs.getString(_keyRole),
      'classDivision': prefs.getString(_keyClassDiv),
    };
  }
}
