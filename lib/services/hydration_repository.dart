import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

class HydrationRepository {
  static const String _goalKey = 'hydration_goal';
  static const String _customContainersKey = 'hydration_custom_containers';
  static const String _prefix = 'hydration_date_';

  Future<SharedPreferences> get _prefs async =>
      await SharedPreferences.getInstance();

  String _getDateKey(DateTime date) {
    return '$_prefix${DateFormat('yyyy-MM-dd').format(date)}';
  }

  Future<void> addIntake(int amountMl, DateTime date) async {
    final prefs = await _prefs;
    final key = _getDateKey(date);
    final current = prefs.getInt(key) ?? 0;
    await prefs.setInt(key, current + amountMl);
  }

  Future<int> getIntake(DateTime date) async {
    final prefs = await _prefs;
    return prefs.getInt(_getDateKey(date)) ?? 0;
  }

  Future<Map<DateTime, int>> getWeeklyIntake() async {
    final prefs = await _prefs;
    final now = DateTime.now();
    final Map<DateTime, int> history = {};

    for (int i = 0; i < 7; i++) {
      final date = now.subtract(Duration(days: i));
      final key = _getDateKey(date);
      final intake = prefs.getInt(key) ?? 0;
      // Normalize date to midnight for easier comparison in UI
      final normalizedDate = DateTime(date.year, date.month, date.day);
      history[normalizedDate] = intake;
    }
    return history;
  }

  Future<void> setGoal(int amountMl) async {
    final prefs = await _prefs;
    await prefs.setInt(_goalKey, amountMl);
  }

  Future<int> getGoal() async {
    final prefs = await _prefs;
    return prefs.getInt(_goalKey) ?? 2000; // Default 2000ml
  }

  Future<List<Map<String, dynamic>>> getCustomContainers() async {
    final prefs = await _prefs;
    final String? jsonStr = prefs.getString(_customContainersKey);
    if (jsonStr == null) return [];
    try {
      final List<dynamic> decoded = jsonDecode(jsonStr);
      return decoded.cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  Future<void> addCustomContainer(String name, int amount) async {
    final containers = await getCustomContainers();
    containers.add({'name': name, 'amount': amount});
    final prefs = await _prefs;
    await prefs.setString(_customContainersKey, jsonEncode(containers));
  }

  Future<void> removeCustomContainer(String name) async {
    final containers = await getCustomContainers();
    containers.removeWhere((c) => c['name'] == name);
    final prefs = await _prefs;
    await prefs.setString(_customContainersKey, jsonEncode(containers));
  }

  Future<void> clearOldData() async {
    final prefs = await _prefs;
    final keys = prefs.getKeys();
    final now = DateTime.now();
    final cutoff = now.subtract(const Duration(days: 7));

    for (final key in keys) {
      if (key.startsWith(_prefix)) {
        final dateStr = key.substring(_prefix.length);
        try {
          final date = DateFormat('yyyy-MM-dd').parse(dateStr);
          if (date.isBefore(cutoff)) {
            await prefs.remove(key);
          }
        } catch (e) {
          // Ignore malformed keys
        }
      }
    }
  }
}
