import 'package:flutter/material.dart';
import '../config.dart';
import '../data/calculations.dart';
import '../data/models.dart';
import '../data/plans.dart';
import '../services/notifications.dart';
import '../services/storage.dart';
import '../widgets/weight_chart.dart';
import 'calorie_screen.dart';
import 'challenges_screen.dart';
import 'drinks_screen.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';
import 'share_card_screen.dart';
import 'tdee_screen.dart';

/// الشاشة الرئيسية: مؤشرات الجسم + رسم الوزن + تسجيل وزن + رسالة تحفيزية
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  UserProfile? _profile;
  List<WeightEntry> _weights = [];
  int _streak = 0;
  int _todayKcal = 0;
  int _todayProtein = 0;
  CalorieGoal? _calorieGoal;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _storage.loadProfile();
    final weights = await _storage.loadWeights();
    final streak = await _storage.currentStreak();
    final foodToday = await _storage.loadFoodLog(DateTime.now());
    final calorieGoal = await _storage.loadCalorieGoal();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _weights = weights;
      _streak = streak;
      _calorieGoal = calorieGoal;
      _todayKcal =
          foodToday.fold(0.0, (sum, e) => sum + e.kcal).round();
      _todayProtein =
          foodToday.fold(0.0, (sum, e) => sum + e.protein).round();
      _loading = false;
    });
    // إعادة جدولة التذكيرات حسب الإعدادات المحفوظة (بتسكت إذا فشلت)
    if (profile != null) {
      final reminders = await _storage.loadReminders();
      final notif = NotificationService();
      await notif.init();
      await notif.scheduleAll(reminders, profile);
    }
  }

  double get _currentWeight =>
      _weights.isNotEmpty ? _weights.last.weightKg : (_profile?.startWeightKg ?? 0);

  Future<void> _logWeight() async {
    final ctrl = TextEditingController(text: _currentWeight.toStringAsFixed(1));
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تسجيل وزن اليوم'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
              labelText: 'الوزن (كغ)', border: OutlineInputBorder()),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text);
              if (v != null && v > 30 && v < 350) Navigator.pop(ctx, v);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result != null) {
      await _storage.addWeight(WeightEntry(DateTime.now(), result));
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تسجّل وزن اليوم ✅ كفّي هيك!')),
      );
    }
  }

  Future<void> _editTarget() async {
    final profile = _profile;
    if (profile == null) return;
    final initial = profile.targetWeightKg ??
        (_currentWeight - 5).clamp(30, 350).toDouble();
    final ctrl = TextEditingController(text: initial.toStringAsFixed(1));
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('وزن الهدف'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'الوزن الهدف (كغ)', border: OutlineInputBorder()),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            const Text(
              'اختار هدف واقعي اتفقت عليه مع طبيبك — التوقّع بينحسب من إيقاعك الفعلي وبيتحدث مع كل تسجيل.',
              style: TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('إلغاء')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text);
              if (v == null || v < 30 || v > 350) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('أدخل وزن هدف صحيح بين 30 و350 كغ')),
                );
                return;
              }
              if (v >= _currentWeight) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                      content: Text('هدف النزول لازم يكون أقل من وزنك الحالي')),
                );
                return;
              }
              Navigator.pop(ctx, v);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result != null) {
      profile.targetWeightKg = result;
      await _storage.saveProfile(profile);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تسجّل هدفك 🎯 يلا نوصله خطوة بخطوة')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final profile = _profile;
    if (profile == null || profile.pattern == null) {
      return const Scaffold(
        body: Center(child: Text('صار خطأ بتحميل بياناتك — أعد فتح التطبيق')),
      );
    }
    final metrics = BodyMetrics.compute(profile, _currentWeight);
    final tdee = TdeeResult.compute(profile, _currentWeight);
    final lost = profile.startWeightKg - _currentWeight;
    final plan = planFor(profile.pattern!);
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: Text(AppConfig.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'التذكيرات',
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(
                    builder: (_) => const RemindersScreen()))
                .then((_) => _load()),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'حول التطبيق وتنبيهات طبية',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('تنبيه طبي مهم'),
                content: SingleChildScrollView(
                  child: Text(
                      '${AppConfig.disclaimer}\n\n🚨 ${AppConfig.redFlags}',
                      style: const TextStyle(height: 1.6)),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('فهمت')),
                ],
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // بطاقة الترحيب والتحفيز
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.teal.shade600, Colors.teal.shade400],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile.name.isEmpty
                      ? 'أهلاً فيك 🌿'
                      : 'أهلاً ${profile.name} 🌿',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  dailyMotivation(today),
                  style: const TextStyle(color: Colors.white, height: 1.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _chip('نمطك: ${profile.pattern!.emoji} ${profile.pattern!.arabicName}'),
                    const SizedBox(width: 8),
                    if (_streak > 0) _chip('🔥 سلسلة التزام: $_streak يوم'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // الوزن الحالي والتقدم
          Row(
            children: [
              Expanded(
                child: _statCard(
                  'وزنك الحالي',
                  '${_currentWeight.toStringAsFixed(1)} كغ',
                  lost > 0
                      ? 'نزلت ${lost.toStringAsFixed(1)} كغ من البداية 🎉'
                      : lost < 0
                          ? 'أعلى من البداية بـ ${(-lost).toStringAsFixed(1)} كغ — ولا يهمك، كفّي'
                          : 'هي نقطة البداية — يلا نبلّش',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  'مؤشر كتلة الجسم BMI',
                  metrics.bmiValue.toStringAsFixed(1),
                  metrics.bmiCat,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statCard(
                  'دهون الجسم',
                  '${metrics.bodyFatPct.toStringAsFixed(1)}%',
                  metrics.bodyFatFromClinic
                      ? 'من قياس العيادة'
                      : 'تقدير تقريبي بالصيغ الحسابية',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  'كتلة العضلات',
                  '${metrics.muscleKg.toStringAsFixed(1)} كغ',
                  metrics.muscleFromClinic
                      ? 'من قياس العيادة'
                      : 'تقدير تقريبي بالصيغ الحسابية',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _miniStat('🔥 سعرات مقترحة',
                      '${metrics.caloriesMin}–${metrics.caloriesMax}'),
                  _miniStat('💧 ماء يومياً',
                      '${(metrics.waterMl / 1000).toStringAsFixed(1)} لتر'),
                  _miniStat('🥩 بروتين يومياً', '${metrics.proteinG} غ'),
                ],
              ),
            ),
          ),
          const Text(
            'السعرات والبروتين إرشادات عامة تقريبية — النظام النهائي بيحدده طبيبك.',
            style: TextStyle(fontSize: 11, color: Colors.black45),
          ),
          const SizedBox(height: 12),

          // بطاقة الهدف والتوقّع
          _goalCard(profile),
          const SizedBox(height: 16),

          // رسم التقدم
          const Text('تقدم الوزن',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          WeightChart(entries: _weights),
          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _logWeight,
            icon: const Icon(Icons.monitor_weight_outlined),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('سجّل وزن اليوم', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => PlanScreen(plan: plan)),
            ),
            icon: const Icon(Icons.restaurant_menu),
            label: const Text('خطتي اليومية حسب نمطي'),
          ),
          const SizedBox(height: 12),

          // بطاقة مدمجة: سعرات اليوم + معدل الحرق اليومي بسطر واحد،
          // تحت زر الخطة اليومية مباشرة — منطقتان قابلتان للضغط:
          // العلوية بتفتح حاسبة السعرات والسفلية بتفتح شاشة الحرق (TDEE)
          Card(
            child: Column(
              children: [
                InkWell(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12)),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(
                          builder: (_) => const CalorieScreen()))
                      .then((_) => _load()),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.calculate_outlined,
                            color: Colors.teal, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _calorieGoal != null
                                    ? 'سعرات اليوم: $_todayKcal من هدفك '
                                        '${tdee.kcalFor(_calorieGoal!)} سعرة'
                                    : 'سعرات اليوم: $_todayKcal من '
                                        '~${((metrics.caloriesMin + metrics.caloriesMax) / 2).round()} سعرة',
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _todayKcal == 0
                                    ? 'لسا ما سجّلت أكل اليوم — اضغط وسجّل وجبتك'
                                    : 'بروتين اليوم: $_todayProtein غ • '
                                        'اضغط لفتح حاسبة السعرات',
                                style: const TextStyle(
                                    fontSize: 12.5, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_back_ios,
                            size: 16, color: Colors.black38),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 54),
                InkWell(
                  borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(12)),
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(
                          builder: (_) => const TdeeScreen()))
                      .then((_) => _load()),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(Icons.local_fire_department_outlined,
                            color: Colors.teal, size: 28),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'معدل حرقك اليومي: ~${tdee.maintenanceKcal} سعرة',
                                style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _calorieGoal != null
                                    ? 'هدفك: ${_calorieGoal!.arabicName} — '
                                        '${tdee.kcalFor(_calorieGoal!)} سعرة باليوم '
                                        '• اضغط للتفاصيل'
                                    : 'حرقك الأساسي ${tdee.bmrValue.round()} سعرة '
                                        '• اضغط لتشوف التفاصيل وتختار هدف سعراتك',
                                style: const TextStyle(
                                    fontSize: 12.5, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.arrow_back_ios,
                            size: 16, color: Colors.black38),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DrinksScreen()),
            ),
            icon: const Icon(Icons.local_drink_outlined),
            label: const Text('مشروبات تدعم الحرق — شو بيقول العلم؟'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(
                    builder: (_) => const ChallengesScreen()))
                .then((_) => _load()),
            icon: const Icon(Icons.emoji_events_outlined),
            label: const Text('تحدياتي وشاراتي'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ShareCardScreen()),
            ),
            icon: const Icon(Icons.share_outlined),
            label: const Text('بطاقة إنجازي — شارك تقدمك'),
          ),
          if (profile.usesInjection) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '💉 ${plan.injectionDayNote}',
                style: const TextStyle(height: 1.6),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            '🚨 ${AppConfig.redFlags}',
            style: TextStyle(fontSize: 12, color: Colors.red, height: 1.6),
          ),
        ],
      ),
    );
  }

  /// بطاقة «إيمتى بوصل لهدفي؟» — توقّع تقريبي حسب الإيقاع الفعلي،
  /// أو نطاق افتراضي محافظ إذا ما في تسجيلات كافية. بدون وعود بنتائج.
  Widget _goalCard(UserProfile profile) {
    final target = profile.targetWeightKg;
    if (target == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.flag_outlined, color: Colors.teal, size: 24),
                  SizedBox(width: 10),
                  Text('إيمتى بوصل لهدفي؟',
                      style: TextStyle(
                          fontSize: 15.5, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'حدّد وزن هدفك، وبنحسبّلك توقّعاً تقريبياً لموعد الوصول '
                'حسب إيقاع نزولك الفعلي — وبيتحدث مع كل وزن جديد بتسجّله.',
                style: TextStyle(fontSize: 13, color: Colors.black54, height: 1.55),
              ),
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: _editTarget,
                child: const Text('تحديد وزن الهدف'),
              ),
            ],
          ),
        ),
      );
    }

    final p = GoalProjection.compute(
      weights: _weights,
      currentKg: _currentWeight,
      targetKg: target,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.flag, color: Colors.teal, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'هدفك: ${target.toStringAsFixed(1)} كغ',
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'تعديل الهدف',
                  onPressed: _editTarget,
                ),
              ],
            ),
            if (p.reached) ...[
              const Text(
                '🎉 وصلت لهدفك — أو حتى تجاوزته! هلأ الهدف صار الثبات، '
                'وكفّي عاداتك اللي وصّلتك لهون.',
                style: TextStyle(fontSize: 13.5, height: 1.55),
              ),
            ] else ...[
              Text(
                'باقي لك ${p.remainingKg.toStringAsFixed(1)} كغ '
                '(من ${_currentWeight.toStringAsFixed(1)} لـ ${target.toStringAsFixed(1)} كغ)',
                style: const TextStyle(fontSize: 13.5, color: Colors.black87),
              ),
              const SizedBox(height: 6),
              if (p.usingAssumedRate) ...[
                Text(
                  'سجّل وزنك كم يوم وبيظهر توقّعك الأدق حسب إيقاعك. '
                  'كتقدير أولي بنطاق نزول محافظ (0.25–0.75 كغ/أسبوع)، '
                  'ممكن توصل بين ${formatArabicDate(p.assumedEarliest!)} '
                  'و ${formatArabicDate(p.assumedLatest!)}.',
                  style: const TextStyle(
                      fontSize: 14, height: 1.6, fontWeight: FontWeight.w600),
                ),
              ] else if (p.offTrack) ...[
                const Text(
                  'حسب تسجيلاتك، إيقاعك الحالي ما عم يقرّبك من الهدف. '
                  'هاد طبيعي وبيصير — راجع خطتك مع طبيبك، وأحياناً تعديل '
                  'صغير بيرجّعك عالطريق.',
                  style: TextStyle(fontSize: 14, height: 1.6),
                ),
              ] else ...[
                Text(
                  'بهالإيقاع (حوالي ${p.actualRateKgPerWeek!.toStringAsFixed(2)} كغ/أسبوع) '
                  'بتوصل هدفك حوالي ${formatArabicDate(p.projectedDate!)}.',
                  style: const TextStyle(
                      fontSize: 14, height: 1.6, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 6),
              const Text(
                'تقدير تقريبي بيتغيّر مع التزامك ووزنك — ومو وعد بنتيجة.',
                style: TextStyle(fontSize: 11, color: Colors.black45),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _chip(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.22),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: const TextStyle(color: Colors.white, fontSize: 12.5)),
      );

  Widget _statCard(String title, String value, String sub) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(color: Colors.black54, fontSize: 13)),
              const SizedBox(height: 4),
              Text(value,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(sub,
                  style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ),
      );

  Widget _miniStat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: Colors.black54)),
          Text(value,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        ],
      );
}
