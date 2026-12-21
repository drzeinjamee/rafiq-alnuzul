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

  /// معامل النشاط لشاشة «معدل حرقك اليومي» — المعاملات القياسية الأربع
  /// الشائعة مع Mifflin-St Jeor: خامل 1.2، خفيف 1.375، متوسط 1.55،
  /// عالي 1.725. مستوى نشاط الملف (0 قليل، 1 متوسط، 2 عالي) بينربط
  /// عليها هيك: 0 ← خامل 1.2، 1 ← متوسط 1.55، 2 ← عالي 1.725.
  /// أي قيمة خارج 0..2 (بيانات غير صالحة) بترجع للافتراضي «خفيف»
  /// 1.375 مع علم assumed حتى تنعرض للمستخدم كافتراض مو كقياس.
  /// ملاحظة: هي غير معاملات [tdee] المختصرة المستخدمة بنطاق السعرات
  /// المقترح القديم — هداك باقي متل ما هو حتى ما تتغيّر سلوكيات قائمة.
  static ({double factor, String label, bool assumed}) activityFactor(
      int activityLevel) {
    switch (activityLevel) {
      case 0:
        return (
          factor: 1.2,
          label: 'قليل الحركة — شغل مكتبي وحركة بسيطة',
          assumed: false
        );
      case 1:
        return (
          factor: 1.55,
          label: 'نشاط متوسط — حركة ومشي منيح خلال اليوم',
          assumed: false
        );
      case 2:
        return (
          factor: 1.725,
          label: 'نشاط عالي — شغل بدني أو رياضة شبه يومية',
          assumed: false
        );
      default:
        return (
          factor: 1.375,
          label: 'نشاط خفيف — افتراضي',
          assumed: true
        );
    }
  }

  /// حد السعرات الأدنى الآمن اللي ما بينعرض أي هدف تحته أبداً
  static int safetyFloorKcal(bool isMale) => isMale ? 1500 : 1200;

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

/// أسماء الأشهر بالعربية (شامية) لعرض التواريخ بدون حزم إضافية
const List<String> kArabicMonths = [
  'كانون الثاني', 'شباط', 'آذار', 'نيسان', 'أيار', 'حزيران',
  'تموز', 'آب', 'أيلول', 'تشرين الأول', 'تشرين الثاني', 'كانون الأول',
];

/// تنسيق تاريخ بشكل مقروء: «15 آذار 2027»
String formatArabicDate(DateTime d) =>
    '${d.day} ${kArabicMonths[d.month - 1]} ${d.year}';

/// توقّع الوصول لوزن الهدف — تقدير تقريبي صادق، مو وعد بنتيجة.
///
/// منطق الحساب:
/// - إذا في تسجيلات وزن بيومين مختلفين على الأقل، بنحسب الإيقاع الفعلي
///   (كغ/أسبوع) من أقدم تسجيل لأحدث تسجيل ضمن آخر 28 يوماً (وإذا نافذة
///   الـ28 يوم ما فيها يومين مختلفين، بنستخدم كل التسجيلات).
/// - الإيقاع الفعلي بينحصر بين 0.05 و1.5 كغ/أسبوع حتى ما تطلع تواريخ
///   خيالية من تقلّبات يومين متتاليين.
/// - إذا ما في بيانات كافية، بنستخدم نطاق افتراضي محافظ
///   0.25–0.75 كغ/أسبوع وبنعرض نطاق تواريخ، وموسوم «تقدير أولي».
class GoalProjection {
  final double currentKg;
  final double targetKg;

  /// كم باقي ليوصل للهدف (موجبة = لسا في نزول مطلوب)
  final double remainingKg;

  /// وصل للهدف أو تجاوزه
  final bool reached;

  /// في بيانات كافية بس الإيقاع الحالي صفر أو صاعد (ما عم يقرّب من الهدف)
  final bool offTrack;

  /// عم نستخدم النطاق الافتراضي لأنه ما في تسجيلات كافية
  final bool usingAssumedRate;

  /// الإيقاع الفعلي المحسوب من التسجيلات (كغ/أسبوع) — null إذا غير متاح
  final double? actualRateKgPerWeek;

  /// التاريخ المتوقع عند الإيقاع الفعلي — null إذا غير قابل للحساب
  final DateTime? projectedDate;

  /// أبكر/أحدث تاريخ متوقع عند النطاق الافتراضي — بس عند usingAssumedRate
  final DateTime? assumedEarliest;
  final DateTime? assumedLatest;

  const GoalProjection._({
    required this.currentKg,
    required this.targetKg,
    required this.remainingKg,
    required this.reached,
    required this.offTrack,
    required this.usingAssumedRate,
    required this.actualRateKgPerWeek,
    required this.projectedDate,
    required this.assumedEarliest,
    required this.assumedLatest,
  });

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  factory GoalProjection.compute({
    required List<WeightEntry> weights,
    required double currentKg,
    required double targetKg,
    DateTime? now,
  }) {
    final today = _dayOnly(now ?? DateTime.now());
    final remaining = currentKg - targetKg;
    if (remaining <= 0) {
      return GoalProjection._(
        currentKg: currentKg,
        targetKg: targetKg,
        remainingKg: remaining,
        reached: true,
        offTrack: false,
        usingAssumedRate: false,
        actualRateKgPerWeek: null,
        projectedDate: null,
        assumedEarliest: null,
        assumedLatest: null,
      );
    }

    // الإيقاع الفعلي: بنجرّب نافذة آخر 28 يوماً أولاً، وبنرجع لكل السجل
    double? rate;
    final sorted = [...weights]..sort((a, b) => a.date.compareTo(b.date));
    if (sorted.isNotEmpty) {
      final lastDay = _dayOnly(sorted.last.date);
      final windowStart = lastDay.subtract(const Duration(days: 28));
      final window =
          sorted.where((w) => !_dayOnly(w.date).isBefore(windowStart)).toList();
      rate = _rateFrom(window) ?? _rateFrom(sorted);
    }

    if (rate != null) {
      if (rate <= 0) {
        return GoalProjection._(
          currentKg: currentKg,
          targetKg: targetKg,
          remainingKg: remaining,
          reached: false,
          offTrack: true,
          usingAssumedRate: false,
          actualRateKgPerWeek: rate,
          projectedDate: null,
          assumedEarliest: null,
          assumedLatest: null,
        );
      }
      final effective = rate.clamp(0.05, 1.5).toDouble();
      final daysNeeded = (remaining / effective * 7).ceil();
      return GoalProjection._(
        currentKg: currentKg,
        targetKg: targetKg,
        remainingKg: remaining,
        reached: false,
        offTrack: false,
        usingAssumedRate: false,
        actualRateKgPerWeek: rate,
        projectedDate: today.add(Duration(days: daysNeeded)),
        assumedEarliest: null,
        assumedLatest: null,
      );
    }

    // ما في بيانات كافية: نطاق افتراضي محافظ 0.25–0.75 كغ/أسبوع
    final earliestDays = (remaining / 0.75 * 7).ceil();
    final latestDays = (remaining / 0.25 * 7).ceil();
    return GoalProjection._(
      currentKg: currentKg,
      targetKg: targetKg,
      remainingKg: remaining,
      reached: false,
      offTrack: false,
      usingAssumedRate: true,
      actualRateKgPerWeek: null,
      projectedDate: null,
      assumedEarliest: today.add(Duration(days: earliestDays)),
      assumedLatest: today.add(Duration(days: latestDays)),
    );
  }

  /// إيقاع النزول (كغ/أسبوع) من أول تسجيل لآخر تسجيل بالقائمة،
  /// أو null إذا ما في يومين مختلفين على الأقل
  static double? _rateFrom(List<WeightEntry> entries) {
    if (entries.length < 2) return null;
    final first = entries.first;
    final last = entries.last;
    final spanDays =
        _dayOnly(last.date).difference(_dayOnly(first.date)).inDays;
    if (spanDays < 1) return null;
    return (first.weightKg - last.weightKg) / spanDays * 7;
  }
}

/// تفصيل معدل الحرق اليومي (TDEE) وأهداف السعرات لشاشة
/// «معدل حرقك اليومي» — كلها تقديرات بصيغة Mifflin-St Jeor القياسية،
/// وبتتحدث مع آخر وزن مسجّل. الأهداف بعد تطبيق حد الأمان:
/// ما بينعرض هدف تحت 1200 سعرة (أنثى) / 1500 سعرة (ذكر) أبداً.
class TdeeResult {
  /// الوزن المستخدم بالحساب (آخر وزن مسجّل، أو وزن التقييم إذا ما في تسجيلات)
  final double weightKg;

  /// الحرق الأساسي BMR (سعرة/يوم) — Mifflin-St Jeor
  final double bmrValue;

  /// معامل النشاط المستخدم ووصفه العربي
  final double activityFactor;
  final String activityLabel;

  /// مستوى النشاط كان افتراضياً (ما في قيمة صالحة بالملف)
  final bool activityAssumed;

  /// الحرق الكلي اليومي TDEE = BMR × معامل النشاط (سعرة/يوم)
  final double tdeeValue;

  /// حد الأمان الأدنى للسعرات (1200 أنثى / 1500 ذكر)
  final int safetyFloor;

  const TdeeResult._({
    required this.weightKg,
    required this.bmrValue,
    required this.activityFactor,
    required this.activityLabel,
    required this.activityAssumed,
    required this.tdeeValue,
    required this.safetyFloor,
  });

  factory TdeeResult.compute(UserProfile p, double currentWeightKg) {
    final bmrValue = HealthCalculations.bmr(
        weightKg: currentWeightKg,
        heightCm: p.heightCm,
        age: p.age,
        isMale: p.isMale);
    final act = HealthCalculations.activityFactor(p.activityLevel);
    return TdeeResult._(
      weightKg: currentWeightKg,
      bmrValue: bmrValue,
      activityFactor: act.factor,
      activityLabel: act.label,
      activityAssumed: act.assumed,
      tdeeValue: bmrValue * act.factor,
      safetyFloor: HealthCalculations.safetyFloorKcal(p.isMale),
    );
  }

  /// سعرات الثبات = الحرق الكلي نفسه
  int get maintenanceKcal => tdeeValue.round();

  /// السعرات الخام قبل حد الأمان: ثبات = TDEE، ‏−0.5 كغ/أسبوع = TDEE−500،
  /// ‏−1 كغ/أسبوع = TDEE−1000 (كيلو الدهون ≈ 7700 سعرة)
  double _rawFor(CalorieGoal goal) => switch (goal) {
        CalorieGoal.maintain => tdeeValue,
        CalorieGoal.loseHalf => tdeeValue - 500,
        CalorieGoal.loseOne => tdeeValue - 1000,
      };

  /// هدف سعرات خيار معيّن بعد تطبيق حد الأمان — ما بينزل تحت الحد أبداً
  int kcalFor(CalorieGoal goal) =>
      math.max(_rawFor(goal).round(), safetyFloor);

  /// هل انضغط هدف هالخيار لحد الأمان؟ (العجز المطلوب أكبر من الآمن)
  bool clampedFor(CalorieGoal goal) => _rawFor(goal).round() < safetyFloor;
}
