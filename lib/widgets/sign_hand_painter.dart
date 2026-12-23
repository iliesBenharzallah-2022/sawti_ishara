import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// أشكال اليد المدعومة لتوضيح الأصابع وكف اليد بدقة عالية.
enum HandShapeType { open, pointIndex, twoFingers, fist, cup, pinch }

extension HandShapeHelper on HandShapeType {
  static HandShapeType fromCode(String code) {
    return switch (code) {
      'index' => HandShapeType.pointIndex,
      'two_fingers' => HandShapeType.twoFingers,
      'fist' || 'fist_thumb' => HandShapeType.fist,
      'cup' => HandShapeType.cup,
      'pinch' => HandShapeType.pinch,
      _ => HandShapeType.open,
    };
  }

  String get labelAr => switch (this) {
    HandShapeType.open => 'كف مفتوحة (5 أصابع)',
    HandShapeType.pointIndex => 'إشارة بالسبابة',
    HandShapeType.twoFingers => 'إصبعان (رقم 2)',
    HandShapeType.fist => 'قبضة مغلقة',
    HandShapeType.cup => 'يد مقوّسة (كوب)',
    HandShapeType.pinch => 'أطراف أصابع مجموعة',
  };
}

/// ويدجت مصغرة قابلة لإعادة الاستخدام لعرض شكل يد واضح (للأفاتار أو القاموس أو التكبير).
class SignHandWidget extends StatelessWidget {
  final HandShapeType shape;
  final double size;
  final bool mirrored;

  const SignHandWidget({
    super.key,
    required this.shape,
    this.size = 64,
    this.mirrored = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.12,
      child: CustomPaint(
        painter: SignHandPainter(shape: shape, mirrored: mirrored),
      ),
    );
  }
}

/// رسام متجهي عالي التباين لليد والأصابع مع خطوط الكف والمفاصل لسهولة القراءة.
class SignHandPainter extends CustomPainter {
  final HandShapeType shape;
  final bool mirrored;

  const SignHandPainter({required this.shape, this.mirrored = false});

  static const Color _outline = Color(0xFF0F2C59);
  static const Color _skin = Color(0xFFFFE0C2);
  static const Color _shade = Color(0xFFE7B492);
  static const Color _nail = Color(0xFFFFF3E8);
  static const Color _accent = Color(0xFF4FC0D0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    // نرسم على إحداثيات معيارية حول المركز (0,0) بنطاق [-46..46] × [-54..50]
    final scale = math.min(size.width / 88, size.height / 100);
    canvas.translate(size.width / 2, size.height * 0.54);
    canvas.scale(mirrored ? -scale : scale, scale);

    switch (shape) {
      case HandShapeType.open:
        _drawOpenHand(canvas);
      case HandShapeType.pointIndex:
        _drawIndexHand(canvas);
      case HandShapeType.twoFingers:
        _drawTwoFingersHand(canvas);
      case HandShapeType.fist:
        _drawFistHand(canvas);
      case HandShapeType.cup:
        _drawCupHand(canvas);
      case HandShapeType.pinch:
        _drawPinchHand(canvas);
    }

    canvas.restore();
  }

  Paint get _fillSkin => Paint()
    ..color = _skin
    ..style = PaintingStyle.fill;

  Paint get _fillShade => Paint()
    ..color = _shade
    ..style = PaintingStyle.fill;

  Paint get _fillNail => Paint()
    ..color = _nail
    ..style = PaintingStyle.fill;

  Paint _stroke([double width = 2.2, double opacity = 1.0]) => Paint()
    ..color = _outline.withValues(alpha: opacity)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  void _drawPalmBase(Canvas canvas) {
    final palm = Path()
      ..moveTo(-18, 22)
      ..cubicTo(-21, 8, -19, -2, -15, -4)
      ..lineTo(15, -4)
      ..cubicTo(20, -2, 21, 10, 18, 24)
      ..cubicTo(15, 34, 9, 38, 0, 38)
      ..cubicTo(-10, 38, -16, 33, -18, 22)
      ..close();
    canvas.drawPath(palm, _fillSkin);
    canvas.drawPath(palm, _stroke(2.2));
  }

  void _drawFinger(
    Canvas canvas, {
    required Rect rect,
    required double angleDeg,
    required Offset pivot,
    bool showNail = true,
  }) {
    canvas.save();
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(angleDeg * math.pi / 180);
    canvas.translate(-pivot.dx, -pivot.dy);

    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.width / 2),
    );
    canvas.drawRRect(rrect, _fillSkin);
    canvas.drawRRect(rrect, _stroke(2.2));

    // خط مفصل الإصبع لتوضيح الانثناء
    final jointY = rect.top + rect.height * 0.48;
    canvas.drawLine(
      Offset(rect.left + 1.5, jointY),
      Offset(rect.right - 1.5, jointY),
      _stroke(1.3, 0.55),
    );

    if (showNail) {
      final nailRect = Rect.fromCenter(
        center: Offset(rect.center.dx, rect.top + rect.width * 0.58),
        width: rect.width * 0.54,
        height: rect.width * 0.68,
      );
      canvas.drawOval(nailRect, _fillNail);
      canvas.drawOval(nailRect, _stroke(0.85, 0.75));
    }

    canvas.restore();
  }

  void _drawOpenHand(Canvas canvas) {
    _drawPalmBase(canvas);

    // الإبهام واضح ومفصول يساراً
    final thumb = Path()
      ..moveTo(-17, 18)
      ..lineTo(-31, 4)
      ..cubicTo(-35, 0, -30, -7, -24, -3)
      ..lineTo(-15, 8)
      ..close();
    canvas.drawPath(thumb, _fillSkin);
    canvas.drawPath(thumb, _stroke(2.2));

    // أربع أصابع مفصولة بوضوح
    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(-19, -36, 9.5, 35),
      angleDeg: -8,
      pivot: const Offset(-14, -4),
    );
    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(-6.5, -44, 10, 42),
      angleDeg: 0,
      pivot: const Offset(-1.5, -4),
    );
    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(6, -39, 9.5, 37),
      angleDeg: 7,
      pivot: const Offset(10, -4),
    );
    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(16.5, -28, 8.5, 30),
      angleDeg: 14,
      pivot: const Offset(19, -2),
      showNail: false,
    );

    // خطوط راحة الكف لتمييز وجه اليد
    final crease1 = Path()
      ..moveTo(-12, 8)
      ..quadraticBezierTo(0, 14, 13, 9);
    final crease2 = Path()
      ..moveTo(-12, 24)
      ..quadraticBezierTo(-3, 17, -1, 8);
    canvas.drawPath(crease1, _stroke(1.5, 0.48));
    canvas.drawPath(crease2, _stroke(1.5, 0.48));
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-6, 25), width: 14, height: 11),
      Paint()..color = _shade.withValues(alpha: 0.42),
    );
  }

  void _drawIndexHand(Canvas canvas) {
    _drawPalmBase(canvas);

    // السبابة مرفوعة وواضحة
    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(-15, -45, 11, 44),
      angleDeg: 0,
      pivot: const Offset(-9.5, -4),
    );

    // ثلاثة أصابع مثنية بمفاصل واضحة
    for (final r in const [
      Rect.fromLTWH(-2, -5, 10, 19),
      Rect.fromLTWH(7.5, -4, 9.5, 18),
      Rect.fromLTWH(16, -1, 8.5, 16),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(4.5));
      canvas.drawRRect(rr, _fillShade);
      canvas.drawRRect(rr, _stroke(2.1));
    }

    // إبهام منطبق فوق الأصابع المثنية
    final thumb = Path()
      ..moveTo(-18, 16)
      ..cubicTo(-15, 4, -4, 4, 4, 8)
      ..cubicTo(8, 10, 7, 18, 1, 18)
      ..cubicTo(-7, 18, -13, 21, -16, 24)
      ..close();
    canvas.drawPath(thumb, _fillSkin);
    canvas.drawPath(thumb, _stroke(2.2));
  }

  void _drawTwoFingersHand(Canvas canvas) {
    _drawPalmBase(canvas);

    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(-17, -44, 10.5, 44),
      angleDeg: -14,
      pivot: const Offset(-12, -2),
    );
    _drawFinger(
      canvas,
      rect: const Rect.fromLTWH(-2, -45, 10.5, 45),
      angleDeg: 12,
      pivot: const Offset(3, -2),
    );

    for (final r in const [
      Rect.fromLTWH(6.5, -3, 9.5, 17),
      Rect.fromLTWH(15.5, 0, 8.5, 15),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(4.5));
      canvas.drawRRect(rr, _fillShade);
      canvas.drawRRect(rr, _stroke(2.1));
    }

    final thumb = Path()
      ..moveTo(-18, 16)
      ..cubicTo(-14, 5, 0, 5, 8, 10)
      ..cubicTo(12, 13, 9, 20, 2, 19)
      ..cubicTo(-7, 18, -13, 21, -16, 24)
      ..close();
    canvas.drawPath(thumb, _fillSkin);
    canvas.drawPath(thumb, _stroke(2.2));
  }

  void _drawFistHand(Canvas canvas) {
    final palm = Path()
      ..moveTo(-19, 18)
      ..cubicTo(-21, 2, -17, -7, -10, -7)
      ..lineTo(15, -7)
      ..cubicTo(22, -7, 25, 4, 22, 20)
      ..cubicTo(19, 32, 11, 37, 1, 37)
      ..cubicTo(-11, 37, -17, 31, -19, 18)
      ..close();
    canvas.drawPath(palm, _fillSkin);
    canvas.drawPath(palm, _stroke(2.3));

    for (final r in const [
      Rect.fromLTWH(-17, -12, 10.5, 22),
      Rect.fromLTWH(-6.5, -14, 10.5, 24),
      Rect.fromLTWH(4, -12, 10, 22),
      Rect.fromLTWH(14, -8, 9, 19),
    ]) {
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(5));
      canvas.drawRRect(rr, _fillShade);
      canvas.drawRRect(rr, _stroke(2.2));
    }

    final thumb = Path()
      ..moveTo(-21, 15)
      ..cubicTo(-20, 5, -10, 2, 4, 5)
      ..cubicTo(10, 6, 11, 15, 4, 17)
      ..cubicTo(-5, 18, -14, 21, -18, 25)
      ..close();
    canvas.drawPath(thumb, _fillSkin);
    canvas.drawPath(thumb, _stroke(2.3));
  }

  void _drawCupHand(Canvas canvas) {
    final cup = Path()
      ..moveTo(-12, 34)
      ..cubicTo(-24, 26, -28, 8, -20, -10)
      ..cubicTo(-13, -24, 2, -28, 16, -22)
      ..cubicTo(21, -19, 19, -11, 12, -11)
      ..cubicTo(2, -11, -6, -5, -8, 6)
      ..cubicTo(-9, 16, -3, 23, 8, 24)
      ..cubicTo(15, 24, 18, 31, 12, 34)
      ..cubicTo(5, 38, -5, 38, -12, 34)
      ..close();
    canvas.drawPath(cup, _fillSkin);
    canvas.drawPath(cup, _stroke(2.3));

    canvas.drawLine(const Offset(-16, -14), const Offset(-4, -6), _stroke(1.6, 0.55));
    canvas.drawLine(const Offset(-19, -2), const Offset(-7, 2), _stroke(1.6, 0.55));
    canvas.drawLine(const Offset(-17, 10), const Offset(-6, 12), _stroke(1.6, 0.55));

    // حلقة توضيحية لفوهة الكوب
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(10, 6), width: 18, height: 30),
      Paint()
        ..color = _accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );
  }

  void _drawPinchHand(Canvas canvas) {
    final palm = Path()
      ..moveTo(-15, 36)
      ..cubicTo(-19, 24, -18, 10, -12, 2)
      ..lineTo(10, 0)
      ..cubicTo(16, 8, 18, 22, 14, 36)
      ..close();
    canvas.drawPath(palm, _fillSkin);
    canvas.drawPath(palm, _stroke(2.2));

    final fingers = Path()
      ..moveTo(-13, 6)
      ..cubicTo(-14, -12, -6, -26, 0, -28)
      ..cubicTo(6, -26, 10, -14, 8, 4);
    canvas.drawPath(fingers, _fillSkin);
    canvas.drawPath(fingers, _stroke(2.2));

    canvas.drawLine(const Offset(-6, -22), const Offset(-4, 0), _stroke(1.5, 0.55));
    canvas.drawLine(const Offset(0, -26), const Offset(0, 0), _stroke(1.5, 0.55));
    canvas.drawLine(const Offset(5, -20), const Offset(4, 2), _stroke(1.5, 0.55));

    final thumb = Path()
      ..moveTo(-16, 18)
      ..cubicTo(-24, 6, -18, -14, -4, -22)
      ..cubicTo(0, -24, 4, -20, 2, -15)
      ..cubicTo(-6, -8, -10, 2, -8, 14);
    canvas.drawPath(thumb, _fillShade);
    canvas.drawPath(thumb, _stroke(2.2));

    // نقطة تجمع أطراف الأصابع
    canvas.drawCircle(const Offset(-1, -24), 4.2, Paint()..color = _accent);
    canvas.drawCircle(const Offset(-1, -24), 4.2, _stroke(1.4));
  }

  @override
  bool shouldRepaint(covariant SignHandPainter oldDelegate) {
    return oldDelegate.shape != shape || oldDelegate.mirrored != mirrored;
  }
}
