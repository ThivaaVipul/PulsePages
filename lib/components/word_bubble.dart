import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/theme.dart';

/// White paper with an outline, and a tail that points at who is speaking.
class WordBubble extends StatelessWidget {
  final WordShape shape;

  /// From the top left corner of the bubble.
  final Offset target;
  final Widget child;

  const WordBubble({
    super.key,
    required this.shape,
    required this.target,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _BubblePainter(shape, target),
    child: Padding(padding: shape.padding, child: child),
  );
}

class _BubblePainter extends CustomPainter {
  final WordShape shape;
  final Offset target;

  const _BubblePainter(this.shape, this.target);

  @override
  void paint(Canvas canvas, Size size) {
    final path = switch (shape) {
      WordShape.box => Path()..addRect(Offset.zero & size),
      WordShape.speech => _speech(size),
      WordShape.thought => _thought(size),
    };
    canvas
      ..drawPath(path, Paint()..color = AppColors.paper)
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = inkSide.width
          ..color = AppColors.ink,
      );
  }

  /// Where the tail starts, on the upper edge near the [target].
  Offset _root(Size size) =>
      Offset(target.dx.clamp(26, max(26, size.width - 26)).toDouble(), 0);

  Offset _tip(Offset root, double length) {
    final way = target - root;
    final angle = (atan2(way.dx, -way.dy)).clamp(-0.9, 0.9);
    return root + Offset(sin(angle), -cos(angle)) * length;
  }

  Path _speech(Size size) {
    final root = _root(size);
    final tip = _tip(root, 19);
    final tail =
        Path()
          ..moveTo(root.dx - 9, 4)
          ..quadraticBezierTo(root.dx - 4, -4, tip.dx, tip.dy)
          ..quadraticBezierTo(root.dx + 7, -4, root.dx + 9, 4)
          ..close();
    final body =
        Path()..addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.elliptical(min(24, size.width / 2), size.height / 2),
          ),
        );
    return Path.combine(PathOperation.union, body, tail);
  }

  Path _thought(Size size) {
    var cloud =
        Path()..addRRect(
          RRect.fromRectAndRadius(
            (Offset.zero & size).deflate(5),
            const Radius.circular(12),
          ),
        );
    void addPuffs(double length, Offset Function(double at) place) {
      final count = max(1, (length / 19).round());
      for (var i = 0; i < count; i++) {
        final puff =
            Path()..addOval(
              Rect.fromCircle(
                center: place((i + 0.5) * length / count),
                radius: length / count * 0.62,
              ),
            );
        cloud = Path.combine(PathOperation.union, cloud, puff);
      }
    }

    const inset = 9.0;
    final width = size.width - inset * 2;
    final height = size.height - inset * 2;
    addPuffs(width, (at) => Offset(inset + at, inset));
    addPuffs(width, (at) => Offset(inset + at, size.height - inset));
    addPuffs(height, (at) => Offset(inset, inset + at));
    addPuffs(height, (at) => Offset(size.width - inset, inset + at));

    final root = _root(size);
    return cloud
      ..addOval(Rect.fromCircle(center: _tip(root, 9), radius: 4.5))
      ..addOval(Rect.fromCircle(center: _tip(root, 19), radius: 2.8));
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.target != target;
}
