import 'package:shared_preferences/shared_preferences.dart';

/// Tracks daily app-open streaks and total login days.
/// Call [recordLogin] once per app session (from main.dart or app.dart).
class UserLevelService {
  static const _keyLastLogin   = 'ulv_last_login';
  static const _keyStreak      = 'ulv_login_streak';
  static const _keyTotalLogins = 'ulv_total_logins';

  final SharedPreferences _prefs;

  UserLevelService(this._prefs);

  int get loginStreak    => _prefs.getInt(_keyStreak)      ?? 0;
  int get totalLoginDays => _prefs.getInt(_keyTotalLogins) ?? 0;

  /// Call on each cold start. Increments streak if this is a new calendar day.
  Future<void> recordLogin() async {
    final today = _todayKey();
    final last  = _prefs.getString(_keyLastLogin);
    if (last == today) return; // already recorded today

    final yesterday = _keyForDate(DateTime.now().subtract(const Duration(days: 1)));
    final newStreak = (last == yesterday) ? (loginStreak + 1) : 1;

    await _prefs.setString(_keyLastLogin,   today);
    await _prefs.setInt(_keyStreak,         newStreak);
    await _prefs.setInt(_keyTotalLogins,    totalLoginDays + 1);
  }

  static String _todayKey() => _keyForDate(DateTime.now());
  static String _keyForDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
