import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/stamp.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/theme.dart';

/// Splits the events of a day into pages with up to six panels each.
List<List<DayEvent>> comicPages(List<DayEvent> events) {
  final count = (events.length / 6).ceil();
  final pages = <List<DayEvent>>[];
  var start = 0;
  for (var i = 0; i < count; i++) {
    // Seven events are four and three, not six and one.
    final end = start + ((events.length - start) / (count - i)).ceil();
    pages.add(events.sublist(start, end));
    start = end;
  }
  return pages;
}

/// A photo for a panel. It's made smaller, because it can be from a camera.
ImageProvider comicPhoto(String url) => ResizeImage(
  CachedNetworkImageProvider(url),
  width: 1080,
  height: 1440,
  policy: ResizeImagePolicy.fit,
);

/// A day as a page of a comic book, for sharing. It always has the same size,
/// so it looks the same from every phone.
class ComicPage extends StatelessWidget {
  static const size = Size(450, 600);

  final DateTime day;

  /// The title of the journal. Without one, the page shows the weekday.
  final String? title;

  /// From one to six, see [comicPages].
  final List<DayEvent> events;

  /// Starts at 1. Only the first page has the title.
  final int number;
  final bool showPlaces;

  const ComicPage({
    super.key,
    required this.day,
    required this.title,
    required this.events,
    this.number = 1,
    this.showPlaces = true,
  });

  @override
  Widget build(BuildContext context) {
    final lines = _titleLines(title ?? DateFormat('EEEE').format(day));
    final titleHeight = number > 1 ? 0.0 : (lines.length == 1 ? 66.0 : 104.0);
    final panels = _panels(events.length, top: titleHeight + 32);

    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: ColoredBox(
          color: AppColors.paper,
          child: Stack(
            children: [
              if (number == 1)
                Positioned(
                  left: 8,
                  top: 4,
                  width: size.width - 20,
                  height: titleHeight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: StickerText(
                      lines.join('\n'),
                      size: 60,
                      isCutOut: false,
                    ),
                  ),
                ),
              Positioned(
                left: 15,
                right: 15,
                top: titleHeight + 4,
                child: _buildDate(),
              ),
              for (final (i, panel) in panels.indexed)
                Positioned.fill(
                  child: _PanelView(
                    panel: panel,
                    event: events[i],
                    index: i + (number - 1),
                    showPlace: showPlaces,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDate() {
    final format =
        title == null && number == 1 ? 'd MMMM yyyy' : 'EEEE, d MMMM';
    return Row(
      children: [
        Expanded(
          child: Text(
            DateFormat(format).format(day),
            style: const TextStyle(
              fontSize: 17,
              height: 1.3,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Text(
          'Pulse Pages',
          style: TextStyle(fontFamily: comicFont, fontSize: 19, height: 1.2),
        ),
      ],
    );
  }

  /// Breaks a long title into two lines of about the same length.
  static List<String> _titleLines(String title) {
    if (title.length <= 24) return [title];
    final words = title.split(' ');
    var best = [title];
    for (var i = 1; i < words.length; i++) {
      final lines = [words.take(i).join(' '), words.skip(i).join(' ')];
      if (_longest(lines) < _longest(best)) best = lines;
    }
    return best;
  }

  static int _longest(List<String> lines) =>
      lines.map((line) => line.length).reduce(max);
}

/// How many panels are next to each other in every row.
const _rows = {
  1: [1],
  2: [1, 1],
  3: [2, 1],
  4: [2, 1, 1],
  5: [2, 1, 2],
  6: [2, 2, 2],
};

/// The corners of a panel. The lines between the panels aren't straight.
class _Panel {
  final Offset topLeft;
  final Offset topRight;
  final Offset bottomRight;
  final Offset bottomLeft;

  /// It's the right one of two.
  final bool isRight;
  final bool isWide;

  const _Panel(
    this.topLeft,
    this.topRight,
    this.bottomRight,
    this.bottomLeft, {
    required this.isRight,
    required this.isWide,
  });

  Path get path =>
      Path()..addPolygon([topLeft, topRight, bottomRight, bottomLeft], true);

  Rect get bounds => path.getBounds();

  /// The lowest line that is inside the panel everywhere.
  double get floor => min(bottomLeft.dy, bottomRight.dy);
}

List<_Panel> _panels(int count, {required double top}) {
  const left = 14.0;
  final right = ComicPage.size.width - 14;
  final bottom = ComicPage.size.height - 14;
  const halfGap = 5.5;
  const slope = 9.0;

  final rows = _rows[count]!;
  final heights = [
    for (final (i, row) in rows.indexed)
      // A single panel in the middle is a strip, and one at the end is large.
      row == 2 || count < 3 ? 1.0 : (i == rows.length - 1 ? 1.2 : 0.75),
  ];
  final unit = (bottom - top) / heights.reduce((a, b) => a + b);

  // The heights of the lines between the rows, at the left and right edge.
  final lines = [(top, top)];
  var y = top;
  for (final (i, height) in heights.indexed) {
    y += height * unit;
    final tilt = i.isEven ? slope : -slope;
    lines.add(i == rows.length - 1 ? (bottom, bottom) : (y + tilt, y - tilt));
  }

  final panels = <_Panel>[];
  for (final (i, row) in rows.indexed) {
    final isFirst = i == 0;
    final isLast = i == rows.length - 1;
    double at((double, double) line, double x) =>
        line.$1 + (line.$2 - line.$1) * (x - left) / (right - left);
    Offset up(double x) => Offset(x, at(lines[i], x) + (isFirst ? 0 : halfGap));
    Offset down(double x) =>
        Offset(x, at(lines[i + 1], x) - (isLast ? 0 : halfGap));

    if (row == 1) {
      panels.add(
        _Panel(
          up(left),
          up(right),
          down(right),
          down(left),
          isRight: false,
          isWide: true,
        ),
      );
      continue;
    }
    // The larger one is left, then right.
    final middle = left + (right - left) * (i.isEven ? 0.56 : 0.44);
    final lean = i.isEven ? 12.0 : -12.0;
    panels
      ..add(
        _Panel(
          up(left),
          up(middle + lean - halfGap),
          down(middle - lean - halfGap),
          down(left),
          isRight: false,
          isWide: false,
        ),
      )
      ..add(
        _Panel(
          up(middle + lean + halfGap),
          up(right),
          down(right),
          down(middle - lean + halfGap),
          isRight: true,
          isWide: false,
        ),
      );
  }
  return panels;
}

class _PanelView extends StatelessWidget {
  final _Panel panel;
  final DayEvent event;
  final int index;
  final bool showPlace;

  const _PanelView({
    required this.panel,
    required this.event,
    required this.index,
    required this.showPlace,
  });

  @override
  Widget build(BuildContext context) {
    final bounds = panel.bounds;
    final isLarge = panel.isWide && bounds.height > 150;
    final place = showPlace ? event.placeName?.split(',').first ?? '' : '';
    final hasStamp = isLarge && place.isNotEmpty;
    final textIsRight = panel.isRight || hasStamp;
    final sound = event.sound;
    final pageWidth = ComicPage.size.width;
    // In a strip, the text, the drawing and the sound are next to each other.
    final isStrip = panel.isWide && !isLarge;
    final textWidth =
        isStrip ? 165.0 : (hasStamp ? 290.0 : min(bounds.width - 38, 330.0));
    final text = _PanelText(
      event.description,
      place: hasStamp ? '' : place,
      isLarge: isLarge,
    );
    final textSize = text.measure(textWidth);
    final isCovered = !isStrip && (!panel.isWide || textSize.width > 230);

    return Stack(
      children: [
        Positioned.fill(
          child: ClipPath(
            clipper: _PanelClipper(panel),
            child: Stack(
              children: [
                // The drawing has its own straight border, which is cut off.
                Positioned.fromRect(
                  rect: bounds.inflate(5),
                  child: _buildPicture(
                    bottomSpace: isCovered ? textSize.height + 8 : 0,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(child: CustomPaint(painter: _BorderPainter(panel))),
        Positioned(
          left: panel.isRight ? null : panel.topLeft.dx,
          right: panel.isRight ? pageWidth - panel.topRight.dx : null,
          top: panel.isRight ? panel.topRight.dy : panel.topLeft.dy,
          child: ComicTag(eventTime(event.time)),
        ),
        Positioned(
          left: textIsRight ? null : panel.bottomLeft.dx + 10,
          right: textIsRight ? pageWidth - panel.bottomRight.dx + 10 : null,
          bottom: ComicPage.size.height - panel.floor + 9,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: textWidth),
            child: text,
          ),
        ),
        if (hasStamp)
          Positioned(
            left: panel.bottomLeft.dx + 14,
            bottom: ComicPage.size.height - panel.floor + 14,
            child: Stamp(place),
          ),
        if (sound != null)
          Positioned(
            left: panel.isRight ? panel.topLeft.dx - 6 : null,
            right:
                panel.isRight
                    ? null
                    : pageWidth - panel.topRight.dx + (panel.isWide ? 4 : 12),
            top: max(panel.topLeft.dy, panel.topRight.dy) + 3,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                // Next to the time.
                maxWidth: isLarge ? 250 : (isStrip ? 150 : bounds.width - 92),
              ),
              child: Transform.rotate(
                angle: (panel.isRight ? -7 : 7) * pi / 180,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: StickerText(
                    '$sound!',
                    size: isLarge ? 62 : (panel.isWide ? 48 : 38),
                    color: index % 5 == 1 ? AppColors.yellow : Colors.white,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPicture({required double bottomSpace}) {
    final drawing = ComicPicture(
      pictureFor(event),
      index: index,
      alignment: Alignment(0, bottomSpace > 0 ? 0.6 : -0.1),
      bottomSpace: bottomSpace,
    );
    final url = event.imageUrl;
    if (url == null) return drawing;
    return Image(
      image: comicPhoto(url),
      fit: BoxFit.cover,
      frameBuilder:
          (context, photo, frame, _) => frame == null ? drawing : photo,
      errorBuilder: (context, error, _) => drawing,
    );
  }
}

/// The user's own words in a white box, with the place below.
class _PanelText extends StatelessWidget {
  static const _padding = EdgeInsets.fromLTRB(9, 5, 9, 6);

  final String text;
  final String place;
  final bool isLarge;

  const _PanelText(this.text, {required this.place, required this.isLarge});

  TextSpan get _span {
    final isLong = text.length > 40;
    return TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'Comic Neue',
        fontSize: isLarge ? (isLong ? 18 : 21) : (isLong ? 14.5 : 16),
        height: 1.12,
        fontWeight: FontWeight.w700,
        color: AppColors.ink,
      ),
    );
  }

  Size measure(double maxWidth) {
    final painter = TextPainter(
      text: _span,
      maxLines: 3,
      textDirection: TextDirection.ltr,
      textWidthBasis: TextWidthBasis.longestLine,
    )..layout(maxWidth: maxWidth - _padding.horizontal);
    final size = painter.size;
    painter.dispose();
    return _padding.inflateSize(size) + Offset(0, place.isEmpty ? 0 : 17);
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border.fromBorderSide(inkSide),
      ),
      child: Padding(
        padding: _padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              _span,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textWidthBasis: TextWidthBasis.longestLine,
            ),
            if (place.isNotEmpty)
              Text(
                place,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: AppColors.muted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PanelClipper extends CustomClipper<Path> {
  final _Panel panel;

  const _PanelClipper(this.panel);

  @override
  Path getClip(Size size) => panel.path;

  @override
  bool shouldReclip(_PanelClipper oldClipper) => true;
}

class _BorderPainter extends CustomPainter {
  final _Panel panel;

  const _BorderPainter(this.panel);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    panel.path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = AppColors.ink,
  );

  @override
  bool shouldRepaint(_BorderPainter oldDelegate) => true;
}
