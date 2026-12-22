import 'package:flutter/material.dart';
import '../data/badges.dart';
import '../data/calculations.dart';
import '../data/challenges.dart';
import '../data/models.dart';
import '../services/storage.dart';

/// شاشة التحديات والشارات: تحدي 7 أيام واحد بوقت واحد (تلقائي من
/// التسجيلات أو بتأكيد يدوي)، وشارات مشتقة من بيانات المريض نفسه.
class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  final _storage = StorageService();
  bool _loading = true;
  UserProfile? _profile;
  List<WeightEntry> _weights = [];
  List<DateTime> _foodDays = [];
  List<CompletedChallenge> _completed = [];
  ChallengeProgress? _active;
  Map<String, Set<String>> _manualDays = {};
  bool _justCompleted = false;
  bool _activeExpired = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _storage.loadProfile();
    final weights = await _storage.loadWeights();
    final foodDays = await _storage.loadFoodDays();
    var active = await _storage.loadActiveChallenge();
    var completed = await _storage.loadCompletedChallenges();
    final manual = <String, Set<String>>{};
    for (final def in kChallenges.where((c) => c.isManual)) {
      manual[def.id] = await _storage.loadManualDays(def.id);
    }
    if (!mounted) return;

    // مزامنة حالة التحدي: إذا اكتملت أيامه السبعة بينسجّل كمنجز وبيتفرّغ مكانه
    var justCompleted = false;
    var expired = false;
    if (active != null) {
      final def = challengeById(active.challengeId);
      if (def != null) {
        // بنحتاج البيانات المحمّلة لحساب الإنجاز — منخزّنها مؤقتاً بالحالة
        _weights = weights;
        _foodDays = foodDays;
        _manualDays = manual;
        final doneCount =
            active.days.where((d) => _dayDone(def, d)).length;
        if (doneCount >= kChallengeDays) {
          await _storage.addCompletedChallenge(CompletedChallenge(
            challengeId: active.challengeId,
            completedDate: active.endDate,
          ));
          await _storage.saveActiveChallenge(null);
          completed = await _storage.loadCompletedChallenges();
          active = null;
          justCompleted = true;
        } else if (dayOnly(DateTime.now()).isAfter(active.endDate)) {
          expired = true;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _profile = profile;
      _weights = weights;
      _foodDays = foodDays;
      _completed = completed;
      _active = active;
      _manualDays = manual;
      _justCompleted = justCompleted;
      _activeExpired = expired;
      _loading = false;
    });
  }

  bool _dayDone(ChallengeDef def, DateTime day) {
    switch (def.kind) {
      case ChallengeKind.autoWeight:
        return _weights.any((w) => sameDay(w.date, day));
      case ChallengeKind.autoFood:
        return _foodDays.any((d) => sameDay(d, day));
      case ChallengeKind.manualWater:
      case ChallengeKind.manualWalk:
        return (_manualDays[def.id] ?? {}).contains(challengeDayKey(day));
    }
  }

  Future<void> _startChallenge(ChallengeDef def) async {
    await _storage.saveActiveChallenge(ChallengeProgress(
      challengeId: def.id,
      startDate: DateTime.now(),
    ));
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('بلّش ${def.title} ${def.emoji} — 7 أيام، إنت قدّها!')),
    );
  }

  Future<void> _cancelActive() async {
    await _storage.saveActiveChallenge(null);
    await _load();
  }

  Future<void> _confirmToday(ChallengeDef def) async {
    await _storage.markManualDay(def.id, DateTime.now());
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تسجّل إنجاز اليوم ✅ كفّي هيك!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final profile = _profile;
    if (profile == null) {
      return const Scaffold(
        body: Center(child: Text('صار خطأ بتحميل بياناتك — أعد فتح التطبيق')),
      );
    }
    final badgeResults = evaluateBadges(BadgeStats(
      weights: _weights,
      startWeightKg: profile.startWeightKg,
      targetWeightKg: profile.targetWeightKg,
      foodDays: _foodDays,
      completed: _completed,
    ));
    final earnedCount = badgeResults.where((b) => b.earned).length;

    return Scaffold(
      appBar: AppBar(title: const Text('تحدياتي وشاراتي')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_justCompleted) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '🎉 مبروك! أنجزت التحدي للآخر وحصلت على شارة جديدة. '
                'شوفها بقسم شاراتي تحت، وبلّش تحدي جديد لما تكون جاهز.',
                style: TextStyle(height: 1.6, fontSize: 14),
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text('تحدي الـ7 أيام',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          const SizedBox(height: 4),
          const Text(
            'تحدي واحد بوقت واحد. التحديات التلقائية بتنحسب من تسجيلاتك، '
            'والتحديات اليدوية بتأكّدها بنفسك كل يوم.',
            style: TextStyle(fontSize: 12.5, color: Colors.black54, height: 1.5),
          ),
          const SizedBox(height: 10),
          if (_active != null) _activeCard() else ...kChallenges.map(_startCard),
          if (_active != null) ...[
            const SizedBox(height: 6),
            const Text(
              'خلّص تحديك الحالي (أو ألغه) حتى تقدر تبلّش تحدي تاني.',
              style: TextStyle(fontSize: 12, color: Colors.black45),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              const Text('شاراتي',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('حصلت على $earnedCount من ${badgeResults.length}',
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('اضغط على أي شارة لتشوف وصفها.',
              style: TextStyle(fontSize: 12, color: Colors.black45)),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.74,
            ),
            itemCount: badgeResults.length,
            itemBuilder: (_, i) => _badgeTile(badgeResults[i]),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  // ——— بطاقات التحديات ———

  Widget _startCard(ChallengeDef def) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(def.emoji, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(def.title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                Text(def.isManual ? 'تأكيد يدوي' : 'تلقائي',
                    style:
                        const TextStyle(fontSize: 11.5, color: Colors.black45)),
              ],
            ),
            const SizedBox(height: 6),
            Text(def.description,
                style: const TextStyle(height: 1.55, fontSize: 13.5)),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonal(
                onPressed: () => _startChallenge(def),
                child: const Text('ابدأ التحدي'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _activeCard() {
    final active = _active!;
    final def = challengeById(active.challengeId);
    if (def == null) return const SizedBox.shrink();
    final today = dayOnly(DateTime.now());
    final doneCount = active.days.where((d) => _dayDone(def, d)).length;
    final todayDone = _dayDone(def, today);
    final todayInWindow =
        !today.isBefore(dayOnly(active.startDate)) && !today.isAfter(active.endDate);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(def.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('${def.title} — جارٍ الآن',
                      style: const TextStyle(
                          fontSize: 16.5, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'من ${formatArabicDate(active.startDate)} لـ ${formatArabicDate(active.endDate)}',
              style: const TextStyle(fontSize: 12, color: Colors.black45),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: active.days.map((d) {
                final done = _dayDone(def, d);
                final isToday = sameDay(d, today);
                return Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done
                        ? Colors.teal
                        : Colors.grey.withValues(alpha: 0.15),
                    border: isToday
                        ? Border.all(color: Colors.teal, width: 2)
                        : null,
                  ),
                  child: Center(
                    child: done
                        ? const Icon(Icons.check, color: Colors.white, size: 19)
                        : Text('${d.day}',
                            style: TextStyle(
                                fontSize: 13,
                                color: isToday
                                    ? Colors.teal
                                    : Colors.black45,
                                fontWeight: isToday
                                    ? FontWeight.bold
                                    : FontWeight.normal)),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: doneCount / kChallengeDays,
              minHeight: 8,
              borderRadius: BorderRadius.circular(6),
            ),
            const SizedBox(height: 8),
            Text('أنجزت $doneCount من $kChallengeDays أيام',
                style: const TextStyle(
                    fontSize: 13.5, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (_activeExpired) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'انتهت مدة هالتحدي وما اكتمل — ولا يهمك، هيك بصير أحياناً. '
                  'فيك تعيده من اليوم وتبلّش من جديد.',
                  style: TextStyle(height: 1.55, fontSize: 13),
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: () => _startChallenge(def),
                child: const Text('إعادة التحدي من اليوم'),
              ),
            ] else if (def.isManual && todayInWindow && !todayDone) ...[
              FilledButton(
                onPressed: () => _confirmToday(def),
                child: const Text('أنجزت اليوم ✅'),
              ),
            ] else if (def.isManual && todayDone) ...[
              const Text('أنجزت اليوم ✅ — منشوفك بكرة لنكفّي.',
                  style: TextStyle(fontSize: 13.5, color: Colors.teal)),
            ] else if (!def.isManual) ...[
              const Text(
                'هالتحدي بينحسب تلقائياً من تسجيلاتك — سجّل اليوم وبتتعبّى الدائرة.',
                style: TextStyle(fontSize: 12.5, color: Colors.black54),
              ),
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _cancelActive,
                child: const Text('إلغاء التحدي',
                    style: TextStyle(color: Colors.black45, fontSize: 12.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ——— بلاطات الشارات ———

  Widget _badgeTile(BadgeResult r) {
    final earned = r.earned;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('${r.def.emoji} ${r.def.title}'),
          content: Text(
            '${r.def.description}\n\n'
            '${earned ? 'حصلت عليها بتاريخ ${formatArabicDate(r.earnedDate!)} 🎉' : 'لسا ما حصلت عليها — كفّي وبتوصلك.'}',
            style: const TextStyle(height: 1.6),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('تمام')),
          ],
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: earned
              ? Colors.teal.withValues(alpha: 0.1)
              : Colors.grey.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: earned
                ? Colors.teal.withValues(alpha: 0.35)
                : Colors.grey.withValues(alpha: 0.2),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(
              opacity: earned ? 1 : 0.35,
              child: Text(r.def.emoji, style: const TextStyle(fontSize: 30)),
            ),
            const SizedBox(height: 6),
            Text(
              r.def.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: earned ? Colors.black87 : Colors.black45,
              ),
            ),
            const SizedBox(height: 3),
            // التاريخ بسطر واحد دائماً — بيتصغّر بدل ما يلفّ لسطرين
            // ويسبّب تجاوز (overflow) ببلاطات الشارات المكتسبة.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                earned ? formatArabicDate(r.earnedDate!) : '🔒 لسا',
                textAlign: TextAlign.center,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 10.5,
                  color: earned ? Colors.teal : Colors.black38,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
