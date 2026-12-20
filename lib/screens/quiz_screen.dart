import 'package:flutter/material.dart';
import '../data/models.dart';
import '../data/quiz.dart';
import '../services/storage.dart';
import 'pattern_result_screen.dart';

/// اختبار نمط الجوع — 7 أسئلة، سؤال بكل شاشة
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  int _current = 0;
  final List<int> _answers = [];

  Future<void> _choose(int answerIndex) async {
    _answers.add(answerIndex);
    if (_current < quizQuestions.length - 1) {
      setState(() => _current++);
      return;
    }
    final pattern = scoreQuiz(_answers);
    final storage = StorageService();
    final profile = await storage.loadProfile();
    if (profile != null) {
      profile.pattern = pattern;
      await storage.saveProfile(profile);
    }
    await storage.setOnboarded(true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => PatternResultScreen(pattern: pattern)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = quizQuestions[_current];
    return Scaffold(
      appBar: AppBar(title: const Text('اختبار نمط الجوع')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LinearProgressIndicator(
              value: (_current + 1) / quizQuestions.length,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Text(
              'سؤال ${_current + 1} من ${quizQuestions.length}',
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 24),
            Text(
              q.question,
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.bold, height: 1.4),
            ),
            const SizedBox(height: 20),
            ...List.generate(q.answers.length, (i) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () => _choose(i),
                  child: Text(
                    q.answers[i].text,
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                ),
              );
            }),
            const Spacer(),
            const Text(
              'جاوب بصراحة متل ما بيصير معك بالحقيقة — ما في جواب صح أو غلط.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black45, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
