import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config.dart';
import '../data/calculations.dart';
import '../data/models.dart';
import '../services/storage.dart';

/// شاشة «بطاقة إنجازي»: بطاقة تقدم بشكل حلو بملء الشاشة، مصممة حتى
/// تنأخذ لقطة شاشة وتنتشر. المشاركة النصية بتتم بنسخ ملخص الإنجاز
/// للحافظة (بدون حزم مشاركة إضافية — شوف تقرير البناء v3).
class ShareCardScreen extends StatefulWidget {
  const ShareCardScreen({super.key});

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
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
  }

  double get _currentWeight => _weights.isNotEmpty
      ? _weights.last.weightKg
      : (_profile?.startWeightKg ?? 0);

  /// عدد أيام الالتزام = أيام مميزة فيها تسجيل وزن
  int get _loggedDays => _weights
      .map((w) => '${w.date.year}-${w.date.month}-${w.date.day}')
      .toSet()
      .length;

  String _summaryText(UserProfile profile, double lost) {
    final pattern = profile.pattern;
    final patternText =
        pattern != null ? ' • نمطي: ${pattern.emoji} ${pattern.arabicName}' : '';
    final lostText = lost > 0
        ? 'نزلت ${lost.toStringAsFixed(1)} كغ'
        : 'بلّشت رحلتي الصحية';
    return '🌿 مع «${AppConfig.appName}» $lostText والتزمت $_loggedDays يوم'
        '${_streak > 0 ? ' (سلسلة التزام حالية: $_streak يوم 🔥)' : ''}'
        '$patternText. خطوة بخطوة، وبإشراف طبي. 💪';
  }

  Future<void> _copySummary(UserProfile profile, double lost) async {
    await Clipboard.setData(ClipboardData(text: _summaryText(profile, lost)));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('انسخ ملخص إنجازك ✅ الصقه وشاركه وين ما بدك')),
    );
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
    final lost = profile.startWeightKg - _currentWeight;
    final pattern = profile.pattern!;

    return Scaffold(
      appBar: AppBar(title: const Text('بطاقة إنجازي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ——— البطاقة نفسها (منطقة لقطة الشاشة) ———
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Colors.teal.shade700, Colors.teal.shade400],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.teal.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text('🌿', style: TextStyle(fontSize: 34)),
                const SizedBox(height: 6),
                Text(
                  AppConfig.appName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                const Text(
                  'بطاقة إنجازي',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 20),
                if (lost > 0) ...[
                  Text(
                    '-${lost.toStringAsFixed(1)} كغ',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 46,
                        fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'نزلت من وزني من وقت ما بلّشت',
                    style: TextStyle(color: Colors.white, fontSize: 14.5),
                  ),
                ] else ...[
                  const Text(
                    'رحلتي بلّشت 💪',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'كل نزول كبير بيبلّش بخطوة صغيرة ثابتة',
                    style: TextStyle(color: Colors.white, fontSize: 14),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _cardStat('وزني الحالي',
                        '${_currentWeight.toStringAsFixed(1)} كغ'),
                    _cardStat('أيام الالتزام', '$_loggedDays يوم'),
                    _cardStat('سلسلتي الحالية',
                        _streak > 0 ? '$_streak يوم 🔥' : '—'),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'نمطي: ${pattern.emoji} ${pattern.arabicName}',
                    style:
                        const TextStyle(color: Colors.white, fontSize: 13.5),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'بإشراف ${AppConfig.doctorName} • ${AppConfig.clinicNote}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 2),
                Text(
                  formatArabicDate(DateTime.now()),
                  style: const TextStyle(color: Colors.white54, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => _copySummary(profile, lost),
            icon: const Icon(Icons.copy_all_outlined),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('نسخ ملخص الإنجاز للمشاركة',
                  style: TextStyle(fontSize: 15.5)),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              '📸 بدك تشارك البطاقة كصورة؟ خد لقطة شاشة (Screenshot) للبطاقة '
              'فوق وابعثها واتساب أو انشرها ستوري — وملخص الإنجاز بينلصق معها '
              'إذا نسخته من الزر.',
              style: TextStyle(height: 1.6, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardStat(String label, String value) => Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16.5,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ],
      );
}
