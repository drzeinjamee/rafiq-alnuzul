import 'package:flutter/material.dart';
import '../data/models.dart';
import 'home_screen.dart';

/// شاشة نتيجة نمط البدانة مع الشرح
class PatternResultScreen extends StatelessWidget {
  final HungerPattern pattern;
  const PatternResultScreen({super.key, required this.pattern});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نمطك')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Text(pattern.emoji,
                style: const TextStyle(fontSize: 72),
                textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text(
              'إنت نمط «${pattern.arabicName}»',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              pattern.shortDesc,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 16, color: Colors.teal, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                pattern.fullExplanation,
                style: const TextStyle(height: 1.7, fontSize: 15),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'خطتك اليومية بالتطبيق مبنية على هالنمط. وتذكّر: تحديد النمط '
              'هو الخطوة الأولى — والعلاج بيختلف من نمط لنمط، وطبيبك بيقدر '
              'يعدّل الخطة حسب حالتك.',
              style: TextStyle(color: Colors.black54, height: 1.6),
            ),
            const Spacer(),
            FilledButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('شوف خطتي اليومية', style: TextStyle(fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
