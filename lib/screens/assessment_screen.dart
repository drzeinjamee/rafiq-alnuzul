import 'package:flutter/material.dart';
import '../data/models.dart';
import '../services/storage.dart';
import 'quiz_screen.dart';

/// التقييم الأولي: بيانات أساسية + أعلام طبية + استخدام الإبر
class AssessmentScreen extends StatefulWidget {
  const AssessmentScreen({super.key});

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storage = StorageService();

  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController(text: '35');
  final _heightCtrl = TextEditingController(text: '170');
  final _weightCtrl = TextEditingController(text: '90');
  final _targetCtrl = TextEditingController();
  bool _isMale = true;
  int _activity = 1;
  bool _usesInjection = false;
  int? _injectionWeekday;
  TimeOfDay? _injectionTime;

  static const List<String> _flagOptions = [
    'سكري',
    'ضغط دم',
    'مشاكل غدة درقية',
    'أمراض قلب',
    'مشاكل مفاصل',
    'حصى مرارة أو مشاكل هضم',
    'حمل أو رضاعة',
    'ولا واحد من هدول',
  ];
  final Set<String> _flags = {};

  static const List<String> _weekdayNames = [
    'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _targetCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final weight = double.parse(_weightCtrl.text);
    // وزن الهدف اختياري — بينقبل بس إذا رقم صحيح وأقل من الوزن الحالي
    final targetText = _targetCtrl.text.trim();
    final targetParsed = targetText.isEmpty ? null : double.tryParse(targetText);
    final target =
        (targetParsed != null && targetParsed >= 30 && targetParsed < weight)
            ? targetParsed
            : null;
    final profile = UserProfile(
      name: _nameCtrl.text.trim(),
      age: int.parse(_ageCtrl.text),
      isMale: _isMale,
      heightCm: double.parse(_heightCtrl.text),
      startWeightKg: weight,
      targetWeightKg: target,
      activityLevel: _activity,
      usesInjection: _usesInjection,
      injectionWeekday: _usesInjection ? _injectionWeekday : null,
      injectionTime: (_usesInjection && _injectionTime != null)
          ? '${_injectionTime!.hour.toString().padLeft(2, '0')}:${_injectionTime!.minute.toString().padLeft(2, '0')}'
          : null,
      medicalFlags: _flags.where((f) => f != 'ولا واحد من هدول').toList(),
    );
    await _storage.saveProfile(profile);
    // الوزن الابتدائي هو أول سجل بالمتابعة
    await _storage.addWeight(WeightEntry(DateTime.now(), weight));
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const QuizScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقييم الأولي')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'كم سؤال أساسي لنبني خطتك. بياناتك بتضل على جهازك بس، '
              'وما بتروح لأي مكان.',
              style: TextStyle(color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                  labelText: 'الاسم (اختياري)', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _ageCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                        labelText: 'العمر', border: OutlineInputBorder()),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      if (n == null || n < 12 || n > 100) {
                        return 'عمر غير صحيح';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text('ذكر')),
                      ButtonSegment(value: false, label: Text('أنثى')),
                    ],
                    selected: {_isMale},
                    onSelectionChanged: (s) =>
                        setState(() => _isMale = s.first),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _heightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'الطول (سم)', border: OutlineInputBorder()),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n < 100 || n > 230) {
                        return 'طول غير صحيح';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _weightCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                        labelText: 'الوزن الحالي (كغ)',
                        border: OutlineInputBorder()),
                    validator: (v) {
                      final n = double.tryParse(v ?? '');
                      if (n == null || n < 30 || n > 350) {
                        return 'وزن غير صحيح';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _targetCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'وزن الهدف (كغ) — اختياري',
                  hintText: 'الوزن اللي حابب توصله مع طبيبك',
                  border: OutlineInputBorder()),
              validator: (v) {
                final t = (v ?? '').trim();
                if (t.isEmpty) return null; // اختياري
                final n = double.tryParse(t);
                final current = double.tryParse(_weightCtrl.text);
                if (n == null || n < 30 || n > 350) return 'وزن هدف غير صحيح';
                if (current != null && n >= current) {
                  return 'الهدف لازم يكون أقل من وزنك الحالي';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            const Text('مستوى نشاطك اليومي',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('قليل')),
                ButtonSegment(value: 1, label: Text('متوسط')),
                ButtonSegment(value: 2, label: Text('عالي')),
              ],
              selected: {_activity},
              onSelectionChanged: (s) => setState(() => _activity = s.first),
            ),
            const SizedBox(height: 20),
            const Text('هل عندك أي من هدول؟ (اختر كل اللي بينطبق)',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text(
              'هي المعلومات بتساعد طبيبك يراجع خطتك — التطبيق ما بيشخّص ولا بيعالج.',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: _flagOptions.map((f) {
                final selected = _flags.contains(f);
                return FilterChip(
                  label: Text(f),
                  selected: selected,
                  onSelected: (on) {
                    setState(() {
                      if (f == 'ولا واحد من هدول') {
                        if (on) {
                          _flags
                            ..clear()
                            ..add(f);
                        } else {
                          _flags.remove(f);
                        }
                      } else {
                        _flags.remove('ولا واحد من هدول');
                        if (on) {
                          _flags.add(f);
                        } else {
                          _flags.remove(f);
                        }
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              title: const Text('عم آخد إبر تنزيل وزن بإشراف طبيبي'),
              subtitle:
                  const Text('الجرعة والتوقيت بيحددهن طبيبك حصراً — التطبيق بيذكّرك بالموعد بس'),
              value: _usesInjection,
              onChanged: (v) => setState(() => _usesInjection = v),
            ),
            if (_usesInjection) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                value: _injectionWeekday,
                decoration: const InputDecoration(
                    labelText: 'يوم الإبرة الأسبوعي',
                    border: OutlineInputBorder()),
                items: List.generate(
                  7,
                  (i) => DropdownMenuItem(
                      value: i, child: Text(_weekdayNames[i])),
                ),
                onChanged: (v) => setState(() => _injectionWeekday = v),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time),
                label: Text(_injectionTime == null
                    ? 'اختر وقت الإبرة'
                    : 'وقت الإبرة: ${_injectionTime!.format(context)}'),
                onPressed: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: const TimeOfDay(hour: 20, minute: 0),
                  );
                  if (t != null) setState(() => _injectionTime = t);
                },
              ),
            ],
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _submit,
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('التالي: اختبار نمط الجوع',
                    style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
