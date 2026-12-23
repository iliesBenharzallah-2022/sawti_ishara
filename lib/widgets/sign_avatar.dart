import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/app_theme.dart';
import '../models/app_settings.dart';
import '../models/sign_entry.dart';
import 'algerian_identity.dart';
import 'sign_hand_painter.dart';

/// أفاتار مبسّط عالي الوضوح ينفذ حركات لغة الإشارة بيدين مفصلتين وواضحتين.
class SignAvatar extends StatefulWidget {
  final SignEntry? entry;
  final AvatarGender gender;
  final double speed;

  const SignAvatar({
    super.key,
    required this.entry,
    required this.gender,
    required this.speed,
  });

  @override
  State<SignAvatar> createState() => _SignAvatarState();
}

class _SignAvatarState extends State<SignAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _durationForSpeed(widget.speed),
    )..repeat();
  }

  @override
  void didUpdateWidget(covariant SignAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.speed != widget.speed) {
      _controller.duration = _durationForSpeed(widget.speed);
      _controller.repeat();
    }
  }

  Duration _durationForSpeed(double speed) {
    final safeSpeed = speed.clamp(0.25, 2.0);
    return Duration(milliseconds: (1900 / safeSpeed).round());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  HandShapeType get _primaryHandShape {
    final code = widget.entry?.gesture.handShape ?? 'open';
    return HandShapeHelper.fromCode(code);
  }

  HandShapeType get _secondaryHandShape {
    final code = widget.entry?.gesture.handShape ?? 'open';
    if (code == 'support') return HandShapeType.open;
    return widget.entry?.gesture.twoHands == true
        ? HandShapeHelper.fromCode(code)
        : HandShapeType.open;
  }

  void _showZoomDialog() {
    final entry = widget.entry;
    if (entry == null) return;
    final shape = _primaryHandShape;

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppTheme.navyDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'تفصيل اليد — ${entry.word}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: SignHandWidget(shape: shape, size: 150),
              ),
              const SizedBox(height: 12),
              Text(
                shape.labelAr,
                style: const TextStyle(
                  color: AppTheme.aquaAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                entry.arslDescription,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final gesture = entry?.gesture;
    final primaryShape = _primaryHandShape;
    final secondaryShape = _secondaryHandShape;

    return Container(
      height: 286,
      decoration: BoxDecoration(
        gradient: AppTheme.avatarStageGradient,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: AppTheme.algeriaGreen.withValues(alpha: 0.45),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.navyDark.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          children: [
            // زخرفة خلفية جزائرية هادئة (توهج أخضر ولمسة حمراء وهلال خفيف بعيداً عن اليدين)
            const Positioned.fill(child: AvatarAlgerianWatermark()),

            // شريط علوي رفيع بألوان العلم الجزائري
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AlgerianFlagRibbon(height: 3.5),
            ),

            // هالة تركيز ناعمة خلف اليدين
            Positioned.fill(
              child: Center(
                child: Container(
                  width: 220,
                  height: 220,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppTheme.aquaAccent.withValues(alpha: 0.08),
                  ),
                ),
              ),
            ),

            // جسم الأفاتار والوجه الثابت
            Positioned.fill(
              child: CustomPaint(
                painter: _AvatarBodyPainter(
                  gender: widget.gender,
                  expression: gesture?.expression ?? 'smile',
                ),
              ),
            ),

            // أسهم اتجاه الحركة
            if (gesture != null)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) {
                    final pulse =
                        0.45 +
                        0.5 * (0.5 + 0.5 * math.sin(_controller.value * 2 * math.pi));
                    return CustomPaint(
                      painter: _MotionArrowPainter(
                        motion: gesture.motion,
                        opacity: pulse,
                      ),
                    );
                  },
                ),
              ),

            // اليدان المتحركتان بدقة عالية
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final t = math.sin(_controller.value * 2 * math.pi);
                final absT = t.abs();
                final motion = gesture?.motion ?? 'wave';
                final twoHands = gesture?.twoHands ?? false;

                double rDx = 0, rDy = 0, rRot = 0;
                double lDx = 0, lDy = 0, lRot = 0;

                switch (motion) {
                  case 'wave':
                  case 'side_shake':
                  case 'urgent_shake':
                    rDx = t * 14;
                    rDy = -36;
                    rRot = t * 0.22;
                    if (twoHands) {
                      lDx = -t * 14;
                      lDy = -32;
                      lRot = -t * 0.22;
                    }
                  case 'chin_forward':
                  case 'to_mouth':
                  case 'tap_chin':
                    rDx = 20;
                    rDy = -6 + t * 8;
                  case 'rise':
                  case 'hold_up':
                    rDx = twoHands ? 30 : 12;
                    rDy = -14 - absT * 24;
                    if (twoHands) {
                      lDx = -30;
                      lDy = -10 - absT * 22;
                    }
                  case 'lower':
                  case 'lower_open':
                    rDx = twoHands ? 18 : 10;
                    rDy = -26 + absT * 20;
                    if (twoHands) {
                      lDx = -18;
                      lDy = -26 + absT * 20;
                    }
                  case 'nod':
                  case 'tap_chest':
                  case 'tap_head':
                    rDx = 14;
                    rDy = -20 + t * 12;
                  case 'circle':
                  case 'circle_high':
                    rDx = 16 + math.cos(_controller.value * 2 * math.pi) * 8;
                    rDy = -22 + t * 8;
                  default:
                    rDx = 10 + t * 6;
                    rDy = -16 + t * 6;
                    if (twoHands) {
                      lDx = -10 - t * 6;
                      lDy = -16 - t * 6;
                    }
                }

                return Stack(
                  children: [
                    // اليد اليمنى (الأوضح والمسيطرة - تظهر يسار المشاهد)
                    Positioned(
                      left: 34 + rDx,
                      top: 112 + rDy,
                      child: Transform.rotate(
                        angle: rRot,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SignHandWidget(
                              shape: primaryShape,
                              size: 76,
                            ),
                            Container(
                              width: 34,
                              height: 10,
                              decoration: BoxDecoration(
                                color: AppTheme.aquaAccent,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: AppTheme.navyDark,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // اليد اليسرى (تظهر يمين المشاهد)
                    Positioned(
                      right: 36 - lDx,
                      top: 118 + lDy,
                      child: Transform.rotate(
                        angle: lRot,
                        child: Opacity(
                          opacity: twoHands ? 1.0 : 0.86,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SignHandWidget(
                                shape: secondaryShape,
                                size: twoHands ? 72 : 62,
                                mirrored: true,
                              ),
                              Container(
                                width: twoHands ? 32 : 28,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: AppTheme.aquaAccent,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: AppTheme.navyDark,
                                    width: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            // شريط علوي: اسم الإشارة + زر تكبير اليدين
            Positioned(
              top: 10,
              right: 12,
              left: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        entry?.word ?? 'اختر إشارة للبدء',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.navyDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (entry != null)
                    InkWell(
                      onTap: _showZoomDialog,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xCC081A36),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppTheme.aquaAccent.withValues(alpha: 0.6),
                          ),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.zoom_in,
                              color: AppTheme.aquaAccent,
                              size: 16,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'تكبير اليدين',
                              style: TextStyle(
                                color: AppTheme.aquaAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // شارة شكل اليد
            if (entry != null)
              Positioned(
                top: 46,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.aquaAccent.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppTheme.aquaAccent.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'شكل اليد: ${primaryShape.labelAr}',
                    style: const TextStyle(color: Colors.white, fontSize: 10.5),
                  ),
                ),
              ),

            // وصف الإشارة أسفل المشهد
            Positioned(
              bottom: 10,
              right: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xCC071830),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  entry?.arslDescription ??
                      'اضغط على الميكروفون وتحدث أو اختر إحدى الكلمات بالأسفل.',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11.5,
                    height: 1.35,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvatarBodyPainter extends CustomPainter {
  final AvatarGender gender;
  final String expression;

  const _AvatarBodyPainter({required this.gender, required this.expression});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    const baseY = 246.0;
    final isFemale = gender == AvatarGender.female;

    final skinPaint = Paint()..color = const Color(0xFFF6CFAF);
    final darkHair = Paint()..color = const Color(0xFF1B2A3E);
    final tealHijab = Paint()..color = const Color(0xFF135275);

    // الكتفين والملابس
    final shoulders = Path()
      ..moveTo(cx - 82, size.height)
      ..cubicTo(cx - 78, baseY - 62, cx - 50, baseY - 82, cx, baseY - 82)
      ..cubicTo(cx + 50, baseY - 82, cx + 78, baseY - 62, cx + 82, size.height)
      ..close();
    canvas.drawPath(
      shoulders,
      Paint()..color = isFemale ? const Color(0xFFE8F6F8) : Colors.white,
    );

    if (!isFemale) {
      // ياقة الرجل وربطة العنق
      final collar = Path()
        ..moveTo(cx - 22, baseY - 82)
        ..lineTo(cx, baseY - 52)
        ..lineTo(cx + 22, baseY - 82)
        ..lineTo(cx + 32, baseY - 72)
        ..lineTo(cx, baseY - 38)
        ..lineTo(cx - 32, baseY - 72)
        ..close();
      canvas.drawPath(collar, Paint()..color = AppTheme.navyDark);

      final tie = Path()
        ..moveTo(cx - 5, baseY - 56)
        ..lineTo(cx + 5, baseY - 56)
        ..lineTo(cx + 8, size.height)
        ..lineTo(cx - 8, size.height)
        ..close();
      canvas.drawPath(tie, Paint()..color = AppTheme.aquaAccent);
    } else {
      final trim = Path()
        ..moveTo(cx - 28, baseY - 82)
        ..quadraticBezierTo(cx, baseY - 58, cx + 28, baseY - 82);
      canvas.drawPath(
        trim,
        Paint()
          ..color = AppTheme.aquaAccent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round,
      );
    }

    // الرقبة
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, baseY - 94), width: 28, height: 34),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFFEAB890),
    );

    // حجاب أنيق ومتناسق لشخصية المرأة
    if (isFemale) {
      final hijabBack = Path()
        ..moveTo(cx - 54, baseY - 134)
        ..cubicTo(
          cx - 54,
          baseY - 190,
          cx - 32,
          baseY - 216,
          cx,
          baseY - 216,
        )
        ..cubicTo(
          cx + 32,
          baseY - 216,
          cx + 54,
          baseY - 190,
          cx + 54,
          baseY - 134,
        )
        ..cubicTo(
          cx + 58,
          baseY - 92,
          cx + 52,
          baseY - 68,
          cx + 40,
          baseY - 56,
        )
        ..cubicTo(
          cx + 22,
          baseY - 46,
          cx - 22,
          baseY - 46,
          cx - 40,
          baseY - 56,
        )
        ..cubicTo(
          cx - 52,
          baseY - 68,
          cx - 58,
          baseY - 92,
          cx - 54,
          baseY - 134,
        )
        ..close();
      canvas.drawPath(hijabBack, tealHijab);
    } else {
      canvas.drawCircle(
        Offset(cx - 40, baseY - 136),
        9,
        Paint()..color = const Color(0xFFEAB890),
      );
      canvas.drawCircle(
        Offset(cx + 40, baseY - 136),
        9,
        Paint()..color = const Color(0xFFEAB890),
      );
    }

    // الوجه
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, baseY - 136), width: 80, height: 90),
      skinPaint,
    );

    if (!isFemale) {
      final hair = Path()
        ..moveTo(cx - 41, baseY - 144)
        ..cubicTo(
          cx - 44,
          baseY - 180,
          cx - 22,
          baseY - 196,
          cx,
          baseY - 196,
        )
        ..cubicTo(
          cx + 22,
          baseY - 196,
          cx + 44,
          baseY - 180,
          cx + 41,
          baseY - 144,
        )
        ..cubicTo(
          cx + 34,
          baseY - 166,
          cx + 22,
          baseY - 174,
          cx,
          baseY - 174,
        )
        ..cubicTo(
          cx - 22,
          baseY - 174,
          cx - 34,
          baseY - 166,
          cx - 41,
          baseY - 144,
        )
        ..close();
      canvas.drawPath(hair, darkHair);

      // تحديد ذقن خفيف
      final beard = Path()
        ..moveTo(cx - 35, baseY - 124)
        ..cubicTo(
          cx - 28,
          baseY - 98,
          cx - 14,
          baseY - 90,
          cx,
          baseY - 90,
        )
        ..cubicTo(
          cx + 14,
          baseY - 90,
          cx + 28,
          baseY - 98,
          cx + 35,
          baseY - 124,
        )
        ..cubicTo(
          cx + 26,
          baseY - 112,
          cx + 14,
          baseY - 106,
          cx,
          baseY - 106,
        )
        ..cubicTo(
          cx - 14,
          baseY - 106,
          cx - 26,
          baseY - 112,
          cx - 35,
          baseY - 124,
        )
        ..close();
      canvas.drawPath(beard, Paint()..color = const Color(0x301B2A3E));
    } else {
      final topWrap = Path()
        ..moveTo(cx - 41, baseY - 146)
        ..cubicTo(
          cx - 38,
          baseY - 180,
          cx - 20,
          baseY - 194,
          cx,
          baseY - 194,
        )
        ..cubicTo(
          cx + 20,
          baseY - 194,
          cx + 38,
          baseY - 180,
          cx + 41,
          baseY - 146,
        )
        ..cubicTo(
          cx + 26,
          baseY - 164,
          cx + 14,
          baseY - 170,
          cx,
          baseY - 170,
        )
        ..cubicTo(
          cx - 14,
          baseY - 170,
          cx - 26,
          baseY - 164,
          cx - 41,
          baseY - 146,
        )
        ..close();
      canvas.drawPath(topWrap, tealHijab);
    }

    // العيون والحاجبان
    final browPaint = Paint()
      ..color = const Color(0xFF1B2A3E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final browLift = expression == 'question' ? -5.0 : 0.0;
    final browTilt = expression == 'urgent' ? 4.0 : 0.0;

    canvas.drawLine(
      Offset(cx - 23, baseY - 151 + browLift),
      Offset(cx - 9, baseY - 152 + browLift + browTilt),
      browPaint,
    );
    canvas.drawLine(
      Offset(cx + 9, baseY - 152 + browLift + browTilt),
      Offset(cx + 23, baseY - 151 + browLift),
      browPaint,
    );

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - 15, baseY - 140), width: 8.5, height: 9.5),
      darkHair,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 15, baseY - 140), width: 8.5, height: 9.5),
      darkHair,
    );
    canvas.drawCircle(Offset(cx - 13.5, baseY - 142), 1.6, Paint()..color = Colors.white);
    canvas.drawCircle(Offset(cx + 16.5, baseY - 142), 1.6, Paint()..color = Colors.white);

    // الأنف
    final nose = Path()
      ..moveTo(cx, baseY - 139)
      ..lineTo(cx - 3, baseY - 126)
      ..quadraticBezierTo(cx, baseY - 123, cx + 3, baseY - 126);
    canvas.drawPath(
      nose,
      Paint()
        ..color = const Color(0xFFD9A37C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );

    // الفم يتغير حسب تعبير الإشارة
    final mouthPaint = Paint()
      ..color = const Color(0xFF8C4B42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final mouth = Path();
    if (expression == 'smile') {
      mouth
        ..moveTo(cx - 14, baseY - 115)
        ..quadraticBezierTo(cx, baseY - 104, cx + 14, baseY - 115);
    } else if (expression == 'urgent' || expression == 'sad') {
      mouth
        ..moveTo(cx - 11, baseY - 110)
        ..quadraticBezierTo(cx, baseY - 118, cx + 11, baseY - 110);
    } else {
      mouth
        ..moveTo(cx - 11, baseY - 113)
        ..lineTo(cx + 11, baseY - 113);
    }
    canvas.drawPath(mouth, mouthPaint);
  }

  @override
  bool shouldRepaint(covariant _AvatarBodyPainter oldDelegate) {
    return oldDelegate.gender != gender || oldDelegate.expression != expression;
  }
}

class _MotionArrowPainter extends CustomPainter {
  final String motion;
  final double opacity;

  const _MotionArrowPainter({required this.motion, required this.opacity});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = AppTheme.aquaAccent.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (motion == 'wave' || motion == 'side_shake' || motion == 'urgent_shake') {
      final path = Path()
        ..moveTo(46, 86)
        ..quadraticBezierTo(84, 68, 122, 86)
        ..moveTo(54, 78)
        ..lineTo(44, 86)
        ..lineTo(54, 92)
        ..moveTo(114, 78)
        ..lineTo(124, 86)
        ..lineTo(114, 92);
      canvas.drawPath(path, p);
    } else if (motion == 'rise' || motion == 'to_mouth') {
      final path = Path()
        ..moveTo(128, 190)
        ..lineTo(128, 132)
        ..moveTo(120, 142)
        ..lineTo(128, 130)
        ..lineTo(136, 142);
      canvas.drawPath(path, p);
    } else if (motion == 'lower' || motion == 'chin_forward') {
      final path = Path()
        ..moveTo(128, 132)
        ..lineTo(128, 190)
        ..moveTo(120, 180)
        ..lineTo(128, 192)
        ..lineTo(136, 180);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _MotionArrowPainter oldDelegate) {
    return oldDelegate.motion != motion || oldDelegate.opacity != opacity;
  }
}
