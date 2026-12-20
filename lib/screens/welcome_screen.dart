import 'package:flutter/material.dart';
import '../config.dart';
import 'assessment_screen.dart';

/// شاشة الترحيب وإخلاء المسؤولية — أول ما بيشوفه المريض
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Text('🌿', style: TextStyle(fontSize: 56),
                  textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Text(
                AppConfig.appName,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(fontWeight: FontWeight.bold, color: Colors.teal[800]),
              ),
              const SizedBox(height: 8),
              Text(
                AppConfig.appTagline,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'بإشراف ${AppConfig.doctorName}\n${AppConfig.clinicNote}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 28),
              _bullet('تقييم أولي ونمط بدانة مخصص إلك'),
              _bullet('خطة يومية غذائية ونمط حياة حسب نمطك'),
              _bullet('تذكير بإبرتك ومتابعة وزنك يوم بيوم'),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade700.withValues(alpha: 0.4)),
                ),
                child: Text(
                  '⚠️ ${AppConfig.disclaimer}',
                  style: TextStyle(fontSize: 13, height: 1.6),
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const AssessmentScreen()),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text('فهمت، بلّش التقييم', style: TextStyle(fontSize: 17)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bullet(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.teal, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
          ],
        ),
      );
}
