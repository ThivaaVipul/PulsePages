import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// The star of the logo. With a [scale] of 1 it's 30 wide.
Path starPath(Offset center, double scale) {
  const points = [
    Offset(0, -15),
    Offset(4.4, -5),
    Offset(15, -4.2),
    Offset(7, 3),
    Offset(9.4, 13.4),
    Offset(0, 7.8),
    Offset(-9.4, 13.4),
    Offset(-7, 3),
    Offset(-15, -4.2),
    Offset(-4.4, -5),
  ];
  return Path()..addPolygon([for (final p in points) center + p * scale], true);
}

/// A small star, for marking something.
class StarMark extends StatelessWidget {
  final double size;

  const StarMark({super.key, required this.size});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _StarPainter());
}

class _StarPainter extends CustomPainter {
  const _StarPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    starPath(size.center(Offset.zero), size.width / 30),
    Paint()..color = AppColors.cream,
  );

  @override
  bool shouldRepaint(_StarPainter oldDelegate) => false;
}
