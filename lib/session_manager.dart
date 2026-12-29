import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static const int durationMs = 24 * 60 * 60 * 1000;

  static Future<void> save({
    required int userId,
    required String userName,
    required String role,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('login_time_ms', DateTime.now().millisecondsSinceEpoch);
    await prefs.setInt('user_id', userId);
    await prefs.setString('user_name', userName);
    await prefs.setString('user_role', role.toLowerCase());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('login_time_ms');
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_role');
  }
}