import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pulsepages/components/event_print.dart';
import 'package:pulsepages/components/notebook.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/theme.dart';

/// Shown while the AI writes: a pencil fills the page, and the pictures of the
/// day are taped in one after the other.
class WritingScene extends StatefulWidget {
  final List<DayEvent> events;

  const WritingScene({super.key, required this.events});

  @override
  State<WritingScene> createState() => _WritingSceneState();
}

class _WritingSceneState extends State<WritingScene>
    with SingleTickerProviderStateMixin {
  static const _steps = [
    ('Scribble!', 'Looking at your day…'),
    ('Scratch!', 'Finding the words…'),
    ('Flip!', 'Taping in the pictures…'),
    ('Tap tap!', 'Reading it again…'),
  ];

  late final _page = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _page.value = 0.6;
    } else if (!_page.isAnimating) {
      _page.repeat();
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _page,
      builder: (context, _) {
        final step = min(
          (_page.value * _steps.length).floor(),
          _steps.length - 1,
        );
        final (sound, text) = _steps[step];

        return Notebook(
          footer: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
            child: Row(
              children: [
                Flexible(
                  child: Semantics(
                    label: 'Writing your journal',
                    excludeSemantics: true,
                    child: ComicTag(text, size: 18),
                  ),
                ),
              ],
            ),
          ),
          children: [
            LayoutBuilder(
              builder:
                  (context, page) => SizedBox(
                    width: page.maxWidth,
                    height: Notebook.lineOf(context) * 14,
                    child: _buildPage(
                      Size(page.maxWidth, Notebook.lineOf(context) * 14),
                      sound: sound,
                      stepTime: _page.value * _steps.length - step,
                    ),
                  ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPage(
    Size size, {
    required String sound,
    required double stepTime,
  }) {
    final writing = _Scribble(size, Notebook.lineOf(context), _page.value);
    // At most three pictures fit.
    final events = widget.events.take(3).toList();
    final popped = Curves.easeOutBack.transform((stepTime / 0.15).clamp(0, 1));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: writing)),
        for (final (index, event) in events.indexed)
          if (_ageOf(index) > 0) _buildPrint(size, event, index, events.length),
        Positioned(
          left: writing.tip.dx - 6,
          top: writing.tip.dy - 58,
          child: SvgPicture.asset(
            pictureAsset('pencil'),
            width: 72,
            height: 72,
          ),
        ),
        Positioned(
          right: 6,
          top: 4,
          child: Transform.scale(
            scale: popped,
            child: Transform.rotate(
              angle: 0.12,
              child: ExcludeSemantics(
                child: StickerText(sound, size: 40, color: Colors.white),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// How long ago a picture was taped in. It's negative before that.
  ///
  /// The first one comes after a quarter of the page.
  double _ageOf(int index) => (_page.value - 0.25 - index * 0.18) / 0.06;

  Widget _buildPrint(Size size, DayEvent event, int index, int count) {
    final age = _ageOf(index);
    final landed = Curves.easeOutBack.transform(age.clamp(0, 1));
    final width = min(112.0, (size.width - 48) / 3);

    return Positioned(
      left: (size.width - count * (width + 8)) / 2 + index * (width + 8) + 4,
      bottom: 10,
      width: width,
      child: Transform.scale(
        scale: 1.7 - 0.7 * landed,
        child: Opacity(
          opacity: age.clamp(0, 1),
          child: PrintCard(
            tilt: index.isEven ? -4 : 5,
            hasTape: true,
            padding: const EdgeInsets.all(6),
            child: AspectRatio(
              aspectRatio: 1.05,
              child: EventPicture(event: event, index: index),
            ),
          ),
        ),
      ),
    );
  }
}

/// Handwriting that nobody can read, up to where the pencil is.
class _Scribble extends CustomPainter {
  /// How far each line goes, as a part of the width. The first is the title.
  static const _lines = [0.42, 0.86, 0.8, 0.9, 0.5, 0.84, 0.88, 0.6];

  final Size page;
  final double line;

  /// From 0 to 1. The page is full a bit before the end.
  final double progress;

  _Scribble(this.page, this.line, this.progress);

  double get _written =>
      (progress / 0.92).clamp(0, 1) * _lines.fold(0, (sum, line) => sum + line);

  static const _margin = 20.0;

  Offset _at(int index, double part) {
    final x = part * page.width;
    final isTitle = index == 0;
    // Two waves together don't look regular.
    final wave = sin(x / 3.1 + index) * 4 + sin(x / 7.3 + index * 2) * 3;
    return Offset(
      _margin + x * (1 - 2 * _margin / page.width),
      line * (index + 1.55) + wave * (isTitle ? 1.7 : 1),
    );
  }

  /// Where the pencil is.
  Offset get tip {
    var left = _written;
    for (final (index, length) in _lines.indexed) {
      if (left <= length) return _at(index, left);
      left -= length;
    }
    return _at(_lines.length - 1, _lines.last);
  }

  @override
  void paint(Canvas canvas, Size size) {
    var left = _written;
    for (final (index, length) in _lines.indexed) {
      if (left <= 0) return;
      final end = min(left, length);
      final path = Path();
      for (var x = 0.0; x <= end * page.width; x += 1.5) {
        final point = _at(index, x / page.width);
        // Spaces between the words.
        final isSpace = (x + index * 23) % 52 > 44;
        if (x == 0 || isSpace) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = index == 0 ? 4.5 : 2.2,
      );
      left -= length;
    }
  }

  @override
  bool shouldRepaint(_Scribble oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.page != page;
}
