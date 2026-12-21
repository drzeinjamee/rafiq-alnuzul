import 'package:flutter/material.dart';
import '../data/drinks.dart';

/// شاشة «مشروبات تدعم الحرق» — عرض صادق للأدلة العلمية بحجم تأثير
/// واقعي وتنبيهات، بدون أي وعود بنتائج.
class DrinksScreen extends StatelessWidget {
  const DrinksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مشروبات تدعم الحرق')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.teal.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'كتير بينحكى عن مشروبات «بتحرق الدهون». هون جمعنالك المشروبات '
              'الأشهر مع شو بيقول العلم فعلياً عن كل واحد — بحجم تأثير '
              'صادق وبدون مبالغة. القاعدة الذهبية: أي مشروب بسكر مضاف '
              'بيعمل عكس الهدف مهما كان اسمه.',
              style: TextStyle(height: 1.6, fontSize: 13.5),
            ),
          ),
          const SizedBox(height: 8),
          ...kDrinks.map((d) => _drinkCard(d)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.amber.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              kDrinksBottomLine,
              style: TextStyle(height: 1.6, fontSize: 13.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _drinkCard(DrinkInfo d) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(d.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(d.name,
                      style: const TextStyle(
                          fontSize: 16.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text('حجم التأثير: ${d.effectSize}',
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal)),
            ),
            const SizedBox(height: 10),
            _labeled('🔬 شو بيقول العلم؟', d.evidence),
            _labeled('🥤 كيف تستخدمه؟', d.howToUse),
            _labeled('⚠️ تنبيهات', d.caution),
          ],
        ),
      ),
    );
  }

  Widget _labeled(String label, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13.5)),
            const SizedBox(height: 2),
            Text(body, style: const TextStyle(height: 1.6, fontSize: 13.5)),
          ],
        ),
      );
}
