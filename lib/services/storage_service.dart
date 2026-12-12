import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/daily_goal_model.dart';
import '../models/day_history_model.dart';
import '../models/reward_model.dart';

class StorageService {
  static const String _keyStreak = 'streak_count';
  static const String _keyLastDate = 'last_checkin_date';
  static const String _keyRewards = 'custom_rewards_json';
  static const String _keyUnlockedBadges = 'unlocked_badge_ids';
  static const String _keyDailyGoals = 'daily_goals_json';
  static const String _keyCompletedGoalIds = 'completed_goal_ids_today';
  static const String _keyCompletedGoalsDate = 'completed_goals_date';
  static const String _keyAutoCompletedToday = 'auto_completed_today';
  static const String _keyDayHistory = 'day_history_json';

  late final SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  String _formatDate(DateTime date) {
    return "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  DateTime? _parseDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      return null;
    }
  }

  int getStreak() {
    return _prefs.getInt(_keyStreak) ?? 0;
  }

  Future<void> saveStreak(int streak) async {
    await _prefs.setInt(_keyStreak, streak);
  }

  DateTime? getLastCheckInDate() {
    return _parseDate(_prefs.getString(_keyLastDate));
  }

  Future<void> saveLastCheckInDate(DateTime date) async {
    // Salva apenas a data (YYYY-MM-DD) para evitar ruído de fuso ou horas
    await _prefs.setString(_keyLastDate, _formatDate(date));
  }

  Future<void> clearLastCheckInDate() async {
    await _prefs.remove(_keyLastDate);
  }

  List<String> getUnlockedBadges() {
    return _prefs.getStringList(_keyUnlockedBadges) ?? [];
  }

  Future<void> saveUnlockedBadges(List<String> badgeIds) async {
    await _prefs.setStringList(_keyUnlockedBadges, badgeIds);
  }

  List<RewardModel> getRewards() {
    final rawList = _prefs.getStringList(_keyRewards) ?? [];
    return rawList.map((item) {
      final decoded = jsonDecode(item) as Map<String, dynamic>;
      return RewardModel.fromMap(decoded);
    }).toList();
  }

  Future<void> saveRewards(List<RewardModel> rewards) async {
    final rawList = rewards.map((r) => jsonEncode(r.toMap())).toList();
    await _prefs.setStringList(_keyRewards, rawList);
  }

  List<DailyGoalModel> getDailyGoals() {
    final rawList = _prefs.getStringList(_keyDailyGoals) ?? [];
    return rawList.map((item) {
      final decoded = jsonDecode(item) as Map<String, dynamic>;
      return DailyGoalModel.fromMap(decoded);
    }).toList();
  }

  Future<void> saveDailyGoals(List<DailyGoalModel> goals) async {
    final rawList = goals.map((g) => jsonEncode(g.toMap())).toList();
    await _prefs.setStringList(_keyDailyGoals, rawList);
  }

  List<String> getCompletedGoalIds() {
    return _prefs.getStringList(_keyCompletedGoalIds) ?? [];
  }

  Future<void> saveCompletedGoalIds(List<String> goalIds) async {
    await _prefs.setStringList(_keyCompletedGoalIds, goalIds);
  }

  DateTime? getCompletedGoalsDate() {
    return _parseDate(_prefs.getString(_keyCompletedGoalsDate));
  }

  Future<void> saveCompletedGoalsDate(DateTime date) async {
    await _prefs.setString(_keyCompletedGoalsDate, _formatDate(date));
  }

  bool getAutoCompletedToday() {
    return _prefs.getBool(_keyAutoCompletedToday) ?? false;
  }

  Future<void> saveAutoCompletedToday(bool value) async {
    await _prefs.setBool(_keyAutoCompletedToday, value);
  }

  Map<String, DayHistoryRecord> getDayHistory() {
    final raw = _prefs.getString(_keyDayHistory);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, DayHistoryRecord>{};
      for (final entry in decoded.entries) {
        if (entry.key is String && entry.value is Map) {
          final record = DayHistoryRecord.fromMap(
            Map<String, dynamic>.from(entry.value as Map),
          );
          if (record.dateKey.isNotEmpty) {
            result[entry.key as String] = record;
          }
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveDayHistory(Map<String, DayHistoryRecord> history) async {
    final serialized = {
      for (final entry in history.entries) entry.key: entry.value.toMap(),
    };
    await _prefs.setString(_keyDayHistory, jsonEncode(serialized));
  }
}
