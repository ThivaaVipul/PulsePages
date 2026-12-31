import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/theme.dart';

/// A drawing on the colorful background of a comic.
class ComicPicture extends StatelessWidget {
  /// A name in [pictures].
  final String name;

  /// Panels next to each other get different backgrounds.
  final int index;

  /// Moves the drawing away from a sticker.
  final Alignment alignment;

  /// Keeps the drawing out of the way of a text at the bottom.
  final double bottomSpace;

  const ComicPicture(
    this.name, {
    super.key,
    this.index = 0,
    this.alignment = Alignment.center,
    this.bottomSpace = 0,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border.fromBorderSide(
          BorderSide(color: AppColors.ink, width: 3),
        ),
      ),
      child: ClipRect(
        child: CustomPaint(
          painter: _BackgroundPainter(index),
          child: Padding(
            padding: EdgeInsets.only(bottom: bottomSpace),
            child: Align(
              alignment: alignment,
              child: FractionallySizedBox(
                heightFactor: 0.78,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: SvgPicture.asset(pictureAsset(name)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundPainter extends CustomPainter {
  final int index;

  const _BackgroundPainter(this.index);

  @override
  void paint(Canvas canvas, Size size) {
    switch (index % 5) {
      case 0:
        _paintDots(canvas, size, AppColors.pink);
      case 1:
        _paintRays(canvas, size, AppColors.red, AppColors.yellow);
      case 2:
        _paintDots(canvas, size, AppColors.blue);
      case 3:
        _paintRays(canvas, size, AppColors.violet, const Color(0xFFD9CBFF));
      default:
        _paintDots(canvas, size, AppColors.orange);
    }
  }

  static void _paintDots(Canvas canvas, Size size, Color color) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final dot = Paint()..color = Colors.white.withAlpha(105);
    for (var row = 0; row * 7 < size.height + 7; row++) {
      for (var x = row.isOdd ? 6.0 : 0.0; x < size.width + 6; x += 12) {
        canvas.drawCircle(Offset(x, row * 7), 2.4, dot);
      }
    }
  }

  static void _paintRays(Canvas canvas, Size size, Color color, Color ray) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final center = size.center(Offset.zero);
    for (var i = 0; i < 12; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: size.longestSide),
        i * pi / 6,
        pi / 12,
        true,
        Paint()..color = ray,
      );
    }
  }

  @override
  bool shouldRepaint(_BackgroundPainter oldDelegate) =>
      oldDelegate.index != index;
}
