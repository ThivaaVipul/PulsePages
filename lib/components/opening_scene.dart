import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/sticker_text.dart';

/// Shown while the app starts or logs in: prints are thrown on a pile.
class OpeningScene extends StatefulWidget {
  final String text;

  const OpeningScene({super.key, required this.text});

  @override
  State<OpeningScene> createState() => _OpeningSceneState();
}

class _OpeningSceneState extends State<OpeningScene>
    with SingleTickerProviderStateMixin {
  static const _cards = [
    ('door', 'Knock!'),
    ('tea', 'Slurp!'),
    ('tuktuk', 'Vroom!'),
    ('music', 'La la!'),
    ('sea', 'Whoosh!'),
    ('stars', 'Zoom!'),
  ];

  /// Goes up by one for each card.
  late final _thrown = AnimationController.unbounded(vsync: this);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _thrown.value = 3;
    } else if (!_thrown.isAnimating) {
      _thrown.repeat(
        min: 0,
        // A whole number of rounds, so the pile looks the same at the start.
        max: _cards.length * 100,
        period: Duration(milliseconds: 1100 * _cards.length * 100),
      );
    }
  }

  @override
  void dispose() {
    _thrown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(
              width: 280,
              height: 290,
              child: AnimatedBuilder(
                animation: _thrown,
                builder: (context, _) {
                  final newest = _thrown.value.floor();
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      for (var i = max(0, newest - 3); i <= newest; i++)
                        _buildCard(i, _thrown.value - i),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Semantics(liveRegion: true, child: ComicTag(widget.text, size: 18)),
          ],
        ),
      ),
    );
  }

  Widget _buildCard(int number, double age) {
    final (picture, sound) = _cards[number % _cards.length];
    // Lands in the first part of its turn, and the word pops up after that.
    final landed = Curves.easeOutCubic.transform((age / 0.35).clamp(0, 1));
    final popped = Curves.easeOutBack.transform(
      ((age - 0.3) / 0.25).clamp(0, 1),
    );
    final tilt = const [-7.0, 5.0, -3.0, 8.0, -5.0, 3.0][number % 6];

    return Transform.translate(
      key: ValueKey(number),
      offset: Offset(0, -420 * (1 - landed)),
      child: Transform.rotate(
        angle: (1 - landed) * 0.9,
        child: SizedBox(
          width: 216,
          child: PrintCard(
            tilt: tilt,
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 26),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                AspectRatio(
                  aspectRatio: 1.05,
                  child: ComicPicture(picture, index: number),
                ),
                Positioned(
                  right: -26,
                  top: 4,
                  child: Transform.scale(
                    scale: popped,
                    child: Transform.rotate(
                      angle: 0.15,
                      child: ExcludeSemantics(
                        child: StickerText(
                          sound,
                          size: 38,
                          color: Colors.white,
                        ),
                      ),
                    ),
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
