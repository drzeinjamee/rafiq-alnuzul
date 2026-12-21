import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/challenges.dart';
import '../data/foods.dart';
import '../data/models.dart';

/// تخزين محلي فقط — shared_preferences على جهاز المريض.
/// لا سحابة، لا حسابات، لا إرسال بيانات لأي مكان (نسخة 1).
class StorageService {
  static const _kProfile = 'profile';
  static const _kWeights = 'weights';
  static const _kReminders = 'reminders';
  static const _kOnboarded = 'onboarded';
  static const _kCheckins = 'checkins'; // تواريخ تسجيل الوزن لحساب السلسلة
  static const _kFoodLog = 'food_log'; // خريطة: مفتاح يوم -> إدخالات الأكل
  static const _kChallengeActive = 'challenge_active'; // التحدي الجاري (v3)
  static const _kChallengesCompleted = 'challenges_completed'; // سجل التحديات المنجزة (v3)
  static const _kManualCheckins = 'manual_checkins'; // تأكيدات يدوية: نوع -> أيام (v3)
  static const _kCalorieGoal = 'calorie_goal'; // هدف السعرات المختار من شاشة TDEE (مؤشر CalorieGoal)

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

  // ——— سجل الأكل اليومي (حاسبة السعرات) ———

  /// مفتاح اليوم بصيغة yyyy-MM-dd — بيفرّق أيام السجل عن بعضها
  static String foodDayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<Map<String, List<FoodLogEntry>>> _loadFoodLogMap() async {
    final raw = (await _prefs).getString(_kFoodLog);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map((day, list) => MapEntry(
          day,
          (list as List)
              .map((e) => FoodLogEntry.fromJson(e as Map<String, dynamic>))
              .toList(),
        ));
  }

  Future<void> _saveFoodLogMap(Map<String, List<FoodLogEntry>> map) async {
    final encoded = map.map((day, list) =>
        MapEntry(day, list.map((e) => e.toJson()).toList()));
    await (await _prefs).setString(_kFoodLog, jsonEncode(encoded));
  }

  /// إدخالات أكل يوم معيّن، مرتبة حسب وقت الإضافة
  Future<List<FoodLogEntry>> loadFoodLog(DateTime day) async {
    final map = await _loadFoodLogMap();
    final entries = List<FoodLogEntry>.from(map[foodDayKey(day)] ?? [])
      ..sort((a, b) => a.date.compareTo(b.date));
    return entries;
  }

  Future<void> addFoodEntry(FoodLogEntry entry) async {
    final map = await _loadFoodLogMap();
    final key = foodDayKey(entry.date);
    final list = map[key] ?? [];
    list.add(entry);
    map[key] = list;
    await _saveFoodLogMap(map);
  }

  Future<void> removeFoodEntry(FoodLogEntry entry) async {
    final map = await _loadFoodLogMap();
    final key = foodDayKey(entry.date);
    final list = map[key];
    if (list == null) return;
    list.removeWhere((e) => e.id == entry.id);
    if (list.isEmpty) {
      map.remove(key);
    } else {
      map[key] = list;
    }
    await _saveFoodLogMap(map);
  }

  /// إجمالي سعرات يوم معيّن (0 إذا ما في إدخالات)
  Future<double> foodKcalOn(DateTime day) async {
    final entries = await loadFoodLog(day);
    double total = 0;
    for (final e in entries) {
      total += e.kcal;
    }
    return total;
  }

  /// الأيام اللي فيها تسجيل أكل على الأقل مرة وحدة، مرتبة ومميزة (للشارات والتحديات)
  Future<List<DateTime>> loadFoodDays() async {
    final map = await _loadFoodLogMap();
    final days = map.entries
        .where((e) => e.value.isNotEmpty)
        .map((e) => DateTime.parse(e.key))
        .toList()
      ..sort();
    return days;
  }

  // ——— التحديات والشارات (v3) ———

  Future<ChallengeProgress?> loadActiveChallenge() async {
    final raw = (await _prefs).getString(_kChallengeActive);
    if (raw == null) return null;
    return ChallengeProgress.fromJson(
        jsonDecode(raw) as Map<String, dynamic>);
  }

  /// بيحفظ التحدي الجاري، أو بيمسحه إذا القيمة null
  Future<void> saveActiveChallenge(ChallengeProgress? c) async {
    final prefs = await _prefs;
    if (c == null) {
      await prefs.remove(_kChallengeActive);
    } else {
      await prefs.setString(_kChallengeActive, jsonEncode(c.toJson()));
    }
  }

  Future<List<CompletedChallenge>> loadCompletedChallenges() async {
    final raw = (await _prefs).getString(_kChallengesCompleted);
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => CompletedChallenge.fromJson(e as Map<String, dynamic>))
        .toList()
      ..sort((a, b) => a.completedDate.compareTo(b.completedDate));
  }

  Future<void> addCompletedChallenge(CompletedChallenge c) async {
    final list = await loadCompletedChallenges();
    // منع التكرار: نفس التحدي وبنفس تاريخ البداية بينحسب مرة وحدة
    final dup = list.any((e) =>
        e.challengeId == c.challengeId &&
        challengeDayKey(e.completedDate) ==
            challengeDayKey(c.completedDate));
    if (dup) return;
    list.add(c);
    await (await _prefs).setString(_kChallengesCompleted,
        jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  /// أيام التأكيد اليدوي لنوع معيّن (ماء/مشي) كمجموعة مفاتيح yyyy-MM-dd
  Future<Set<String>> loadManualDays(String kindKey) async {
    final raw = (await _prefs).getString(_kManualCheckins);
    if (raw == null) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final list = decoded[kindKey] as List? ?? [];
    return list.map((e) => e as String).toSet();
  }

  Future<void> markManualDay(String kindKey, DateTime day) async {
    final prefs = await _prefs;
    final raw = prefs.getString(_kManualCheckins);
    final decoded = raw == null
        ? <String, dynamic>{}
        : jsonDecode(raw) as Map<String, dynamic>;
    final days = List<String>.from(decoded[kindKey] as List? ?? []);
    final key = challengeDayKey(day);
    if (!days.contains(key)) {
      days.add(key);
      decoded[kindKey] = days;
      await prefs.setString(_kManualCheckins, jsonEncode(decoded));
    }
  }

  // ——— هدف السعرات اليومي (شاشة «معدل حرقك اليومي» TDEE) ———

  /// هدف السعرات اللي اختاره المريض من شاشة الحرق، أو null إذا ما
  /// اختار لسا (أو القيمة المحفوظة غير صالحة) — وقتها سجل السعرات
  /// بيضل يقارن بنطاق السعرات المقترح القديم
  Future<CalorieGoal?> loadCalorieGoal() async {
    final idx = (await _prefs).getInt(_kCalorieGoal);
    if (idx == null || idx < 0 || idx >= CalorieGoal.values.length) {
      return null;
    }
    return CalorieGoal.values[idx];
  }

  Future<void> saveCalorieGoal(CalorieGoal goal) async =>
      (await _prefs).setInt(_kCalorieGoal, goal.index);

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
