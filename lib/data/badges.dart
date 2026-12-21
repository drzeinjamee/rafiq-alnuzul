import 'challenges.dart';
import 'models.dart';

/// شارات الإنجاز — كلها مشتقة من بيانات موجودة أصلاً بالتطبيق
/// (سجل الوزن، سجل الأكل، التحديات المكتملة)، بدون أي تتبّع إضافي.

class BadgeDef {
  final String id;
  final String emoji;
  final String title;
  final String description;

  const BadgeDef({
    required this.id,
    required this.emoji,
    required this.title,
    required this.description,
  });
}

/// نتيجة تقييم شارة: تاريخ الإنجاز أو null إذا لسا ما تحقّقت
class BadgeResult {
  final BadgeDef def;
  final DateTime? earnedDate;

  const BadgeResult(this.def, this.earnedDate);

  bool get earned => earnedDate != null;
}

/// البيانات اللي بيحتاجها تقييم الشارات — بتتجمع من التخزين مرة وحدة
class BadgeStats {
  /// تسجيلات الوزن مرتبة تصاعدياً بالتاريخ
  final List<WeightEntry> weights;
  final double startWeightKg;
  final double? targetWeightKg;

  /// الأيام اللي فيها تسجيل أكل، مرتبة ومميزة
  final List<DateTime> foodDays;
  final List<CompletedChallenge> completed;

  const BadgeStats({
    required this.weights,
    required this.startWeightKg,
    required this.targetWeightKg,
    required this.foodDays,
    required this.completed,
  });
}

const List<BadgeDef> kBadgeDefs = [
  BadgeDef(
    id: 'first_step',
    emoji: '🌱',
    title: 'أول خطوة',
    description: 'سجّلت أول وزن إلك بالتطبيق',
  ),
  BadgeDef(
    id: 'streak_7',
    emoji: '🔥',
    title: 'أسبوع التزام',
    description: 'سلسلة تسجيل وزن 7 أيام متتالية',
  ),
  BadgeDef(
    id: 'food_first',
    emoji: '🍽️',
    title: 'أول سجل أكل',
    description: 'سجّلت أول وجبة بحاسبة السعرات',
  ),
  BadgeDef(
    id: 'food_week',
    emoji: '📅',
    title: 'أسبوع سعرات',
    description: 'سجّلت أكلك بـ7 أيام مختلفة',
  ),
  BadgeDef(
    id: 'lost_2',
    emoji: '⚖️',
    title: 'نزلت 2 كغ',
    description: 'خسرت أول 2 كغ من وزن البداية',
  ),
  BadgeDef(
    id: 'lost_5',
    emoji: '🏅',
    title: 'نزلت 5 كغ',
    description: 'خسرت 5 كغ من وزن البداية',
  ),
  BadgeDef(
    id: 'lost_10',
    emoji: '🏆',
    title: 'نزلت 10 كغ',
    description: 'خسرت 10 كغ من وزن البداية',
  ),
  BadgeDef(
    id: 'halfway',
    emoji: '🎯',
    title: 'نص الطريق',
    description: 'قطعت نصف المسافة لوزن هدفك',
  ),
  BadgeDef(
    id: 'challenge_1',
    emoji: '🥇',
    title: 'أول تحدٍّ مكتمل',
    description: 'أنجزت أول تحدي 7 أيام للآخر',
  ),
  BadgeDef(
    id: 'challenge_3',
    emoji: '👑',
    title: 'بطل التحديات',
    description: 'أنجزت 3 تحديات كاملة',
  ),
];

/// أول تاريخ وصل فيه النزول التراكمي لعتبة معيّنة (أو null)
DateTime? _firstDateLossReached(List<WeightEntry> weights, double startKg, double thresholdKg) {
  for (final w in weights) {
    if (startKg - w.weightKg >= thresholdKg) return w.date;
  }
  return null;
}

/// تاريخ إكمال أول سلسلة من [n] أيام متتالية بتسجيلات الوزن (أو null)
DateTime? _firstStreakDate(List<WeightEntry> weights, int n) {
  if (weights.isEmpty) return null;
  var run = 1;
  for (var i = 1; i < weights.length; i++) {
    final prev = dayOnly(weights[i - 1].date);
    final cur = dayOnly(weights[i].date);
    if (cur.difference(prev).inDays == 1) {
      run++;
      if (run >= n) return cur;
    } else if (cur.difference(prev).inDays > 1) {
      run = 1;
    }
    // تسجيل بنفس اليوم ما بيكسر السلسلة ولا بيزيدها (سجل واحد باليوم أصلاً)
  }
  return null;
}

/// تقييم كل الشارات حسب البيانات الحالية
List<BadgeResult> evaluateBadges(BadgeStats s) {
  final dates = <String, DateTime?>{};

  dates['first_step'] = s.weights.isNotEmpty ? s.weights.first.date : null;
  dates['streak_7'] = _firstStreakDate(s.weights, 7);
  dates['food_first'] = s.foodDays.isNotEmpty ? s.foodDays.first : null;
  dates['food_week'] = s.foodDays.length >= 7 ? s.foodDays[6] : null;
  dates['lost_2'] = _firstDateLossReached(s.weights, s.startWeightKg, 2);
  dates['lost_5'] = _firstDateLossReached(s.weights, s.startWeightKg, 5);
  dates['lost_10'] = _firstDateLossReached(s.weights, s.startWeightKg, 10);

  // نص الطريق: بس إذا في هدف والنزول المطلوب موجب أصلاً
  DateTime? halfway;
  final target = s.targetWeightKg;
  if (target != null) {
    final totalToLose = s.startWeightKg - target;
    if (totalToLose > 0) {
      halfway = _firstDateLossReached(s.weights, s.startWeightKg, totalToLose / 2);
    }
  }
  dates['halfway'] = halfway;

  final sortedCompleted = [...s.completed]
    ..sort((a, b) => a.completedDate.compareTo(b.completedDate));
  dates['challenge_1'] =
      sortedCompleted.isNotEmpty ? sortedCompleted.first.completedDate : null;
  dates['challenge_3'] =
      sortedCompleted.length >= 3 ? sortedCompleted[2].completedDate : null;

  return kBadgeDefs.map((d) => BadgeResult(d, dates[d.id])).toList();
}
