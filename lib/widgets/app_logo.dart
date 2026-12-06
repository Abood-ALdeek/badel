import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum LogoBackground { none, rounded, square }

/// The Badel logo: two curved arrows chasing each other (a swap) around a
/// small pink spark, on an indigo-violet gradient. Drawn in code so the in-app logo,
/// launcher icon and splash image all match (see tool/render_icons_test.dart).
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 56, this.background = LogoBackground.rounded});

  final double size;
  final LogoBackground background;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: LogoPainter(background: background)),
    );
  }
}

class LogoPainter extends CustomPainter {
  const LogoPainter({this.background = LogoBackground.rounded, this.scale = 1.0, this.arrowColor = Colors.white});

  final LogoBackground background;
  final double scale;
  final Color arrowColor;

  static const _bg = [Color(0xFF24126E), Color(0xFF4B2FE0), Color(0xFF8E4DFF)];

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & Size.square(s);

    if (background != LogoBackground.none) {
      final paint = Paint()
        ..shader = const LinearGradient(
          colors: _bg,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect);
      if (background == LogoBackground.rounded) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(s * 0.28)), paint);
      } else {
        canvas.drawRect(rect, paint);
      }
      canvas.drawCircle(
        Offset(s * 0.2, s * 0.12),
        s * 0.6,
        Paint()
          ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.18), Colors.transparent])
              .createShader(Rect.fromCircle(center: Offset(s * 0.2, s * 0.12), radius: s * 0.6)),
      );
    }

    canvas.save();
    canvas.translate(s / 2, s / 2);
    canvas.scale(scale);
    canvas.translate(-s / 2, -s / 2);

    final center = Offset(s / 2, s / 2);
    final r = s * 0.27;
    final stroke = s * 0.085;
    final arc = Paint()
      ..color = arrowColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final head = Paint()..color = arrowColor;

    // Two arcs, each ~130°, leaving gaps where the arrow heads sit.
    void arrow(double start) {
      const sweep = 2.25;
      canvas.drawArc(Rect.fromCircle(center: center, radius: r), start, sweep, false, arc);
      final end = start + sweep;
      final tip = center + Offset(math.cos(end), math.sin(end)) * r;
      // Tangent direction at the end of the arc (clockwise).
      final dir = Offset(-math.sin(end), math.cos(end));
      final normal = Offset(math.cos(end), math.sin(end));
      final h = s * 0.13;
      final path = Path()
        ..moveTo((tip + dir * h * 0.95).dx, (tip + dir * h * 0.95).dy)
        ..lineTo((tip + normal * h * 0.7 - dir * h * 0.15).dx, (tip + normal * h * 0.7 - dir * h * 0.15).dy)
        ..lineTo((tip - normal * h * 0.7 - dir * h * 0.15).dx, (tip - normal * h * 0.7 - dir * h * 0.15).dy)
        ..close();
      canvas.drawPath(path, head);
    }

    arrow(-math.pi * 0.92);
    arrow(math.pi * 0.08);

    // Amber spark in the middle.
    canvas.drawCircle(
      center,
      s * 0.075,
      Paint()
        ..shader = const LinearGradient(colors: [Color(0xFFFF8CC6), Color(0xFFFF3D8B)])
            .createShader(Rect.fromCircle(center: center, radius: s * 0.075)),
    );
    canvas.drawCircle(
      center + Offset(-s * 0.02, -s * 0.02),
      s * 0.025,
      Paint()..color = Colors.white.withValues(alpha: 0.6),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(LogoPainter old) =>
      old.background != background || old.scale != scale || old.arrowColor != arrowColor;
}
