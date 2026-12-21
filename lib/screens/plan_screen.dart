import 'package:flutter/material.dart';
import '../data/plans.dart';
import 'drinks_screen.dart';

/// شاشة الخطة اليومية حسب النمط
class PlanScreen extends StatelessWidget {
  final PatternPlan plan;
  const PlanScreen({super.key, required this.plan});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('خطتي اليومية')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _section(
            context,
            '🍽️ هيكل وجباتك',
            plan.mealStructure,
          ),
          const SizedBox(height: 8),
          const Text('قواعد الوجبات',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          ...plan.mealTips.map((t) => _checkItem(t)),
          const SizedBox(height: 16),
          const Text('خطوات نمط الحياة اليوم',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          ...plan.lifestyleSteps.map((t) => _checkItem(t)),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DrinksScreen()),
            ),
            icon: const Icon(Icons.local_drink_outlined),
            label: const Text('مشروبات تدعم الحرق — شو بيقول العلم؟'),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'هي الخطة إرشاد عام لتنظيم نمط الحياة حسب نمط جوعك، ومو نظاماً '
              'غذائياً علاجياً. أي تعديل جوهري (سعرات، صيام، إيقاف أدوية) '
              'لازم يكون بقرار طبيبك المعالج.',
              style: TextStyle(height: 1.6, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        Text(body, style: const TextStyle(height: 1.7, fontSize: 15)),
        const SizedBox(height: 12),
      ],
    );
  }

  Widget _checkItem(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.teal, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(height: 1.5))),
          ],
        ),
      );
}
