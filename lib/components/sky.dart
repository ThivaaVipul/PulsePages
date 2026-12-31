import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The sky changes with the time of the day. All of its colors are dark enough
/// for white text.
enum SkyTime {
  morning([Color(0xFF17508F), Color(0xFF6B4A86), Color(0xFF993D5A)]),
  day([Color(0xFF0B46A0), Color(0xFF0A5B9E), Color(0xFF0D637D)]),
  evening([Color(0xFF34236E), Color(0xFF7A2F6E), Color(0xFF9E394D)]),
  night([Color(0xFF0B1238), Color(0xFF1B2560), Color(0xFF3A3C8F)]);

  /// From top to bottom.
  final List<Color> colors;

  const SkyTime(this.colors);

  factory SkyTime.at(DateTime time) => switch (time.hour) {
    < 5 => night,
    < 10 => morning,
    < 17 => day,
    < 20 => evening,
    _ => night,
  };
}

/// The background of the app.
class Sky extends StatelessWidget {
  /// Now, if it's null.
  final SkyTime? time;
  final Widget child;

  const Sky({super.key, this.time, required this.child});

  @override
  Widget build(BuildContext context) {
    final time = this.time ?? SkyTime.at(DateTime.now());
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: time.colors,
          ),
        ),
        child: CustomPaint(
          painter: time == SkyTime.night ? const _FarStars() : null,
          child: child,
        ),
      ),
    );
  }
}

class _FarStars extends CustomPainter {
  const _FarStars();

  @override
  void paint(Canvas canvas, Size size) {
    // Always the same places, spread over the top of the sky.
    for (var i = 1; i <= 46; i++) {
      final x = i * 0.618034 % 1;
      final y = i * 0.754878 % 1;
      canvas.drawCircle(
        Offset(x * size.width, y * size.height * 0.75),
        0.6 + i % 3 * 0.35,
        Paint()..color = Colors.white.withAlpha(((1 - y) * 130).round() + 30),
      );
    }
  }

  @override
  bool shouldRepaint(_FarStars oldDelegate) => false;
}
