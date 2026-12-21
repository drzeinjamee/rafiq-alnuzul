import 'package:flutter/material.dart';
import '../data/calculations.dart';
import '../data/models.dart';
import '../services/storage.dart';

/// شاشة «معدل حرقك اليومي»: الحرق الأساسي BMR والحرق الكلي TDEE
/// بصيغة Mifflin-St Jeor، وثلاثة أهداف سعرات (ثبات / ‏−0.5 / ‏−1
/// كغ بالأسبوع) بيختار المريض واحداً منها كهدف يومي — الاختيار
/// بينحفظ محلياً وبيستخدمه سجل السعرات للمقارنة اليومية.
/// كل الأرقام تقديرية وبتتحدث مع آخر وزن مسجّل، وما بينعرض أي هدف
/// تحت الحد الأدنى الآمن (1200 أنثى / 1500 ذكر).
class TdeeScreen extends StatefulWidget {
  const TdeeScreen({super.key});

  @override
  State<TdeeScreen> createState() => _TdeeScreenState();
}

class _TdeeScreenState extends State<TdeeScreen> {
  final _storage = StorageService();
  UserProfile? _profile;
  TdeeResult? _tdee;
  CalorieGoal? _goal;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _storage.loadProfile();
    final weights = await _storage.loadWeights();
    final goal = await _storage.loadCalorieGoal();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _goal = goal;
      _tdee = profile == null
          ? null
          : TdeeResult.compute(
              profile,
              weights.isNotEmpty
                  ? weights.last.weightKg
                  : profile.startWeightKg,
            );
      _loading = false;
    });
  }

  Future<void> _select(CalorieGoal goal) async {
    await _storage.saveCalorieGoal(goal);
    if (!mounted) return;
    setState(() => _goal = goal);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text('صار هدفك اليومي: ${goal.arabicName} '
              '(${_tdee!.kcalFor(goal)} سعرة) ✅')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_profile == null || _tdee == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('معدل حرقك اليومي')),
        body: const Center(
            child: Text('صار خطأ بتحميل بياناتك — أعد فتح التطبيق')),
      );
    }
    final t = _tdee!;

    return Scaffold(
      appBar: AppBar(title: const Text('معدل حرقك اليومي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'حرقك بينحسب بصيغة Mifflin-St Jeor من وزنك الحالي '
            '(${t.weightKg.toStringAsFixed(1)} كغ) وطولك وعمرك ومستوى '
            'نشاطك. أرقام تقديرية بتتحدث مع وزنك كل ما سجّلت وزناً جديداً.',
            style: const TextStyle(fontSize: 13, color: Colors.black54, height: 1.6),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _burnCard(
                  'الحرق الأساسي BMR',
                  '${t.bmrValue.round()} سعرة',
                  'جسمك بيحرقها حتى لو ضلّيت مرتاحاً كل اليوم',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _burnCard(
                  'حرقك الكلي TDEE',
                  '${t.maintenanceKcal} سعرة',
                  '${t.activityLabel} (×${t.activityFactor})',
                ),
              ),
            ],
          ),
          if (t.activityAssumed) ...[
            const SizedBox(height: 10),
            const Text(
              'ملاحظة: مستوى نشاطك ما كان محفوظاً بملفك، فاستخدمنا '
              'افتراض «نشاط خفيف» (×1.375) — الرقم تقريبي أكتر من العادة.',
              style: TextStyle(fontSize: 12, color: Colors.black45, height: 1.5),
            ),
          ],
          const SizedBox(height: 20),
          const Text('اختار هدف سعراتك اليومي',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 4),
          const Text(
            'الهدف اللي بتختاره بيصير هو رقم المقارنة بسجل سعراتك اليومي.',
            style: TextStyle(fontSize: 12.5, color: Colors.black54),
          ),
          const SizedBox(height: 10),
          for (final goal in CalorieGoal.values) ...[
            _goalRow(t, goal),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          const Text(
            'هالأرقام إرشادات عامة تقريبية — وكيلو الدهون ≈ 7700 سعرة، '
            'فالعجز اليومي بيتراكم على مهل. النظام النهائي بيحدده طبيبك '
            'المعالج، وإذا حسّيت بدوخة أو تعب شديد أو تساقط شعر، راجع '
            'طبيبك بدل ما تضغط على حالك.',
            style: TextStyle(fontSize: 12, color: Colors.black45, height: 1.6),
          ),
        ],
      ),
    );
  }

  Widget _burnCard(String title, String value, String sub) => Card(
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
                      fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(sub,
                  style: const TextStyle(fontSize: 12, color: Colors.black54, height: 1.45)),
            ],
          ),
        ),
      );

  /// صف هدف قابل للاختيار: اسمه وسعراته والعجز الفعلي عن الحرق،
  /// مع تنبيه حد الأمان إذا الهدف انضغط للحد الأدنى
  Widget _goalRow(TdeeResult t, CalorieGoal goal) {
    final kcal = t.kcalFor(goal);
    final clamped = t.clampedFor(goal);
    final selected = _goal == goal;
    final delta = t.maintenanceKcal - kcal;
    return Card(
      elevation: selected ? 2 : 0,
      color: selected ? Colors.teal.withValues(alpha: 0.06) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? Colors.teal : Colors.black12,
          width: selected ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _select(goal),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? Colors.teal : Colors.black38,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(goal.arabicName,
                              style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.bold)),
                        ),
                        Text('$kcal سعرة',
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.teal)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      delta > 0
                          ? 'أقل من حرقك اليومي بـ $delta سعرة'
                          : 'قد حرقك اليومي بالضبط — بدون عجز',
                      style:
                          const TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    const SizedBox(height: 4),
                    Text(goal.shortDesc,
                        style: const TextStyle(
                            fontSize: 12.5,
                            color: Colors.black54,
                            height: 1.5)),
                    if (clamped) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '⚠️ حدّ أدنى آمن (${t.safetyFloor} سعرة) — '
                          'أي نزول أسرع بيكون بإشراف طبيبك.',
                          style: const TextStyle(fontSize: 12.5, height: 1.5),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
