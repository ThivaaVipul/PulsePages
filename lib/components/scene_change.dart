import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/audio/sound_effect.dart';
import 'package:pulsepages/theme.dart';

/// How a video goes from one scene to the next.
enum SceneChange {
  /// The next scene pushes the last one to the side.
  push(0.34, SoundEffect.swoopUp),

  /// A star opens in the middle.
  star(0.5, SoundEffect.sparkle),

  /// The next scene falls on the last one.
  drop(0.55, SoundEffect.bounce),

  /// The last scene is cut from one corner to the other.
  slice(0.4, SoundEffect.slice),

  /// Pushes it up.
  lift(0.34, SoundEffect.swoopDown);

  /// In seconds.
  final double length;
  final SoundEffect sound;

  const SceneChange(this.length, this.sound);
}

/// Two scenes during a [SceneChange]. [progress] goes from 0 to 1.
class ChangingScenes extends StatelessWidget {
  final SceneChange change;
  final double progress;
  final Widget last;
  final Widget next;

  const ChangingScenes({
    super.key,
    required this.change,
    required this.progress,
    required this.last,
    required this.next,
  });

  @override
  Widget build(BuildContext context) {
    final way = switch (change) {
      SceneChange.push ||
      SceneChange.lift => Curves.easeOutCubic.transform(progress),
      SceneChange.drop => Curves.bounceOut.transform(progress),
      SceneChange.star ||
      SceneChange.slice => Curves.easeInOut.transform(progress),
    };
    return Stack(
      fit: StackFit.expand,
      children: switch (change) {
        SceneChange.push => [
          FractionalTranslation(translation: Offset(-way, 0), child: last),
          FractionalTranslation(translation: Offset(1 - way, 0), child: next),
        ],
        SceneChange.lift => [
          FractionalTranslation(translation: Offset(0, -way), child: last),
          FractionalTranslation(translation: Offset(0, 1 - way), child: next),
        ],
        SceneChange.drop => [
          last,
          FractionalTranslation(translation: Offset(0, way - 1), child: next),
        ],
        SceneChange.star || SceneChange.slice => [
          last,
          ClipPath(clipper: _Opening(change, way), child: next),
          CustomPaint(painter: _Edge(_Opening(change, way))),
        ],
      },
    );
  }
}

/// The part of the next scene that can be seen.
class _Opening extends CustomClipper<Path> {
  final SceneChange change;
  final double way;

  const _Opening(this.change, this.way);

  @override
  Path getClip(Size size) {
    if (change == SceneChange.slice) {
      // The line is as steep as a cut by hand, and starts outside.
      final lean = size.height * 0.22;
      final x = way * (size.width + 2 * lean) - lean;
      return Path()..addPolygon([
        Offset(-size.width, 0),
        Offset(x + lean, 0),
        Offset(x - lean, size.height),
        Offset(-size.width, size.height),
      ], true);
    }
    final radius = way * size.longestSide * 1.5;
    return Path()..addPolygon([
      for (var i = 0; i < 20; i++)
        size.center(
          Offset(sin(i * pi / 10 + way), -cos(i * pi / 10 + way)) *
              (i.isEven ? radius : radius * 0.62),
        ),
    ], true);
  }

  @override
  bool shouldReclip(_Opening oldClipper) =>
      oldClipper.change != change || oldClipper.way != way;
}

/// The thick line around an opening.
class _Edge extends CustomPainter {
  final _Opening opening;

  const _Edge(this.opening);

  @override
  void paint(Canvas canvas, Size size) {
    final path = opening.getClip(size);
    for (final (width, color) in const [
      (26.0, AppColors.ink),
      (14.0, AppColors.yellow),
    ]) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Edge oldDelegate) =>
      oldDelegate.opening.shouldReclip(opening);
}
