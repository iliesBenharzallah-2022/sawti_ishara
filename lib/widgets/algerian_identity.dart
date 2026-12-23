import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';

/// علم الجزائر مرسوم متجهياً (CustomPainter) ليظهر بدقة متطابقة على Android 7.0 فما فوق
/// دون الاعتماد على خطوط الإيموجي التي قد تكون ناقصة في الأجهزة القديمة.
class AlgerianFlagBadge extends StatelessWidget {
  final double width;
  final double height;

  const AlgerianFlagBadge({super.key, this.width = 22, this.height = 15});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3.5),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.45),
            width: 0.6,
          ),
          borderRadius: BorderRadius.circular(3.5),
        ),
        child: const CustomPaint(painter: _AlgerianFlagPainter()),
      ),
    );
  }
}

class _AlgerianFlagPainter extends CustomPainter {
  const _AlgerianFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final halfW = size.width / 2;

    // النصف الأخضر (يسار المشاهد) والنصف الأبيض (يمين المشاهد) وفق تصميم العلم الرسمي
    canvas.drawRect(
      Rect.fromLTWH(0, 0, halfW, size.height),
      Paint()..color = AppTheme.algeriaGreen,
    );
    canvas.drawRect(
      Rect.fromLTWH(halfW, 0, halfW, size.height),
      Paint()..color = AppTheme.algeriaWhite,
    );

    // الهلال والنجمة الخماسية الحمراء في المنتصف
    _drawCrescentAndStar(
      canvas,
      center: Offset(halfW, size.height / 2),
      outerRadius: size.height * 0.27,
      color: AppTheme.algeriaRed,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// شريط أنيق رفيع بألوان العلم الجزائري أسفل الشريط العلوي.
class AlgerianFlagRibbon extends StatelessWidget
    implements PreferredSizeWidget {
  final double height;

  const AlgerianFlagRibbon({super.key, this.height = 3.5});

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const Row(
        children: [
          Expanded(
            flex: 4,
            child: ColoredBox(color: AppTheme.algeriaGreen),
          ),
          Expanded(
            flex: 1,
            child: ColoredBox(color: AppTheme.algeriaWhite),
          ),
          Expanded(
            flex: 2,
            child: ColoredBox(color: AppTheme.algeriaRed),
          ),
          Expanded(
            flex: 1,
            child: ColoredBox(color: AppTheme.algeriaWhite),
          ),
          Expanded(
            flex: 4,
            child: ColoredBox(color: AppTheme.algeriaGreen),
          ),
        ],
      ),
    );
  }
}

/// خلفية راقية وهادئة بهوية جزائرية (الأخضر والأبيض ولمسة حمراء خفيفة مع علامة مائية للهلال والنجمة)
/// تحافظ على تباين النصوص والبطاقات ووضوح اليدين 100%.
class AlgerianBackground extends StatelessWidget {
  final Widget child;

  const AlgerianBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // تدرج لوني ناعم مستوحى من العلم الجزائري
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFFE5F3EA), // أخضر زمردي ناعم جداً
                Color(0xFFFBFDFC), // أبيض صافي مريح للعين
                Color(0xFFFDF1F3), // لمسة حمراء خفيفة جداً
              ],
              stops: [0.0, 0.56, 1.0],
            ),
          ),
        ),

        // زخرفة مائية خفيفة للهلال والنجمة في الخلفية
        const IgnorePointer(
          child: CustomPaint(painter: _AlgerianWatermarkPainter()),
        ),

        // محتوى الشاشة فوق الخلفية
        child,
      ],
    );
  }
}

class _AlgerianWatermarkPainter extends CustomPainter {
  const _AlgerianWatermarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // شريط جانبي هندسي ناعم على الطرف الأيمن بالأخضر والأحمر
    final greenArc = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width - 54, 0)
      ..quadraticBezierTo(size.width - 12, size.height * 0.25, size.width, size.height * 0.45)
      ..close();
    canvas.drawPath(
      greenArc,
      Paint()..color = AppTheme.algeriaGreen.withValues(alpha: 0.08),
    );

    final redArc = Path()
      ..moveTo(0, size.height)
      ..lineTo(68, size.height)
      ..quadraticBezierTo(18, size.height * 0.78, 0, size.height * 0.60)
      ..close();
    canvas.drawPath(
      redArc,
      Paint()..color = AppTheme.algeriaRed.withValues(alpha: 0.07),
    );

    // هلال ونجمة خفيفة جداً في منتصف أسفل الشاشة كعلامة مائية راقية
    _drawCrescentAndStar(
      canvas,
      center: Offset(size.width * 0.18, size.height * 0.84),
      outerRadius: 52,
      color: AppTheme.algeriaRed.withValues(alpha: 0.06),
    );

    // هلال علوي خفيف بالأخضر الجزائري
    _drawCrescentAndStar(
      canvas,
      center: Offset(size.width * 0.86, size.height * 0.14),
      outerRadius: 34,
      color: AppTheme.algeriaGreen.withValues(alpha: 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// علامة مائية رقيقة للهلال والنجمة تُستخدم داخل خلفية منصة الأفاتار.
class AvatarAlgerianWatermark extends StatelessWidget {
  const AvatarAlgerianWatermark({super.key});

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: CustomPaint(painter: _AvatarWatermarkPainter()),
    );
  }
}

class _AvatarWatermarkPainter extends CustomPainter {
  const _AvatarWatermarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // توهج أخضر خفيف على يمين الأفاتار وتوهج أحمر ناعم على الزاوية السفلية
    canvas.drawCircle(
      Offset(size.width * 0.90, size.height * 0.18),
      110,
      Paint()..color = AppTheme.algeriaGreen.withValues(alpha: 0.24),
    );
    canvas.drawCircle(
      Offset(size.width * 0.08, size.height * 0.90),
      86,
      Paint()..color = AppTheme.algeriaRed.withValues(alpha: 0.14),
    );

    // هلال ونجمة خفيفة جداً أعلى يمين المنصة بعيداً عن اليدين
    _drawCrescentAndStar(
      canvas,
      center: Offset(size.width * 0.88, size.height * 0.34),
      outerRadius: 24,
      color: Colors.white.withValues(alpha: 0.10),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// رسم الهلال والنجمة الخماسية المتناسقة هندسياً (متوافق مع كل إصدارات أندرويد).
void _drawCrescentAndStar(
  Canvas canvas, {
  required Offset center,
  required double outerRadius,
  required Color color,
}) {
  final outerCircle = Path()
    ..addOval(Rect.fromCircle(center: center, radius: outerRadius));
  final innerCircle = Path()
    ..addOval(
      Rect.fromCircle(
        center: Offset(center.dx + outerRadius * 0.25, center.dy),
        radius: outerRadius * 0.80,
      ),
    );
  final crescent = Path.combine(
    PathOperation.difference,
    outerCircle,
    innerCircle,
  );

  final paint = Paint()..color = color;
  canvas.drawPath(crescent, paint);

  // نجمة خماسية متمركزة في فتحة الهلال
  final starCenter = Offset(center.dx + outerRadius * 0.42, center.dy);
  final starOuter = outerRadius * 0.44;
  final starInner = starOuter * 0.39;
  final star = Path();

  for (var i = 0; i < 10; i++) {
    final angle = (-math.pi / 2) + (i * math.pi / 5);
    final r = i.isEven ? starOuter : starInner;
    final p = Offset(
      starCenter.dx + r * math.cos(angle),
      starCenter.dy + r * math.sin(angle),
    );
    if (i == 0) {
      star.moveTo(p.dx, p.dy);
    } else {
      star.lineTo(p.dx, p.dy);
    }
  }
  star.close();
  canvas.drawPath(star, paint);
}
