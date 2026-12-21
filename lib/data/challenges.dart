/// نظام التحديات المحلي: تحديات 7 أيام بسيطة، بدون حسابات أو خوادم.
/// نوعان من الإنجاز: تلقائي (بينقرأ من سجل الوزن/الأكل) ويدوي
/// (المريض بيأكّد بنفسه بضغطة «أنجزت اليوم»).

/// كيف بينحسب إنجاز يوم التحدي
enum ChallengeKind {
  /// تلقائي: في تسجيل وزن بهاليوم
  autoWeight,

  /// تلقائي: في تسجيل أكل بهاليوم
  autoFood,

  /// يدوي: تأكيد ذاتي (ماء)
  manualWater,

  /// يدوي: تأكيد ذاتي (مشي)
  manualWalk,
}

/// تعريف تحدي جاهز بالقائمة المدمجة
class ChallengeDef {
  final String id;
  final String emoji;
  final String title;
  final String description;
  final ChallengeKind kind;

  const ChallengeDef({
    required this.id,
    required this.emoji,
    required this.title,
    required this.description,
    required this.kind,
  });

  bool get isManual =>
      kind == ChallengeKind.manualWater || kind == ChallengeKind.manualWalk;
}

/// قائمة التحديات المتاحة — كلها 7 أيام
const List<ChallengeDef> kChallenges = [
  ChallengeDef(
    id: 'weight_week',
    emoji: '⚖️',
    title: 'تحدي الميزان',
    description: 'سجّل وزنك كل يوم لمدة 7 أيام — الميزان اليومي بيبني الوعي وبيثبّت العادة.',
    kind: ChallengeKind.autoWeight,
  ),
  ChallengeDef(
    id: 'food_week',
    emoji: '🍽️',
    title: 'تحدي السعرات',
    description: 'سجّل أكلك بحاسبة السعرات كل يوم لمدة 7 أيام — اللي بينكتب بينضبط.',
    kind: ChallengeKind.autoFood,
  ),
  ChallengeDef(
    id: 'water_week',
    emoji: '💧',
    title: 'تحدي الماء',
    description: 'اشرب هدفك اليومي من الماء لمدة 7 أيام، وأكّد بنفسك كل يوم بضغطة.',
    kind: ChallengeKind.manualWater,
  ),
  ChallengeDef(
    id: 'walk_week',
    emoji: '🚶',
    title: 'تحدي المشي',
    description: 'امشِ مشيتك اليومية (20–30 دقيقة أو خطواتك المعتادة) لمدة 7 أيام، وأكّد بنفسك كل يوم.',
    kind: ChallengeKind.manualWalk,
  ),
];

ChallengeDef? challengeById(String id) {
  for (final c in kChallenges) {
    if (c.id == id) return c;
  }
  return null;
}

/// مدة كل تحدي بالأيام
const int kChallengeDays = 7;

/// مقارنة تاريخين على مستوى اليوم فقط
bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// مفتاح يوم بصيغة yyyy-MM-dd — نفس صيغة مفاتيح سجل الأكل بالتخزين
String challengeDayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// التحدي الجاري حالياً (واحد بس بوقت واحد)
class ChallengeProgress {
  final String challengeId;
  final DateTime startDate; // يوم البداية (بدون وقت)

  ChallengeProgress({required this.challengeId, required this.startDate});

  /// آخر يوم بنافذة التحدي
  DateTime get endDate => dayOnly(startDate).add(const Duration(days: kChallengeDays - 1));

  /// أيام نافذة التحدي بالترتيب
  List<DateTime> get days => List.generate(
      kChallengeDays, (i) => dayOnly(startDate).add(Duration(days: i)));

  Map<String, dynamic> toJson() => {
        'id': challengeId,
        'start': dayOnly(startDate).toIso8601String(),
      };

  factory ChallengeProgress.fromJson(Map<String, dynamic> j) =>
      ChallengeProgress(
        challengeId: j['id'] as String,
        startDate: DateTime.parse(j['start'] as String),
      );
}

/// تحدي مكتمل — بينحفظ بسجل الإنجازات حتى تنعرض الشارة
class CompletedChallenge {
  final String challengeId;
  final DateTime completedDate;

  CompletedChallenge({required this.challengeId, required this.completedDate});

  Map<String, dynamic> toJson() => {
        'id': challengeId,
        'done': dayOnly(completedDate).toIso8601String(),
      };

  factory CompletedChallenge.fromJson(Map<String, dynamic> j) =>
      CompletedChallenge(
        challengeId: j['id'] as String,
        completedDate: DateTime.parse(j['done'] as String),
      );
}
