import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persists player economy, 5-heart life regeneration, garden renovation progress,
/// daily rewards, and ad-removal status.
class PlayerProgressRepository {
  PlayerProgressRepository({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;

  static const int maxLives = 5;
  static const Duration lifeRegenDuration = Duration(minutes: 30);

  static const _kStars = 'gb_stars';
  static const _kCoins = 'gb_coins';
  static const _kLevel = 'gb_level';
  static const _kLives = 'gb_lives';
  static const _kLastLifeEpochMs = 'gb_last_life_ms';
  static const _kUnlimitedUntilMs = 'gb_unlimited_until_ms';
  static const _kShovels = 'gb_shovels';
  static const _kBuiltTasks = 'gb_built_tasks_json';
  static const _kAdsRemoved = 'gb_ads_removed';
  static const _kLastDailyDate = 'gb_last_daily_date';
  static const _kDailyStreak = 'gb_daily_streak';

  Future<SharedPreferences> _sp() async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<int> getStars() async => (await _sp()).getInt(_kStars) ?? 1;
  Future<void> setStars(int v) async => (await _sp()).setInt(_kStars, v);

  Future<int> getCoins() async => (await _sp()).getInt(_kCoins) ?? 200;
  Future<void> setCoins(int v) async => (await _sp()).setInt(_kCoins, v);

  Future<int> getCurrentLevel() async => (await _sp()).getInt(_kLevel) ?? 1;
  Future<void> setCurrentLevel(int v) async => (await _sp()).setInt(_kLevel, v);

  Future<int> getShovels() async => (await _sp()).getInt(_kShovels) ?? 2;
  Future<void> setShovels(int v) async => (await _sp()).setInt(_kShovels, v);

  Future<bool> getAdsRemoved() async => (await _sp()).getBool(_kAdsRemoved) ?? false;
  Future<void> setAdsRemoved(bool v) async => (await _sp()).setBool(_kAdsRemoved, v);

  Future<int> getLives() async => (await _sp()).getInt(_kLives) ?? maxLives;
  Future<void> setLives(int v) async => (await _sp()).setInt(_kLives, v);

  Future<int> getLastLifeEpochMs() async =>
      (await _sp()).getInt(_kLastLifeEpochMs) ??
      DateTime.now().millisecondsSinceEpoch;
  Future<void> setLastLifeEpochMs(int ms) async =>
      (await _sp()).setInt(_kLastLifeEpochMs, ms);

  Future<int> getUnlimitedUntilMs() async =>
      (await _sp()).getInt(_kUnlimitedUntilMs) ?? 0;
  Future<void> setUnlimitedUntilMs(int ms) async =>
      (await _sp()).setInt(_kUnlimitedUntilMs, ms);

  Future<Map<String, int>> getBuiltTasks() async {
    final raw = (await _sp()).getString(_kBuiltTasks);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  Future<void> saveBuiltTasks(Map<String, int> tasks) async {
    await (await _sp()).setString(_kBuiltTasks, jsonEncode(tasks));
  }

  Future<String?> getLastDailyDate() async => (await _sp()).getString(_kLastDailyDate);
  Future<void> setLastDailyDate(String isoDay) async =>
      (await _sp()).setString(_kLastDailyDate, isoDay);

  Future<int> getDailyStreak() async => (await _sp()).getInt(_kDailyStreak) ?? 0;
  Future<void> setDailyStreak(int streak) async =>
      (await _sp()).setInt(_kDailyStreak, streak);
}
