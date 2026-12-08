import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const fesBlue = Color(0xff173c78);
const fesIndigo = Color(0xff13274b);
const zelligeGreen = Color(0xff146951);
const zelligeOchre = Color(0xffe8b76a);

class ZelligePattern extends StatelessWidget {
  const ZelligePattern({super.key, this.muted = false, this.scale = 1});

  final bool muted;
  final double scale;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: CustomPaint(
        painter: _ZelligePainter(muted, scale),
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class _ZelligePainter extends CustomPainter {
  const _ZelligePainter(this.muted, this.scale);

  final bool muted;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    const pitch = 48.0;
    final paint = Paint();
    final grout = Paint()
      ..color = const Color(0xfff9e9ca).withValues(alpha: muted ? .20 : .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    const colors = [fesBlue, zelligeGreen, Color(0xffa54132), zelligeOchre];

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(scale);
    final width = size.width / scale;
    final height = size.height / scale;
    for (var row = -1; row * pitch <= height; row++) {
      for (var col = -1; col * pitch <= width; col++) {
        final center = Offset(col * pitch + 24, row * pitch + 24);
        final star = Path();
        for (var point = 0; point < 16; point++) {
          final angle = point * math.pi / 8;
          final radius = point.isEven ? 22.0 : 13.0;
          final vertex =
              center + Offset(math.cos(angle), math.sin(angle)) * radius;
          if (point == 0) {
            star.moveTo(vertex.dx, vertex.dy);
          } else {
            star.lineTo(vertex.dx, vertex.dy);
          }
        }
        star.close();
        paint.color = colors[(row + col) % colors.length].withValues(
          alpha: muted ? .23 : 1,
        );
        canvas.drawPath(star, paint);
        canvas.drawPath(star, grout);

        final joint = center + const Offset(24, 24);
        final diamond = Path()
          ..moveTo(joint.dx, joint.dy - 10)
          ..lineTo(joint.dx + 10, joint.dy)
          ..lineTo(joint.dx, joint.dy + 10)
          ..lineTo(joint.dx - 10, joint.dy)
          ..close();
        paint.color = zelligeOchre.withValues(alpha: muted ? .18 : 1);
        canvas.drawPath(diamond, paint);
        canvas.drawPath(diamond, grout);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ZelligePainter oldDelegate) =>
      oldDelegate.muted != muted || oldDelegate.scale != scale;
}

class ZelligeTrim extends StatelessWidget {
  const ZelligeTrim({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 12,
    child: ColoredBox(color: fesIndigo, child: ZelligePattern(scale: .25)),
  );
}

class TaxiStickers extends StatelessWidget {
  const TaxiStickers({super.key});

  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(child: TaxiSticker()),
      SizedBox(width: 8),
      Flexible(child: TaxiSticker(grand: true)),
    ],
  );
}

class TaxiSticker extends StatelessWidget {
  const TaxiSticker({super.key, this.grand = false, this.width = 126});

  final bool grand;
  final double width;

  @override
  Widget build(BuildContext context) {
    final sticker = CustomPaint(
      painter: _TaxiPainter(grand),
      child: SizedBox(width: width, height: width * .58),
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return ExcludeSemantics(child: sticker);
    }
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: grand ? 1120 : 850),
        curve: Curves.easeOutBack,
        child: sticker,
        builder: (context, progress, child) {
          final direction = grand ? 1.0 : -1.0;
          return Transform.translate(
            offset: Offset(direction * 24 * (1 - progress), 9 * (1 - progress)),
            child: Transform.rotate(
              angle: direction * (.055 + .13 * (1 - progress)),
              child: Transform.scale(scale: .7 + .3 * progress, child: child),
            ),
          );
        },
      ),
    );
  }
}

class _TaxiPainter extends CustomPainter {
  const _TaxiPainter(this.grand);

  final bool grand;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 142, size.height / 82);
    final paint = Paint();
    final body = Path()
      ..moveTo(13, 47)
      ..quadraticBezierTo(15, 41, 30, 39)
      ..lineTo(grand ? 42 : 48, 23)
      ..quadraticBezierTo(48, 18, 58, 18)
      ..lineTo(grand ? 105 : 93, 18)
      ..quadraticBezierTo(113, 18, 124, 39)
      ..quadraticBezierTo(135, 41, 135, 50)
      ..lineTo(135, 62)
      ..quadraticBezierTo(134, 68, 127, 68)
      ..lineTo(18, 68)
      ..quadraticBezierTo(10, 67, 10, 60)
      ..lineTo(10, 51)
      ..close();

    paint.color = Colors.white;
    canvas.drawPath(body, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 8;
    canvas.drawPath(body, paint);
    paint
      ..color = fesIndigo
      ..strokeWidth = 2.4;
    canvas.drawPath(body, paint);
    paint
      ..style = PaintingStyle.fill
      ..color = grand ? const Color(0xfffff8ea) : const Color(0xffc82135);
    canvas.drawPath(body, paint);

    void rounded(double x, double y, double w, double h, Color color) {
      paint.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          const Radius.circular(3),
        ),
        paint,
      );
    }

    rounded(57, 8, 30, 11, fesIndigo);
    rounded(59, 9, 26, 8, zelligeOchre);
    final sign = TextPainter(
      text: const TextSpan(
        text: 'TAXI',
        style: TextStyle(
          color: fesIndigo,
          fontSize: 6.5,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    sign.paint(canvas, const Offset(65, 9));
    sign.dispose();

    final windows = Path()
      ..moveTo(39, 39)
      ..lineTo(54, 24)
      ..lineTo(grand ? 103 : 96, 24)
      ..quadraticBezierTo(109, 24, 118, 39)
      ..close();
    paint.color = fesIndigo;
    canvas.drawPath(windows, paint);
    rounded(58, 27, 19, 9, const Color(0xff819cb9));
    rounded(82, 27, grand ? 22 : 15, 9, const Color(0xff819cb9));
    rounded(50, 48, 64, 3, grand ? zelligeGreen : const Color(0xffffd8ae));
    rounded(14, 49, 12, 7, const Color(0xffffd38b));
    rounded(124, 49, 8, 7, const Color(0xff8f2030));

    for (final x in [36.0, 111.0]) {
      final wheel = Offset(x, 66);
      paint.color = Colors.white;
      canvas.drawCircle(wheel, 13, paint);
      paint.color = fesIndigo;
      canvas.drawCircle(wheel, 10, paint);
      paint.color = const Color(0xffa5b7c4);
      canvas.drawCircle(wheel, 4, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TaxiPainter oldDelegate) => oldDelegate.grand != grand;
}

// ---------------------------------------------------------------------------
// Touches marocaines : arc brisé, filet doré et séparateur ornemental.
// ---------------------------------------------------------------------------

Path _archPath(Size s) {
  final w = s.width;
  final h = s.height;
  return Path()
    ..moveTo(0, h)
    ..lineTo(0, h * .46)
    ..quadraticBezierTo(0, h * .13, w * .5, 0)
    ..quadraticBezierTo(w, h * .13, w, h * .46)
    ..lineTo(w, h)
    ..close();
}

class _ArchClipper extends CustomClipper<Path> {
  const _ArchClipper();

  @override
  Path getClip(Size size) => _archPath(size);

  @override
  bool shouldReclip(_ArchClipper oldClipper) => false;
}

class _ArchBorderPainter extends CustomPainter {
  const _ArchBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = zelligeOchre
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawPath(_archPath(size), paint);
  }

  @override
  bool shouldRepaint(_ArchBorderPainter oldDelegate) => false;
}

/// Fenêtre en arc brisé, bordée d'un filet doré et habillée de zellige.
class ArchBadge extends StatelessWidget {
  const ArchBadge({super.key, this.width = 118, this.child});

  final double width;
  final Widget? child;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: width,
      height: width * 1.25,
      child: CustomPaint(
        foregroundPainter: const _ArchBorderPainter(),
        child: ClipPath(
          clipper: const _ArchClipper(),
          child: Stack(
            fit: StackFit.expand,
            children: [
              const ColoredBox(color: fesIndigo),
              const ZelligePattern(muted: true, scale: .8),
              if (child != null) Center(child: child),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Ligne dorée avec un losange central, à placer entre deux sections.
class OrnamentDivider extends StatelessWidget {
  const OrnamentDivider({super.key});

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: Divider(color: zelligeOchre, thickness: 1.2, height: 1),
    );
    return ExcludeSemantics(
      child: Row(
        children: [
          line,
          const SizedBox(width: 8),
          Transform.rotate(
            angle: math.pi / 4,
            child: const SizedBox(
              width: 9,
              height: 9,
              child: ColoredBox(color: zelligeOchre),
            ),
          ),
          const SizedBox(width: 8),
          line,
        ],
      ),
    );
  }
}

/// Bandeau d'en-tête réutilisable (admin, connexion) : fond indigo,
/// zellige discret, arc doré et mot « بلاصة » (blassa).
class MoroccanHeader extends StatelessWidget {
  const MoroccanHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(26),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [fesIndigo, fesBlue]),
      ),
      child: Stack(
        children: [
          const Positioned.fill(child: ZelligePattern(muted: true)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const ArchBadge(
                  width: 62,
                  child: Text(
                    'بلاصة',
                    style: TextStyle(
                      color: zelligeOchre,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: const TextStyle(color: Color(0xfff9e9ca)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
