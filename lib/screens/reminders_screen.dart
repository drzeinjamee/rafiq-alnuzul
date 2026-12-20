import 'package:flutter/material.dart';
import '../data/models.dart';
import '../services/notifications.dart';
import '../services/storage.dart';

/// إعدادات التذكيرات: وزن يومي، ماء، مشي + إعادة إدخال قراءات العيادة
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  final _storage = StorageService();
  ReminderSettings _reminders = ReminderSettings();
  UserProfile? _profile;
  bool _loading = true;

  final _fatCtrl = TextEditingController();
  final _muscleCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _fatCtrl.dispose();
    _muscleCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final r = await _storage.loadReminders();
    final p = await _storage.loadProfile();
    if (!mounted) return;
    setState(() {
      _reminders = r;
      _profile = p;
      _fatCtrl.text = p?.clinicBodyFatPct?.toString() ?? '';
      _muscleCtrl.text = p?.clinicMuscleKg?.toString() ?? '';
      _loading = false;
    });
  }

  Future<void> _save() async {
    await _storage.saveReminders(_reminders);
    final p = _profile;
    if (p != null) {
      p.clinicBodyFatPct = double.tryParse(_fatCtrl.text);
      p.clinicMuscleKg = double.tryParse(_muscleCtrl.text);
      await _storage.saveProfile(p);
      final notif = NotificationService();
      await notif.init();
      await notif.requestPermissions();
      await notif.scheduleAll(_reminders, p);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('انحفظت الإعدادات ✅')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('التذكيرات والإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SwitchListTile(
            title: const Text('تذكير تسجيل الوزن اليومي'),
            subtitle: Text('كل يوم الساعة ${_reminders.dailyTime}'),
            value: _reminders.dailyWeighInEnabled,
            onChanged: (v) =>
                setState(() => _reminders.dailyWeighInEnabled = v),
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.access_time),
            label: const Text('تغيير وقت تذكير الوزن'),
            onPressed: () async {
              final parts = _reminders.dailyTime.split(':');
              final t = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(
                    hour: int.parse(parts[0]), minute: int.parse(parts[1])),
              );
              if (t != null) {
                setState(() => _reminders.dailyTime =
                    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}');
              }
            },
          ),
          SwitchListTile(
            title: const Text('تذكير شرب الماء'),
            subtitle: const Text('تذكير بعد الظهر يومياً'),
            value: _reminders.waterEnabled,
            onChanged: (v) => setState(() => _reminders.waterEnabled = v),
          ),
          SwitchListTile(
            title: const Text('تذكير المشي اليومي'),
            subtitle: const Text('بيوصلك مع رسالة تحفيزية (إشعار الوزن)'),
            value: _reminders.walkEnabled,
            onChanged: (v) => setState(() => _reminders.walkEnabled = v),
          ),
          if (_profile?.usesInjection == true)
            ListTile(
              leading: const Icon(Icons.vaccines_outlined),
              title: const Text('تذكير الإبرة الأسبوعية مفعّل'),
              subtitle: Text(
                  'حسب اليوم والوقت اللي حددتهن بالتقييم الأولي، وبيتجدول تلقائياً كل أسبوع.'),
            ),
          const Divider(height: 32),
          const Text(
            'قراءات جهاز تحليل الجسم بالعيادة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 6),
          const Text(
            'إذا قاس لك طبيبك الدهون والعضلات بجهاز العيادة، دخل الأرقام '
            'هون وبتحل محل التقديرات الحسابية بالتطبيق لأنها أدق.',
            style: TextStyle(color: Colors.black54, height: 1.5, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _fatCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'دهون الجسم %', border: OutlineInputBorder()),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _muscleCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                      labelText: 'كتلة العضلات (كغ)',
                      border: OutlineInputBorder()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _save,
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('حفظ الإعدادات', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'ملاحظة: الإشعارات محلية على جهازك. إذا ما وصلتك، تأكد إنو '
            'إشعارات التطبيق مفعّلة من إعدادات الجهاز.',
            style: TextStyle(fontSize: 12, color: Colors.black45, height: 1.5),
          ),
        ],
      ),
    );
  }
}
