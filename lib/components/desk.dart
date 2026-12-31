import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pulsepages/theme.dart';

/// The background of the app: a craft table with a grid.
class Desk extends StatelessWidget {
  final Widget child;

  const Desk({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ColoredBox(
        color: AppColors.desk,
        child: CustomPaint(painter: const _GridPainter(), child: child),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final thin = Paint()..color = Colors.white.withAlpha(18);
    final thick = Paint()..color = Colors.white.withAlpha(46);
    for (var i = 0; i * 16 < size.longestSide; i++) {
      final at = i * 16.0;
      final paint = i % 5 == 0 ? thick : thin;
      canvas.drawLine(Offset(at, 0), Offset(at, size.height), paint);
      canvas.drawLine(Offset(0, at), Offset(size.width, at), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => false;
}
