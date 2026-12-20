import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models.dart';

/// تخزين محلي فقط — shared_preferences على جهاز المريض.
/// لا سحابة، لا حسابات، لا إرسال بيانات لأي مكان (نسخة 1).
class StorageService {
  static const _kProfile = 'profile';
  static const _kWeights = 'weights';
  static const _kReminders = 'reminders';
  static const _kOnboarded = 'onboarded';
  static const _kCheckins = 'checkins'; // تواريخ تسجيل الوزن لحساب السلسلة

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<bool> isOnboarded() async =>
      (await _prefs).getBool(_kOnboarded) ?? false;

  Future<void> setOnboarded(bool v) async =>
      (await _prefs).setBool(_kOnboarded, v);

  Future<UserProfile?> loadProfile() async {
    final raw = (await _prefs).getString(_kProfile);
    if (raw == null) return null;
    return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveProfile(UserProfile p) async =>
      (await _prefs).setString(_kProfile, jsonEncode(p.toJson()));

  Future<List<WeightEntry>> loadWeights() async {
    final raw = (await _prefs).getString(_kWeights);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => WeightEntry.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return list;
  }

  Future<void> addWeight(WeightEntry entry) async {
    final weights = await loadWeights();
    // سجل واحد باليوم كحد أقصى: سجل اليوم بيستبدل إذا موجود
    weights.removeWhere((w) =>
        w.date.year == entry.date.year &&
        w.date.month == entry.date.month &&
        w.date.day == entry.date.day);
    weights.add(entry);
    weights.sort((a, b) => a.date.compareTo(b.date));
    final prefs = await _prefs;
    await prefs.setString(
        _kWeights, jsonEncode(weights.map((e) => e.toJson()).toList()));
    await _markCheckin(entry.date);
  }

  Future<void> _markCheckin(DateTime d) async {
    final prefs = await _prefs;
    final days = prefs.getStringList(_kCheckins) ?? [];
    final key = '${d.year}-${d.month}-${d.day}';
    if (!days.contains(key)) {
      days.add(key);
      await prefs.setStringList(_kCheckins, days);
    }
  }

  /// سلسلة أيام الالتزام: أيام متتالية حتى اليوم (أو مبارح) فيها تسجيل وزن
  Future<int> currentStreak() async {
    final prefs = await _prefs;
    final days = (prefs.getStringList(_kCheckins) ?? []).toSet();
    String key(DateTime d) => '${d.year}-${d.month}-${d.day}';
    var cursor = DateTime.now();
    if (!days.contains(key(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!days.contains(key(cursor))) return 0;
    }
    var streak = 0;
    while (days.contains(key(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<ReminderSettings> loadReminders() async {
    final raw = (await _prefs).getString(_kReminders);
    if (raw == null) return ReminderSettings();
    return ReminderSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveReminders(ReminderSettings r) async =>
      (await _prefs).setString(_kReminders, jsonEncode(r.toJson()));

  Future<void> clearAll() async => (await _prefs).clear();
}
