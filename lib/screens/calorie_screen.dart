import 'package:flutter/material.dart';
import '../data/calculations.dart';
import '../data/foods.dart';
import '../data/models.dart';
import '../services/storage.dart';

/// حاسبة السعرات: بحث بقاعدة أطعمة محلية + سجل أكل اليوم
/// بيقارن مجموع اليوم بنطاق السعرات المقترح للمستخدم.
class CalorieScreen extends StatefulWidget {
  const CalorieScreen({super.key});

  @override
  State<CalorieScreen> createState() => _CalorieScreenState();
}

class _CalorieScreenState extends State<CalorieScreen>
    with SingleTickerProviderStateMixin {
  final _storage = StorageService();
  final _searchCtrl = TextEditingController();
  late final TabController _tabs;

  UserProfile? _profile;
  BodyMetrics? _metrics;
  TdeeResult? _tdee;
  CalorieGoal? _goal;
  List<FoodLogEntry> _todayEntries = [];
  List<FoodItem> _results = kFoods;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _searchCtrl.addListener(_applySearch);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final profile = await _storage.loadProfile();
    final weights = await _storage.loadWeights();
    final entries = await _storage.loadFoodLog(DateTime.now());
    final goal = await _storage.loadCalorieGoal();
    if (!mounted) return;
    final currentWeight = profile == null
        ? 0.0
        : (weights.isNotEmpty
            ? weights.last.weightKg
            : profile.startWeightKg);
    setState(() {
      _profile = profile;
      _todayEntries = entries;
      _goal = goal;
      _metrics = profile == null
          ? null
          : BodyMetrics.compute(profile, currentWeight);
      _tdee =
          profile == null ? null : TdeeResult.compute(profile, currentWeight);
      _loading = false;
    });
  }

  void _applySearch() {
    setState(() => _results = searchFoods(_searchCtrl.text));
  }

  double get _totalKcal =>
      _todayEntries.fold(0.0, (sum, e) => sum + e.kcal);
  double get _totalProtein =>
      _todayEntries.fold(0.0, (sum, e) => sum + e.protein);

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  /// اختيار عدد الحصص لصنف معيّن ثم إضافته لسجل اليوم
  Future<void> _pickPortions(FoodItem food) async {
    var portions = 1.0;
    final added = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final kcal = food.kcal * portions;
          final protein = food.protein * portions;
          return SingleChildScrollView(
            child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${food.emoji} ${food.name}',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('الحصة: ${food.portion} — ${food.kcal} سعرة، '
                    '${_fmtNum(food.protein)} غ بروتين',
                    style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: 16),
                const Text('كم حصة أكلت؟',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final v in [0.5, 1.0, 2.0, 3.0])
                      ChoiceChip(
                        label: Text(v == 0.5 ? 'نصف حصة' : _fmtNum(v)),
                        selected: portions == v,
                        onSelected: (_) => setSheetState(() => portions = v),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      onPressed: portions > 0.5
                          ? () => setSheetState(() => portions -= 0.5)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 12),
                    Text('${_fmtNum(portions)} حصة',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 12),
                    IconButton.filledTonal(
                      onPressed: portions < 6
                          ? () => setSheetState(() => portions += 0.5)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'المجموع: ${kcal.round()} سعرة • ${_fmtNum(protein)} غ بروتين',
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.pop(ctx, true),
                    icon: const Icon(Icons.add_circle_outline),
                    label: const Text('أضف إلى سجل اليوم'),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
    if (added != true) return;
    await _storage.addFoodEntry(FoodLogEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      date: DateTime.now(),
      foodName: food.name,
      portionLabel: food.portion,
      portions: portions,
      kcal: food.kcal * portions,
      protein: food.protein * portions,
    ));
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('انضاف «${food.name}» لسجل اليوم ✅')),
    );
    _tabs.animateTo(1);
  }

  Future<void> _deleteEntry(FoodLogEntry entry) async {
    await _storage.removeFoodEntry(entry);
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('انحذف «${entry.foodName}» من سجل اليوم')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_profile == null || _metrics == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('حاسبة السعرات')),
        body: const Center(
            child: Text('صار خطأ بتحميل بياناتك — أعد فتح التطبيق')),
      );
    }
    final metrics = _metrics!;
    final total = _totalKcal;
    // إذا المريض اختار هدف سعرات من شاشة «معدل حرقك اليومي»، المقارنة
    // بتكون ضد هدفه مباشرة؛ وإلا بنضل على نطاق السعرات المقترح متل قبل
    final goal = _goal;
    final tdee = _tdee;
    int? goalKcal;
    if (goal != null && tdee != null) goalKcal = tdee.kcalFor(goal);
    final denom = goalKcal ?? metrics.caloriesMax;
    final progress = denom > 0 ? (total / denom) : 0.0;
    final over = total > denom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('حاسبة السعرات'),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            const Tab(icon: Icon(Icons.search), text: 'الأطعمة'),
            Tab(
              icon: const Icon(Icons.receipt_long_outlined),
              text: 'سجل اليوم (${_todayEntries.length})',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // بطاقة ملخص اليوم مقابل الهدف
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text('سعرات اليوم',
                            style: TextStyle(
                                fontSize: 15, fontWeight: FontWeight.bold)),
                        const Spacer(),
                        Text(
                          goalKcal != null
                              ? '${total.round()} من هدفك $goalKcal سعرة'
                              : '${total.round()} من ~${metrics.caloriesMin}–'
                                  '${metrics.caloriesMax} سعرة',
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0).toDouble(),
                        minHeight: 8,
                        color: over ? Colors.red : Colors.teal,
                        backgroundColor: Colors.teal.withValues(alpha: 0.15),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      goalKcal != null
                          ? (over
                              ? 'تجاوزت هدفك اليومي بـ '
                                  '${(total - goalKcal).round()} سعرة — '
                                  'ولا يهمك، المهم ترجع للخطة بالوجبة اللي بعدها.'
                              : 'ضلّلك حوالي '
                                  '${(goalKcal - total).round()} سعرة '
                                  'لتوصل لهدفك اليومي.')
                          : (total > metrics.caloriesMax
                              ? 'تجاوزت الحد الأعلى لنطاقك المقترح بـ '
                                  '${(total - metrics.caloriesMax).round()} سعرة — '
                                  'ولا يهمك، المهم ترجع للخطة بالوجبة اللي بعدها.'
                              : 'ضلّلك حوالي '
                                  '${(metrics.caloriesMax - total).round()} سعرة '
                                  'لتوصل للحد الأعلى لنطاقك المقترح.'),
                      style:
                          const TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                    if (goalKcal != null && goal != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'هدفك المختار: ${goal.arabicName} '
                        '(من شاشة «معدل حرقك اليومي»)',
                        style: const TextStyle(
                            fontSize: 12.5, color: Colors.black54),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'بروتين اليوم: ${_totalProtein.round()} غ من هدف '
                      'تقريبي ${metrics.proteinG} غ',
                      style:
                          const TextStyle(fontSize: 12.5, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _foodsTab(),
                _logTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _foodsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'دوّر على طعام… مثال: موز، شاورما، حمص',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => _searchCtrl.clear(),
                    ),
              border: const OutlineInputBorder(),
              isDense: true,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'القيم تقريبية لكل حصة قياسية — اضغط على أي صنف لإضافته.',
              style: TextStyle(fontSize: 11.5, color: Colors.black45),
            ),
          ),
        ),
        Expanded(
          child: _results.isEmpty
              ? const Center(
                  child: Text('ما لقينا هالطعام بالقائمة — جرّب اسم تاني'))
              : ListView.builder(
                  itemCount: _results.length,
                  itemBuilder: (ctx, i) {
                    final food = _results[i];
                    return ListTile(
                      leading: Text(food.emoji,
                          style: const TextStyle(fontSize: 24)),
                      title: Text(food.name),
                      subtitle: Text(
                          '${food.portion} • ${_fmtNum(food.protein)} غ بروتين'),
                      trailing: Text('${food.kcal} سعرة',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, color: Colors.teal)),
                      onTap: () => _pickPortions(food),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _logTab() {
    if (_todayEntries.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'لسا ما سجّلت أكل اليوم.\nروح لتبويب «الأطعمة» وأضف أول وجبة 🍽️',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.7, color: Colors.black54),
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _todayEntries.length,
      itemBuilder: (ctx, i) {
        final e = _todayEntries[i];
        return ListTile(
          title: Text(e.foodName),
          subtitle: Text('${e.portionLabel} × ${_fmtNum(e.portions)}'
              ' • ${_fmtNum(e.protein)} غ بروتين'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${e.kcal.round()} سعرة',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                tooltip: 'حذف',
                onPressed: () => _deleteEntry(e),
              ),
            ],
          ),
        );
      },
    );
  }
}
