import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'style.dart';

/// The magician and his crystal ball. The ball is the tap target: no label, the
/// glow is the invitation. Everything here is a handful of layered gradients so
/// it holds frame rate on a mid-range phone.
class MagicianBall extends StatefulWidget {
  /// How far the ball sits inside its own box, as a fraction of the height.
  static const double ballYFactor = 0.30;

  final double height;

  /// 0 while idle, 0..1 while a card is being drawn out of the ball.
  final double draw;

  final VoidCallback? onTap;

  const MagicianBall({super.key, required this.height, this.draw = 0, this.onTap});

  @override
  State<MagicianBall> createState() => _MagicianBallState();
}

class _MagicianBallState extends State<MagicianBall> with SingleTickerProviderStateMixin {
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = Size(double.infinity, widget.height);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _breath,
        builder: (context, _) => CustomPaint(
          size: size,
          painter: _MagicianPainter(breath: _breath.value, draw: widget.draw),
        ),
      ),
    );
  }
}

class _MagicianPainter extends CustomPainter {
  final double breath; // 0..1, slow idle pulse
  final double draw; // 0..1, the moment a card comes out

  _MagicianPainter({required this.breath, required this.draw});

  static const _violet = Color(0xFF8B5CF6);
  static const _violetDeep = Color(0xFF4C1D95);
  static const _violetLight = Color(0xFFEDE4FF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h * MagicianBall.ballYFactor;
    final ballR = math.min(w * 0.10, h * 0.18);

    _floor(canvas, w, h, cx, cy);
    _figure(canvas, w, h, cx, cy, ballR);
    _ball(canvas, cx, cy, ballR);
  }

  void _floor(Canvas canvas, double w, double h, double cx, double cy) {
    final rect = Rect.fromCenter(center: Offset(cx, h * 0.96), width: w * 0.72, height: h * 0.10);
    canvas.drawOval(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xFF2A1B4A).withValues(alpha: 0.55), Colors.transparent],
        ).createShader(rect),
    );
  }

  void _figure(Canvas canvas, double w, double h, double cx, double cy, double ballR) {
    // A person in a robe, seen from the front: narrow hooded head, shoulders
    // wider than the head, a waist that pinches in, and a hem that curves up
    // at the edges instead of ending on a straight line. The last version
    // flared straight out to a flat hem, which read as a table with a lamp on
    // it; a body needs shoulders wider than its head and a hem that is not a
    // ruler.
    final hemY = h * 0.995;
    final hipY = h * 0.86;
    final waistY = h * 0.775;
    final shoulderY = h * 0.656;
    final hemHalf = w * 0.094;
    final hipHalf = w * 0.086;
    final waistHalf = w * 0.074;
    final shoulderHalf = w * 0.070;

    final body = Path()
      ..moveTo(cx - shoulderHalf, shoulderY)
      ..quadraticBezierTo(cx - shoulderHalf * 1.02, waistY, cx - waistHalf, waistY)
      ..quadraticBezierTo(cx - waistHalf * 1.18, hipY, cx - hipHalf, hipY)
      ..quadraticBezierTo(cx - hipHalf * 1.1, hemY - h * 0.02, cx - hemHalf, hemY - h * 0.006)
      ..quadraticBezierTo(cx, hemY + h * 0.012, cx + hemHalf, hemY - h * 0.006)
      ..quadraticBezierTo(cx + hipHalf * 1.1, hemY - h * 0.02, cx + hipHalf, hipY)
      ..quadraticBezierTo(cx + waistHalf * 1.18, hipY, cx + waistHalf, waistY)
      ..quadraticBezierTo(cx + shoulderHalf * 1.02, waistY, cx + shoulderHalf, shoulderY)
      ..quadraticBezierTo(cx, shoulderY - h * 0.016, cx - shoulderHalf, shoulderY)
      ..close();

    final bodyRect = Rect.fromLTRB(cx - hemHalf, shoulderY - h * 0.02, cx + hemHalf, hemY);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF242C42), Color(0xFF121723)],
        ).createShader(bodyRect),
    );

    // the ball's light down the front of the robe, so the shape reads at night
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_violet.withValues(alpha: 0.42), gold.withValues(alpha: 0.10), Colors.transparent],
        ).createShader(bodyRect),
    );

    // neck, then the head: an oval, not a cone. The hood is a shell behind it.
    final neckRect = Rect.fromCenter(
      center: Offset(cx, shoulderY - h * 0.012),
      width: w * 0.056,
      height: h * 0.045,
    );
    canvas.drawRect(neckRect, Paint()..color = const Color(0xFF1E2536));

    final headCenter = Offset(cx, h * 0.600);
    final headRect = Rect.fromCenter(center: headCenter, width: w * 0.100, height: h * 0.118);

    final hood = Path()
      ..moveTo(headCenter.dx, headCenter.dy - h * 0.072)
      ..quadraticBezierTo(headCenter.dx + w * 0.074, headCenter.dy - h * 0.036,
          headCenter.dx + w * 0.060, headCenter.dy + h * 0.034)
      ..quadraticBezierTo(headCenter.dx + w * 0.036, headCenter.dy + h * 0.058,
          headCenter.dx, headCenter.dy + h * 0.060)
      ..quadraticBezierTo(headCenter.dx - w * 0.036, headCenter.dy + h * 0.058,
          headCenter.dx - w * 0.060, headCenter.dy + h * 0.034)
      ..quadraticBezierTo(headCenter.dx - w * 0.074, headCenter.dy - h * 0.036,
          headCenter.dx, headCenter.dy - h * 0.072)
      ..close();
    canvas.drawPath(
      hood,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF39445F), Color(0xFF161C29)],
        ).createShader(Rect.fromCenter(center: headCenter, width: w * 0.13, height: h * 0.12)),
    );
    // the hood's own edge, lit from above by the glass it carries
    canvas.drawPath(
      hood,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = _violet.withValues(alpha: 0.26 + 0.18 * breath),
    );

    // the face stays a shadow inside the hood, with one edge lit by the ball
    canvas.drawOval(headRect, Paint()..color = const Color(0xFF05070C));
    canvas.drawArc(
      headRect.deflate(0.6),
      math.pi * 1.12,
      math.pi * 0.76,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = _violet.withValues(alpha: 0.30 + 0.28 * breath),
    );

    // shoulders catch a thin rim of the ball's light
    canvas.drawPath(
      Path()
        ..moveTo(cx - shoulderHalf * 0.96, shoulderY + h * 0.004)
        ..quadraticBezierTo(cx, shoulderY - h * 0.014, cx + shoulderHalf * 0.96, shoulderY + h * 0.004),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round
        ..color = _violet.withValues(alpha: 0.18 + 0.16 * breath),
    );

  }

  void _ball(Canvas canvas, double cx, double cy, double r) {
    final surge = Curves.easeOut.transform(math.min(1.0, draw * 1.6));
    final glow = (0.55 + 0.45 * breath) * (1 + 2.2 * surge);
    final scale = 1 + 0.06 * surge + 0.015 * breath;
    final center = Offset(cx, cy);

    // three layered glows, no blur filter
    for (final layer in [
      [r * 3.6, 0.10 * glow],
      [r * 2.2, 0.16 * glow],
      [r * 1.45, 0.26 * glow],
    ]) {
      final radius = (layer[0]) * scale;
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [_violet.withValues(alpha: (layer[1]).clamp(0.0, 1.0)), Colors.transparent],
          ).createShader(rect),
      );
    }

    final coreRect = Rect.fromCircle(center: center, radius: r * scale);
    canvas.drawCircle(
      center,
      r * scale,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [
            _violetLight.withValues(alpha: 0.95),
            _violet.withValues(alpha: 0.92),
            _violetDeep,
          ],
          stops: const [0.0, 0.42, 1.0],
        ).createShader(coreRect),
    );

    // the rim, and one small sparkle so it reads as crystal
    canvas.drawCircle(
      center,
      r * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.28 + 0.25 * surge),
    );
    final sparkle = Offset(center.dx - r * 0.34, center.dy - r * 0.38);
    final sparklePath = Path()
      ..moveTo(sparkle.dx, sparkle.dy - r * 0.34)
      ..quadraticBezierTo(sparkle.dx + r * 0.06, sparkle.dy - r * 0.06, sparkle.dx + r * 0.34, sparkle.dy)
      ..quadraticBezierTo(sparkle.dx + r * 0.06, sparkle.dy + r * 0.06, sparkle.dx, sparkle.dy + r * 0.34)
      ..quadraticBezierTo(sparkle.dx - r * 0.06, sparkle.dy + r * 0.06, sparkle.dx - r * 0.34, sparkle.dy)
      ..quadraticBezierTo(sparkle.dx - r * 0.06, sparkle.dy - r * 0.06, sparkle.dx, sparkle.dy - r * 0.34)
      ..close();
    canvas.drawPath(
      sparklePath,
      Paint()..color = Colors.white.withValues(alpha: 0.35 + 0.4 * surge),
    );
  }

  @override
  bool shouldRepaint(_MagicianPainter old) => old.breath != breath || old.draw != draw;
}
