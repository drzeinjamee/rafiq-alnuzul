import 'package:flutter/material.dart';
import '../data/models.dart';

/// رسم بياني بسيط لتقدم الوزن — مرسوم يدوياً بدون مكتبات خارجية
class WeightChart extends StatelessWidget {
  final List<WeightEntry> entries;
  const WeightChart({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    if (entries.length < 2) {
      return Container(
        height: 140,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.teal.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'سجّل وزنك يومين على الأقل لتشوف رسم تقدمك هون 📈',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54),
        ),
      );
    }
    return SizedBox(
      height: 180,
      child: CustomPaint(
        painter: _ChartPainter(entries),
        size: Size.infinite,
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<WeightEntry> entries;
  _ChartPainter(this.entries);

  @override
  void paint(Canvas canvas, Size size) {
    const padL = 44.0, padR = 12.0, padT = 14.0, padB = 22.0;
    final w = size.width - padL - padR;
    final h = size.height - padT - padB;

    var minW = entries.map((e) => e.weightKg).reduce((a, b) => a < b ? a : b);
    var maxW = entries.map((e) => e.weightKg).reduce((a, b) => a > b ? a : b);
    if (maxW - minW < 2) {
      maxW += 1;
      minW -= 1;
    }
    final range = maxW - minW;
    final t0 = entries.first.date.millisecondsSinceEpoch.toDouble();
    final t1 = entries.last.date.millisecondsSinceEpoch.toDouble();
    final tRange = (t1 - t0) == 0 ? 1.0 : (t1 - t0);

    Offset point(WeightEntry e) {
      final x = padL +
          (e.date.millisecondsSinceEpoch - t0) / tRange * w;
      final y = padT + (maxW - e.weightKg) / range * h;
      return Offset(x, y);
    }

    // خطوط الشبكة + قيم المحور
    final gridPaint = Paint()
      ..color = Colors.grey.withValues(alpha: 0.25)
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final v = minW + range * i / 3;
      final y = padT + (maxW - v) / range * h;
      canvas.drawLine(Offset(padL, y), Offset(padL + w, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: v.toStringAsFixed(0),
          style: const TextStyle(fontSize: 10, color: Colors.black45),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(4, y - 6));
    }

    // منطقة تحت الخط
    final path = Path();
    final pts = entries.map(point).toList();
    path.moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    final area = Path.from(path)
      ..lineTo(pts.last.dx, padT + h)
      ..lineTo(pts.first.dx, padT + h)
      ..close();
    canvas.drawPath(
        area, Paint()..color = Colors.teal.withValues(alpha: 0.12));

    // الخط
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.teal
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round,
    );

    // النقاط
    for (final p in pts) {
      canvas.drawCircle(p, 4, Paint()..color = Colors.teal);
      canvas.drawCircle(p, 2, Paint()..color = Colors.white);
    }

    // قيمة آخر وزن
    final last = entries.last;
    final tp = TextPainter(
      text: TextSpan(
        text: '${last.weightKg.toStringAsFixed(1)} كغ',
        style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.bold, color: Colors.teal),
      ),
      textDirection: TextDirection.rtl,
    )..layout();
    final lx = (pts.last.dx - tp.width).clamp(padL, size.width - tp.width);
    tp.paint(canvas, Offset(lx, (pts.last.dy - 22).clamp(0, size.height)));
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) =>
      old.entries != entries;
}
