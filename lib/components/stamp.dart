import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// A postage stamp with the name of a place.
class Stamp extends StatelessWidget {
  final String place;

  const Stamp(this.place, {super.key});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 0.14,
      child: PhysicalShape(
        clipper: const _StampClipper(),
        color: AppColors.paper,
        elevation: 4,
        child: SizedBox(
          width: 88,
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: CustomPaint(painter: _SeaPainter()),
                ),
                const SizedBox(height: 4),
                Text(
                  // Like "Beach Road, Galle". The rest is on the event's page.
                  place.split(',').first,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: comicFont,
                    fontSize: 16,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuts small round holes out of the edge.
class _StampClipper extends CustomClipper<Path> {
  const _StampClipper();

  @override
  Path getClip(Size size) {
    final holes = Path();
    void addHoles(double length, Offset Function(double at) place) {
      final count = (length / 9).round();
      for (var i = 0; i <= count; i++) {
        holes.addOval(
          Rect.fromCircle(center: place(i * length / count), radius: 2.8),
        );
      }
    }

    addHoles(size.width, (at) => Offset(at, 0));
    addHoles(size.width, (at) => Offset(at, size.height));
    addHoles(size.height, (at) => Offset(0, at));
    addHoles(size.height, (at) => Offset(size.width, at));
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      holes,
    );
  }

  @override
  bool shouldReclip(_StampClipper oldClipper) => false;
}

class _SeaPainter extends CustomPainter {
  const _SeaPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final Size(:width, :height) = size;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = const Color(0xFF3D5BFF))
      ..drawCircle(
        Offset(width * 0.7, height * 0.36),
        height * 0.19,
        Paint()..color = AppColors.yellow,
      )
      ..drawPath(
        Path()
          ..moveTo(0, height * 0.75)
          ..quadraticBezierTo(
            width * 0.25,
            height * 0.5,
            width * 0.5,
            height * 0.72,
          )
          ..quadraticBezierTo(width * 0.75, height * 0.92, width, height * 0.68)
          ..lineTo(width, height)
          ..lineTo(0, height)
          ..close(),
        Paint()..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(_SeaPainter oldDelegate) => false;
}
