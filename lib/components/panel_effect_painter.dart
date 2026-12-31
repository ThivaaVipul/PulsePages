import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/models/panel_effect.dart';
import 'package:pulsepages/theme.dart';

/// Draws a [PanelEffect] as it looks at [time], in seconds.
class PanelEffectPainter extends CustomPainter {
  final PanelEffect effect;
  final double time;

  const PanelEffectPainter(this.effect, this.time);

  static const _colors = [
    AppColors.yellow,
    AppColors.pink,
    AppColors.blue,
    AppColors.red,
    Colors.white,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (effect == PanelEffect.none) return;
    if (effect == PanelEffect.speed) return _paintSpeed(canvas, size);

    // The same places every time, so only the time moves them.
    final random = Random(7);
    // Larger panels get more and larger pieces.
    final scale = sqrt(size.width * size.height / 60000).clamp(0.6, 2.0);
    final count = (18 * scale).round();
    for (var i = 0; i < count; i++) {
      final x = (i + random.nextDouble()) / count;
      final start = random.nextDouble();
      final piece = 0.7 + random.nextDouble() * 0.6;
      final speed = 0.8 + random.nextDouble() * 0.5;
      final color = _colors[i % _colors.length];

      /// From above the panel to below it, again and again.
      double fall(double perSecond) =>
          ((start + time * perSecond * speed) % 1) * 1.2 - 0.1;

      canvas.save();
      switch (effect) {
        case PanelEffect.none || PanelEffect.speed:
          break;
        case PanelEffect.rain:
          final y = fall(1.5);
          canvas.translate((x - y * 0.12 + 0.06) * size.width, y * size.height);
          canvas.rotate(0.16);
          _paintShape(
            canvas,
            Path()..addRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(
                  center: Offset.zero,
                  width: 4.5 * scale,
                  height: 24 * scale * piece,
                ),
                Radius.circular(3 * scale),
              ),
            ),
            const Color(0xFFBFE6FF),
            scale,
          );
        case PanelEffect.snow:
          final sway = sin(time * 1.6 + i) * 0.03;
          canvas.translate((x + sway) * size.width, fall(0.22) * size.height);
          _paintShape(
            canvas,
            Path()..addOval(
              Rect.fromCircle(center: Offset.zero, radius: 5 * scale * piece),
            ),
            Colors.white,
            scale,
          );
        case PanelEffect.hearts:
          final sway = sin(time * 2 + i) * 0.025;
          canvas.translate(
            (x + sway) * size.width,
            (1 - fall(0.3)) * size.height,
          );
          canvas.rotate(sin(time * 2.4 + i) * 0.25);
          _paintShape(
            canvas,
            _heart(11 * scale * piece),
            i.isEven ? AppColors.red : AppColors.pink,
            scale,
          );
        case PanelEffect.party:
          canvas.translate(x * size.width, fall(0.42) * size.height);
          canvas.rotate(i + time * 4 * (i.isEven ? 1 : -1));
          // It turns, so it looks narrow sometimes.
          canvas.scale(1, 0.35 + 0.65 * sin(time * 6 + i).abs());
          _paintShape(
            canvas,
            Path()..addRect(
              Rect.fromCenter(
                center: Offset.zero,
                width: 9 * scale * piece,
                height: 15 * scale * piece,
              ),
            ),
            color,
            scale,
          );
        case PanelEffect.sparkle:
          final shine = sin(pi * ((start + time * 0.8 * speed) % 1));
          canvas.translate(
            x * size.width,
            (0.05 + random.nextDouble() * 0.9) * size.height,
          );
          canvas.scale(shine);
          _paintShape(
            canvas,
            _star(14 * scale * piece),
            i % 3 == 0 ? Colors.white : AppColors.yellow,
            scale,
          );
      }
      canvas.restore();
    }
  }

  /// Lines from the edges to the middle, new ones many times a second.
  void _paintSpeed(Canvas canvas, Size size) {
    final random = Random((time * 12).floor());
    final center = size.center(Offset.zero);
    final outside = size.longestSide;
    for (var i = 0; i < 34; i++) {
      final angle = (i + random.nextDouble()) / 34 * 2 * pi;
      final way = Offset(cos(angle), sin(angle));
      final side = Offset(-way.dy, way.dx) * (outside * 0.026);
      // An ellipse in the middle stays free.
      final inner = Offset(
        way.dx * size.width * (0.33 + random.nextDouble() * 0.13),
        way.dy * size.height * (0.33 + random.nextDouble() * 0.13),
      );
      canvas.drawPath(
        Path()..addPolygon([
          center + inner,
          center + way * outside + side,
          center + way * outside - side,
        ], true),
        Paint()..color = i.isEven ? AppColors.ink : Colors.white,
      );
    }
  }

  static void _paintShape(Canvas canvas, Path path, Color color, double scale) {
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8 * scale
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.ink,
      );
  }

  static Path _heart(double size) =>
      Path()
        ..moveTo(0, size)
        ..cubicTo(
          -size * 1.7,
          -size * 0.1,
          -size * 0.8,
          -size * 1.3,
          0,
          -size * 0.4,
        )
        ..cubicTo(size * 0.8, -size * 1.3, size * 1.7, -size * 0.1, 0, size)
        ..close();

  static Path _star(double size) =>
      Path()..addPolygon([
        for (var i = 0; i < 8; i++)
          Offset(sin(i * pi / 4), -cos(i * pi / 4)) *
              (i.isEven ? size : size * 0.32),
      ], true);

  @override
  bool shouldRepaint(PanelEffectPainter oldDelegate) =>
      oldDelegate.effect != effect || oldDelegate.time != time;
}
