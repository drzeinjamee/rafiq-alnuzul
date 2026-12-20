import 'models.dart';

/// اختبار نمط الجوع — كل جواب بيعطي نقاطاً لنمط أو أكثر،
/// والنمط الأعلى نقاطاً هو النتيجة. الأسئلة مبنية على سلسلة
/// «أنماط السمنة الأربعة» الخاصة بالدكتور زين.
class QuizQuestion {
  final String question;
  final List<QuizAnswer> answers;
  const QuizQuestion(this.question, this.answers);
}

class QuizAnswer {
  final String text;
  final Map<HungerPattern, int> scores;
  const QuizAnswer(this.text, this.scores);
}

const List<QuizQuestion> quizQuestions = [
  QuizQuestion('لما بتقعد على الأكل، كيف بتوصف جوعك غالباً؟', [
    QuizAnswer('بكون جوعان كتير وما بشبع بسرعة', {HungerPattern.lion: 2}),
    QuizAnswer('بجوع وبشبع بسرعة، بس برجع بجوع بعد ساعة', {HungerPattern.wolf: 2}),
    QuizAnswer('أحياناً ما بكون جوعان أصلاً، بس باكل لأنو متوتر أو زهقان',
        {HungerPattern.fox: 2}),
    QuizAnswer('جوعي خفيف أصلاً وباكل كميات قليلة', {HungerPattern.bear: 2}),
  ]),
  QuizQuestion('شو أكتر شي بيخليك تاكل زيادة؟', [
    QuizAnswer('الصحن الكبير أو البوفيه — باكل لحد ما يخلص', {HungerPattern.lion: 2}),
    QuizAnswer('الحلويات والسناكات بين الوجبات', {HungerPattern.wolf: 2}),
    QuizAnswer('التوتر، الشغل، أو المشاكل', {HungerPattern.fox: 2}),
    QuizAnswer('بصراحة ما باكل زيادة، ووزني ثابت مع هيك', {HungerPattern.bear: 2}),
  ]),
  QuizQuestion('بعد وجبة كاملة ومتوازنة، شو بيصير بعد ساعة أو ساعتين؟', [
    QuizAnswer('بضل شبعان لفترة منيحة', {HungerPattern.lion: 1}),
    QuizAnswer('برجع بحس بجوع واضح وبدوّر على شي آكله', {HungerPattern.wolf: 2}),
    QuizAnswer('بفكّر بالأكل إذا كنت متوتر أو قاعد بلا شغل', {HungerPattern.fox: 2}),
    QuizAnswer('ما بفكّر بالأكل أبداً تقريباً', {HungerPattern.bear: 1}),
  ]),
  QuizQuestion('كيف نومك وطاقتك بالعادة؟', [
    QuizAnswer('مناح، ما بشكي منهن', {HungerPattern.lion: 1}),
    QuizAnswer('بفيق جوعان أو بحتاج آكل قبل النوم', {HungerPattern.wolf: 1}),
    QuizAnswer('نومي خفيف ومتقطع، وطاقتي مرتبطة بمزاجي', {HungerPattern.fox: 2}),
    QuizAnswer('بحس بخمول وتعب أغلب النهار حتى لو نمت منيح', {HungerPattern.bear: 2}),
  ]),
  QuizQuestion('شو تاريخك مع الدايتات؟', [
    QuizAnswer('بقدر التزم إذا الأكل بيشبّعني، بنهار من الجوع', {HungerPattern.lion: 2}),
    QuizAnswer('بنزّل أول فترة وبعدين الجوع بيغلبني', {HungerPattern.wolf: 2}),
    QuizAnswer('بنزّل وقت أكون رايق، وبخرب كل شي وقت التوتر', {HungerPattern.fox: 2}),
    QuizAnswer('جرّبت كتير وبنزّل ببطء شديد أو ما بنزّل أبداً', {HungerPattern.bear: 2}),
  ]),
  QuizQuestion('كيف حركتك ونشاطك اليومي؟', [
    QuizAnswer('متوسطة، بمشي وبنتحرك بالشغل', {HungerPattern.lion: 1, HungerPattern.wolf: 1}),
    QuizAnswer('قليلة، شغلي مكتبي أغلب النهار', {HungerPattern.bear: 2}),
    QuizAnswer('بنتحرك أكتر لما أكون متوتر أو معصّب', {HungerPattern.fox: 1}),
    QuizAnswer('منيحة وبمارس رياضة أحياناً', {HungerPattern.wolf: 1}),
  ]),
  QuizQuestion('أي جملة بتشبهك أكتر؟', [
    QuizAnswer('«المشكلة إني ما بشبع»', {HungerPattern.lion: 2}),
    QuizAnswer('«المشكلة إني برجع بجوع بسرعة»', {HungerPattern.wolf: 2}),
    QuizAnswer('«المشكلة إني باكل من راسي مو من بطني»', {HungerPattern.fox: 2}),
    QuizAnswer('«المشكلة إني باكل قليل ووزني ما عم يتحرك»', {HungerPattern.bear: 2}),
  ]),
];

/// حساب النتيجة من قائمة مؤشرات الأجوبة المختارة
HungerPattern scoreQuiz(List<int> chosenAnswerIndexes) {
  final totals = <HungerPattern, int>{for (final p in HungerPattern.values) p: 0};
  for (var i = 0; i < quizQuestions.length; i++) {
    final ans = quizQuestions[i].answers[chosenAnswerIndexes[i]];
    ans.scores.forEach((k, v) => totals[k] = totals[k]! + v);
  }
  var best = HungerPattern.lion;
  var bestScore = -1;
  totals.forEach((k, v) {
    if (v > bestScore) {
      bestScore = v;
      best = k;
    }
  });
  return best;
}
