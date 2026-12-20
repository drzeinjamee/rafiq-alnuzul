import 'dart:math' as math;
import 'models.dart';

/// كل الحسابات الصحية — صيغ قياسية معروفة، والنتائج تقديرات تقريبية
/// وليست قياسات مخبرية. قراءات جهاز تحليل الجسم بالعيادة أدق دائماً.
class HealthCalculations {
  /// مؤشر كتلة الجسم BMI = الوزن / (الطول بالمتر)²
  static double bmi(double weightKg, double heightCm) {
    final h = heightCm / 100;
    return weightKg / (h * h);
  }

  static String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'نقص وزن';
    if (bmi < 25) return 'وزن طبيعي';
    if (bmi < 30) return 'زيادة وزن';
    if (bmi < 35) return 'سمنة — درجة أولى';
    if (bmi < 40) return 'سمنة — درجة ثانية';
    return 'سمنة — درجة ثالثة';
  }

  /// تقدير نسبة دهون الجسم — صيغة Deurenberg
  /// BF% = 1.20×BMI + 0.23×العمر − 10.8×الجنس − 5.4  (الجنس: ذكر=1، أنثى=0)
  static double bodyFatEstimate({
    required double bmiValue,
    required int age,
    required bool isMale,
  }) {
    final sex = isMale ? 1.0 : 0.0;
    final bf = 1.20 * bmiValue + 0.23 * age - 10.8 * sex - 5.4;
    return bf.clamp(3.0, 70.0);
  }

  /// تقدير كتلة الجسم الخالية من الدهون (Lean Body Mass) — صيغة Boer
  static double leanMassEstimate({
    required double weightKg,
    required double heightCm,
    required bool isMale,
  }) {
    final lbm = isMale
        ? 0.407 * weightKg + 0.267 * heightCm - 19.2
        : 0.252 * weightKg + 0.473 * heightCm - 48.3;
    return math.max(lbm, 10.0);
  }

  /// تقدير كتلة العضلات الهيكلية التقريبية (~نصف الكتلة الخالية من الدهون
  /// تقريباً عند البالغين) — تقدير تعليمي فقط
  static double muscleEstimate({
    required double weightKg,
    required double heightCm,
    required bool isMale,
  }) {
    final lbm = leanMassEstimate(
        weightKg: weightKg, heightCm: heightCm, isMale: isMale);
    // نسبة العضلات الهيكلية من الكتلة الخالية من الدهون ~ 0.52 ذكر / 0.47 أنثى
    return lbm * (isMale ? 0.52 : 0.47);
  }

  /// معدل الأيض الأساسي BMR — صيغة Mifflin-St Jeor
  static double bmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required bool isMale,
  }) {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return isMale ? base + 5 : base - 161;
  }

  /// احتياج السعرات اليومي التقريبي للمحافظة على الوزن (TDEE)
  static double tdee({
    required double weightKg,
    required double heightCm,
    required int age,
    required bool isMale,
    required int activityLevel, // 0..2
  }) {
    const factors = [1.2, 1.45, 1.65];
    return bmr(
            weightKg: weightKg, heightCm: heightCm, age: age, isMale: isMale) *
        factors[activityLevel.clamp(0, 2)];
  }

  /// نطاق سعرات مقترح لنزول تدريجي آمن (~0.5 كغ/أسبوع) — إرشاد عام فقط،
  /// والنظام النهائي بيحدده الطبيب المعالج
  static ({double min, double max}) suggestedCalorieRange({
    required double weightKg,
    required double heightCm,
    required int age,
    required bool isMale,
    required int activityLevel,
  }) {
    final t = tdee(
        weightKg: weightKg,
        heightCm: heightCm,
        age: age,
        isMale: isMale,
        activityLevel: activityLevel);
    final target = t - 500;
    final floor = isMale ? 1500.0 : 1200.0;
    final lo = math.max(target - 100, floor);
    final hi = math.max(target + 100, lo + 100);
    return (min: lo.roundToDouble(), max: hi.roundToDouble());
  }

  /// احتياج الماء اليومي التقريبي (مل) — ~33 مل/كغ
  static int waterMl(double weightKg) => (weightKg * 33).round();

  /// احتياج البروتين التقريبي (غ/يوم) لحماية العضلات أثناء النزول
  static int proteinGrams(double weightKg) => (weightKg * 1.4).round();
}

/// نتيجة حسابات كاملة بوزن معيّن
class BodyMetrics {
  final double bmiValue;
  final String bmiCat;
  final double bodyFatPct;
  final bool bodyFatFromClinic;
  final double muscleKg;
  final bool muscleFromClinic;
  final double fatMassKg;
  final int caloriesMin;
  final int caloriesMax;
  final int waterMl;
  final int proteinG;

  BodyMetrics._(
      this.bmiValue,
      this.bmiCat,
      this.bodyFatPct,
      this.bodyFatFromClinic,
      this.muscleKg,
      this.muscleFromClinic,
      this.fatMassKg,
      this.caloriesMin,
      this.caloriesMax,
      this.waterMl,
      this.proteinG);

  factory BodyMetrics.compute(UserProfile p, double currentWeightKg) {
    final b = HealthCalculations.bmi(currentWeightKg, p.heightCm);
    final fromClinicFat = p.clinicBodyFatPct != null;
    final bf = fromClinicFat
        ? p.clinicBodyFatPct!
        : HealthCalculations.bodyFatEstimate(
            bmiValue: b, age: p.age, isMale: p.isMale);
    final fromClinicMuscle = p.clinicMuscleKg != null;
    final muscle = fromClinicMuscle
        ? p.clinicMuscleKg!
        : HealthCalculations.muscleEstimate(
            weightKg: currentWeightKg,
            heightCm: p.heightCm,
            isMale: p.isMale);
    final range = HealthCalculations.suggestedCalorieRange(
        weightKg: currentWeightKg,
        heightCm: p.heightCm,
        age: p.age,
        isMale: p.isMale,
        activityLevel: p.activityLevel);
    return BodyMetrics._(
      b,
      HealthCalculations.bmiCategory(b),
      bf,
      fromClinicFat,
      muscle,
      fromClinicMuscle,
      currentWeightKg * bf / 100,
      range.min.toInt(),
      range.max.toInt(),
      HealthCalculations.waterMl(currentWeightKg),
      HealthCalculations.proteinGrams(currentWeightKg),
    );
  }
}
