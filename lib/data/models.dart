/// نماذج البيانات الأساسية للتطبيق — كلها محلية، بدون حسابات أو سحابة

enum HungerPattern { lion, wolf, fox, bear }

extension HungerPatternInfo on HungerPattern {
  String get arabicName {
    switch (this) {
      case HungerPattern.lion:
        return 'الأسد';
      case HungerPattern.wolf:
        return 'الذئب';
      case HungerPattern.fox:
        return 'الثعلب';
      case HungerPattern.bear:
        return 'الدب';
    }
  }

  String get emoji {
    switch (this) {
      case HungerPattern.lion:
        return '🦁';
      case HungerPattern.wolf:
        return '🐺';
      case HungerPattern.fox:
        return '🦊';
      case HungerPattern.bear:
        return '🐻';
    }
  }

  String get shortDesc {
    switch (this) {
      case HungerPattern.lion:
        return 'جوع الحجم: ما بتشبع إلا إذا كانت الكمية كبيرة';
      case HungerPattern.wolf:
        return 'الجوع السريع المتكرر: بتشبع بسرعة وبتجوع بعد ساعة';
      case HungerPattern.fox:
        return 'الجوع العاطفي: بتاكل وقت التوتر مو وقت الجوع';
      case HungerPattern.bear:
        return 'الحرق البطيء: بتاكل قليل ووزنك ما عم ينزل';
    }
  }

  String get fullExplanation {
    switch (this) {
      case HungerPattern.lion:
        return 'نمطك هو «الأسد»: إشارة الشبع عندك بتتأخر، فبتحتاج كمية كبيرة '
            'لتحس إنك شبعت. هاد مو ضعف إرادة — هاد نمط جوع. العلاج بيتركّز '
            'على استراتيجية شبع ذكية: ترتيب الأكل وحجم اللقمة وسرعتها '
            'بيفرقوا معك أكتر من الحرمان.';
      case HungerPattern.wolf:
        return 'نمطك هو «الذئب»: بتشبع بسرعة بس بترجع تجوع بعد وقت قصير، '
            'غالباً بسبب تقلّب سكر الدم ووجبات خفيفة متقطعة. العلاج بيتركّز '
            'على تنظيم مواعيد الوجبات وبناء وجبة بتضل تشبّعك لفترة أطول.';
      case HungerPattern.fox:
        return 'نمطك هو «الثعلب»: أكلُك مرتبط بالمزاج والتوتر أكتر من '
            'الجوع الحقيقي. العلاج بيتركّز على النوم، إدارة التوتر، '
            'وبدائل غير الأكل لوقت الضغط — قبل أي نظام غذائي.';
      case HungerPattern.bear:
        return 'نمطك هو «الدب»: بتاكل كميات قليلة ومع هيك الوزن ثابت أو '
            'عم يزيد ببطء. غالباً الجسم متأقلم على حرق أقل، وأحياناً في '
            'أسباب طبية متل الغدة أو أدوية معينة. العلاج بيتركّز على '
            'الحركة وبناء العضل، مع تقييم طبي إذا ضل الوزن ثابت رغم الالتزام.';
    }
  }
}

/// بيانات التقييم الأولي للمريض
class UserProfile {
  String name;
  int age;
  bool isMale;
  double heightCm;
  double startWeightKg;
  int activityLevel; // 0 قليل, 1 متوسط, 2 عالي
  bool usesInjection;
  int? injectionWeekday; // 0=الاثنين ... 6=الأحد (DateTime.weekday-1)
  String? injectionTime; // "HH:mm"
  List<String> medicalFlags;
  HungerPattern? pattern;

  // وزن الهدف (كغ) — اختياري، بيحدده المريض وبيقدر يعدّله من الرئيسية
  double? targetWeightKg;

  // قراءات العيادة اليدوية (بتتغلب على التقديرات إذا موجودة)
  double? clinicBodyFatPct;
  double? clinicMuscleKg;

  UserProfile({
    this.name = '',
    this.age = 35,
    this.isMale = true,
    this.heightCm = 170,
    this.startWeightKg = 90,
    this.activityLevel = 1,
    this.usesInjection = false,
    this.injectionWeekday,
    this.injectionTime,
    this.medicalFlags = const [],
    this.pattern,
    this.targetWeightKg,
    this.clinicBodyFatPct,
    this.clinicMuscleKg,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'age': age,
        'isMale': isMale,
        'heightCm': heightCm,
        'startWeightKg': startWeightKg,
        'activityLevel': activityLevel,
        'usesInjection': usesInjection,
        'injectionWeekday': injectionWeekday,
        'injectionTime': injectionTime,
        'medicalFlags': medicalFlags,
        'pattern': pattern?.index,
        'targetWeightKg': targetWeightKg,
        'clinicBodyFatPct': clinicBodyFatPct,
        'clinicMuscleKg': clinicMuscleKg,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] ?? '',
        age: j['age'] ?? 35,
        isMale: j['isMale'] ?? true,
        heightCm: (j['heightCm'] ?? 170).toDouble(),
        startWeightKg: (j['startWeightKg'] ?? 90).toDouble(),
        activityLevel: j['activityLevel'] ?? 1,
        usesInjection: j['usesInjection'] ?? false,
        injectionWeekday: j['injectionWeekday'],
        injectionTime: j['injectionTime'],
        medicalFlags: List<String>.from(j['medicalFlags'] ?? []),
        pattern: j['pattern'] != null
            ? HungerPattern.values[j['pattern'] as int]
            : null,
        // بيانات النسخ القديمة ما فيها هالمفتاح — بترجع null بأمان
        targetWeightKg: j['targetWeightKg']?.toDouble(),
        clinicBodyFatPct: j['clinicBodyFatPct']?.toDouble(),
        clinicMuscleKg: j['clinicMuscleKg']?.toDouble(),
      );
}

/// سجل وزن واحد
class WeightEntry {
  final DateTime date;
  final double weightKg;
  WeightEntry(this.date, this.weightKg);

  Map<String, dynamic> toJson() =>
      {'d': date.toIso8601String(), 'w': weightKg};
  factory WeightEntry.fromJson(Map<String, dynamic> j) =>
      WeightEntry(DateTime.parse(j['d']), (j['w'] as num).toDouble());
}

/// إعدادات التذكير اليومي والأسبوعي
class ReminderSettings {
  bool dailyWeighInEnabled;
  String dailyTime; // "HH:mm"
  bool waterEnabled;
  bool walkEnabled;
  ReminderSettings({
    this.dailyWeighInEnabled = true,
    this.dailyTime = '08:00',
    this.waterEnabled = true,
    this.walkEnabled = false,
  });
  Map<String, dynamic> toJson() => {
        'dailyWeighInEnabled': dailyWeighInEnabled,
        'dailyTime': dailyTime,
        'waterEnabled': waterEnabled,
        'walkEnabled': walkEnabled,
      };
  factory ReminderSettings.fromJson(Map<String, dynamic> j) => ReminderSettings(
        dailyWeighInEnabled: j['dailyWeighInEnabled'] ?? true,
        dailyTime: j['dailyTime'] ?? '08:00',
        waterEnabled: j['waterEnabled'] ?? true,
        walkEnabled: j['walkEnabled'] ?? false,
      );
}

/// هدف السعرات اليومي اللي بيختاره المريض من شاشة «معدل حرقك اليومي»:
/// ثبات، أو نزول تدريجي ~0.5 كغ/أسبوع، أو نزول أسرع ~1 كغ/أسبوع.
/// بينحفظ محلياً كمؤشر (index) بمفتاح تخزين مستقل.
enum CalorieGoal { maintain, loseHalf, loseOne }

extension CalorieGoalInfo on CalorieGoal {
  String get arabicName {
    switch (this) {
      case CalorieGoal.maintain:
        return 'ثبات الوزن';
      case CalorieGoal.loseHalf:
        return 'نزول ~0.5 كغ بالأسبوع';
      case CalorieGoal.loseOne:
        return 'نزول ~1 كغ بالأسبوع';
    }
  }

  String get shortDesc {
    switch (this) {
      case CalorieGoal.maintain:
        return 'بتاكل قد ما بتحرق — وزنك بيضل ثابت تقريباً';
      case CalorieGoal.loseHalf:
        return 'عجز ~500 سعرة باليوم عن حرقك — الإيقاع التدريجي الآمن';
      case CalorieGoal.loseOne:
        return 'عجز ~1000 سعرة باليوم عن حرقك — إيقاع أسرع، بيحتاج التزام أدق';
    }
  }
}
