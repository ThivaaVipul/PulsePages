import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pulsepages/components/comic_photo.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/panel_effect_painter.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/stamp.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/components/word_bubble.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/theme.dart';

enum PanelKind {
  /// Next to another one.
  small,

  /// Wide and low: the words, the drawing and the sound are in a row.
  strip,

  /// Wide and high.
  large,

  /// The whole picture of a video.
  full,
}

/// The corners of a panel. The lines between the panels aren't straight.
class PanelShape {
  final Offset topLeft;
  final Offset topRight;
  final Offset bottomRight;
  final Offset bottomLeft;
  final PanelKind kind;

  /// It's the right one of two.
  final bool isRight;

  const PanelShape(
    this.topLeft,
    this.topRight,
    this.bottomRight,
    this.bottomLeft, {
    required this.kind,
    this.isRight = false,
  });

  Path get path =>
      Path()..addPolygon([topLeft, topRight, bottomRight, bottomLeft], true);

  Rect get bounds => path.getBounds();

  /// The part between the slanted lines.
  Rect get inside => Rect.fromLTRB(
    max(topLeft.dx, bottomLeft.dx),
    max(topLeft.dy, topRight.dy),
    min(topRight.dx, bottomRight.dx),
    min(bottomLeft.dy, bottomRight.dy),
  );
}

/// How far the parts of a panel are in a video. They're all there at 1.
class PanelPose {
  final double picture;
  final double sound;
  final double words;

  /// Turns the rays behind the drawing, in radians.
  final double turn;

  /// Moves closer to the photo.
  final double zoom;

  /// Moves the effect, in seconds.
  final double time;

  const PanelPose({
    this.picture = 1,
    this.sound = 1,
    this.words = 1,
    this.turn = 0,
    this.zoom = 1,
    this.time = 1.3,
  });
}

/// One moment of the day, in the place that [shape] has on the page.
class ComicPanel extends StatelessWidget {
  final PanelShape shape;
  final ComicMoment moment;
  final bool showPlace;
  final PanelPose pose;

  /// How much larger the words are in a video.
  static const _fullWords = 1.75;

  const ComicPanel({
    super.key,
    required this.shape,
    required this.moment,
    this.showPlace = true,
    this.pose = const PanelPose(),
  });

  @override
  Widget build(BuildContext context) {
    final kind = shape.kind;
    final inside = shape.inside;
    final isRight = shape.isRight;
    final isPhoto = moment.photoUrl != null;
    final place = showPlace ? moment.place ?? '' : '';
    final hasStamp =
        place.isNotEmpty && (kind == PanelKind.large || kind == PanelKind.full);

    final words = _Words(
      moment.words.trim(),
      place: hasStamp ? '' : place,
      kind: kind,
      shape: moment.shape,
    );
    final wordsSize = words.measure(switch (kind) {
      PanelKind.small => inside.width - 8,
      PanelKind.strip => 170,
      PanelKind.large => hasStamp ? 290 : 330,
      PanelKind.full => (inside.width - 28) / _fullWords,
    });
    final wordsScale = kind == PanelKind.full ? _fullWords : 1.0;
    final wordsRect = _placeWords(wordsSize * wordsScale, hasStamp: hasStamp);

    final hasSound = moment.sound.trim().isNotEmpty;
    final pictureRect = _placePicture(
      wordsRect,
      isBesideSound: hasSound && kind == PanelKind.small,
    );
    final soundRect = _placeSound(pictureRect, isPhoto: isPhoto);
    final target =
        isPhoto
            ? Offset(inside.center.dx, inside.top + inside.height * 0.4)
            : pictureRect.center;
    final tagSize = kind == PanelKind.full ? 24.0 : 14.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: ClipPath(
            clipper: _ShapeClipper(shape),
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: shape.bounds,
                  child:
                      isPhoto
                          ? Transform.scale(
                            scale: pose.zoom,
                            child: ComicPhoto(
                              url: moment.photoUrl!,
                              isDrawn: moment.isDrawn,
                              placeholder: _buildDrawing(
                                pictureRect.shift(-shape.bounds.topLeft),
                              ),
                            ),
                          )
                          : _buildDrawing(
                            pictureRect.shift(-shape.bounds.topLeft),
                          ),
                ),
                Positioned.fromRect(
                  rect: shape.bounds,
                  child: CustomPaint(
                    painter: PanelEffectPainter(moment.effect, pose.time),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(child: CustomPaint(painter: _BorderPainter(shape))),
        Positioned(
          left: isRight ? null : shape.topLeft.dx,
          top: isRight ? shape.topRight.dy : shape.topLeft.dy,
          child:
              isRight
                  // From the right edge, without knowing the page's width.
                  ? Transform.translate(
                    offset: Offset(shape.topRight.dx, 0),
                    child: FractionalTranslation(
                      translation: const Offset(-1, 0),
                      child: ComicTag(eventTime(moment.time), size: tagSize),
                    ),
                  )
                  : ComicTag(eventTime(moment.time), size: tagSize),
        ),
        if (hasStamp)
          Positioned(
            left: shape.bottomLeft.dx + (kind == PanelKind.full ? 16 : 14),
            top: kind == PanelKind.full ? shape.topLeft.dy + 62 : null,
            bottom: null,
            child: _aboveFloor(
              kind == PanelKind.full
                  ? Transform.scale(
                    scale: 1.3 * pose.words,
                    alignment: Alignment.topLeft,
                    child: Stamp(place),
                  )
                  : Stamp(place),
              floor: kind == PanelKind.full ? null : inside.bottom - 14,
            ),
          ),
        if (hasSound && pose.sound > 0)
          Positioned.fromRect(
            rect: soundRect,
            child: Transform.scale(
              // It comes from above.
              scale: 1 + (1 - pose.sound) * 1.6,
              child: Opacity(
                opacity: (pose.sound * 3).clamp(0, 1),
                child: Transform.rotate(
                  angle: (isRight ? -7 : 7) * pi / 180,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: StickerText(
                      '${moment.sound.trim()}!',
                      size: switch (kind) {
                        PanelKind.small => 40,
                        PanelKind.strip => 50,
                        PanelKind.large => 62,
                        PanelKind.full => 118,
                      },
                      color:
                          moment.color % 5 == 1
                              ? AppColors.yellow
                              : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (words.isNotEmpty && pose.words > 0)
          Positioned.fromRect(
            rect: wordsRect,
            child: Transform.scale(
              scale: pose.words,
              child: FittedBox(
                child: SizedBox.fromSize(
                  size: wordsSize,
                  child: WordBubble(
                    shape: moment.shape,
                    target: (target - wordsRect.topLeft) / wordsScale,
                    child: words,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// Puts [child] on a line, whatever its height is.
  Widget _aboveFloor(Widget child, {required double? floor}) {
    if (floor == null) return child;
    return Transform.translate(
      offset: Offset(0, floor),
      child: FractionalTranslation(
        translation: const Offset(0, -1),
        child: child,
      ),
    );
  }

  Rect _placeWords(Size size, {required bool hasStamp}) {
    final inside = shape.inside;
    final isFull = shape.kind == PanelKind.full;
    final bottom = inside.bottom - (isFull ? 34 : 9);
    final left = switch (shape.kind) {
      PanelKind.full => inside.center.dx - size.width / 2,
      PanelKind.large when hasStamp => inside.right - 10 - size.width,
      PanelKind.small when shape.isRight =>
        shape.bottomRight.dx - 10 - size.width,
      _ => shape.bottomLeft.dx + 10,
    };
    return Rect.fromLTWH(left, bottom - size.height, size.width, size.height);
  }

  /// The drawing is between the time and the words, so nothing covers it.
  Rect _placePicture(Rect words, {required bool isBesideSound}) {
    final inside = shape.inside;
    final tail = moment.shape == WordShape.box ? 0.0 : 9.0;
    switch (shape.kind) {
      case PanelKind.small:
        final top = inside.top + 22;
        final size = min(words.top - tail - top, inside.width * 0.56);
        final x =
            !isBesideSound
                ? inside.center.dx
                : shape.isRight
                ? shape.topRight.dx - 12 - size / 2
                : shape.topLeft.dx + 12 + size / 2;
        return Rect.fromCenter(
          center: Offset(x, (top + words.top - tail) / 2),
          width: size,
          height: size,
        );
      case PanelKind.strip:
        final size = inside.height - 4;
        return Rect.fromCenter(
          center: Offset(
            max(inside.center.dx, words.right + size * 0.42),
            inside.center.dy,
          ),
          width: size,
          height: size,
        );
      case PanelKind.large:
        final size = min(words.top - tail - inside.top + 14, 240.0);
        return Rect.fromCenter(
          center: Offset(inside.center.dx - 14, inside.top - 2 + size / 2),
          width: size,
          height: size,
        );
      case PanelKind.full:
        return Rect.fromCenter(
          center: Offset(inside.center.dx, inside.top + inside.height * 0.52),
          width: 370,
          height: 370,
        );
    }
  }

  Rect _placeSound(Rect picture, {required bool isPhoto}) {
    final inside = shape.inside;
    switch (shape.kind) {
      case PanelKind.small when !isPhoto:
        // Next to the drawing, and a little over the edge of the panel.
        final top = max(inside.top + 25, picture.center.dy - 38);
        final bottom = max(top + 24, picture.bottom - 6);
        return shape.isRight
            ? Rect.fromLTRB(inside.left - 14, top, picture.left + 10, bottom)
            : Rect.fromLTRB(picture.right - 10, top, inside.right + 14, bottom);
      case PanelKind.small:
        // Next to the time.
        return shape.isRight
            ? Rect.fromLTRB(
              inside.left - 10,
              inside.top,
              inside.right - 76,
              inside.top + 58,
            )
            : Rect.fromLTRB(
              inside.left + 80,
              inside.top + 2,
              inside.right + 10,
              inside.top + 60,
            );
      case PanelKind.strip:
        return Rect.fromLTRB(
          max(picture.right - 26, inside.right - 150),
          inside.top + 4,
          inside.right + 4,
          inside.top + 74,
        );
      case PanelKind.large:
        return Rect.fromLTRB(
          isPhoto ? inside.right - 240 : picture.center.dx + 14,
          inside.top + 2,
          inside.right + 5,
          inside.top + 88,
        );
      case PanelKind.full:
        return Rect.fromLTRB(
          inside.left + (moment.place != null && showPlace ? 118 : 24),
          inside.top + 40,
          inside.right - 4,
          inside.top + 210,
        );
    }
  }

  Widget _buildDrawing(Rect rect) {
    return CustomPaint(
      painter: ComicBackground(moment.color, turn: pose.turn),
      child: Stack(
        children: [
          Positioned.fromRect(
            rect: rect,
            child: Transform.scale(
              scale: pose.picture,
              child: SvgPicture.asset(pictureAsset(moment.picture)),
            ),
          ),
        ],
      ),
    );
  }
}

/// The user's own words, with the place below.
class _Words extends StatelessWidget {
  final String text;
  final String place;
  final PanelKind kind;
  final WordShape shape;

  const _Words(
    this.text, {
    required this.place,
    required this.kind,
    required this.shape,
  });

  bool get isNotEmpty => text.isNotEmpty || place.isNotEmpty;

  TextAlign get _align =>
      shape == WordShape.box ? TextAlign.start : TextAlign.center;

  TextSpan get _span {
    final isLong = text.length > 40;
    return TextSpan(
      children: [
        TextSpan(text: text),
        if (place.isNotEmpty)
          TextSpan(
            text: text.isEmpty ? place : '\n$place',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
      ],
      style: TextStyle(
        // The theme has another one, and this has to be the measured style.
        letterSpacing: 0,
        fontFamily: 'Comic Neue',
        fontSize: switch (kind) {
          PanelKind.full || PanelKind.large => isLong ? 18 : 21,
          _ => isLong ? 14 : 16,
        },
        height: 1.12,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    );
  }

  int get _maxLines =>
      (kind == PanelKind.full ? 5 : 3) + (place.isEmpty ? 0 : 1);

  Size measure(double maxWidth) {
    final padding = shape.padding;
    final painter = TextPainter(
      text: _span,
      maxLines: _maxLines,
      ellipsis: '…',
      textAlign: _align,
      textDirection: TextDirection.ltr,
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout(maxWidth: maxWidth - padding.horizontal);
    // A pixel more, so that the last word stays on its line.
    final size = Size(painter.width + 1, painter.height);
    painter.dispose();
    return padding.inflateSize(size);
  }

  @override
  Widget build(BuildContext context) => Text.rich(
    _span,
    maxLines: _maxLines,
    overflow: TextOverflow.ellipsis,
    textAlign: _align,
  );
}

class _ShapeClipper extends CustomClipper<Path> {
  final PanelShape shape;

  const _ShapeClipper(this.shape);

  @override
  Path getClip(Size size) => shape.path;

  @override
  bool shouldReclip(_ShapeClipper oldClipper) => oldClipper.shape != shape;
}

class _BorderPainter extends CustomPainter {
  final PanelShape shape;

  const _BorderPainter(this.shape);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    shape.path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = shape.kind == PanelKind.full ? 7 : 4
      ..color = AppColors.ink,
  );

  @override
  bool shouldRepaint(_BorderPainter oldDelegate) => oldDelegate.shape != shape;
}
