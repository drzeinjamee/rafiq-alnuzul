import 'package:flutter/material.dart';
import '../config.dart';
import '../data/calculations.dart';
import '../data/models.dart';
import '../data/plans.dart';
import '../services/notifications.dart';
import '../services/storage.dart';
import '../widgets/weight_chart.dart';
import 'plan_screen.dart';
import 'reminders_screen.dart';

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
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _weights = weights;
      _streak = streak;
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
