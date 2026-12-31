import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:pulsepages/components/comic_panel.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/theme.dart';

/// Splits the moments of a day into pages with up to six panels each.
List<List<ComicMoment>> comicPages(List<ComicMoment> moments) {
  final count = (moments.length / 6).ceil();
  final pages = <List<ComicMoment>>[];
  var start = 0;
  for (var i = 0; i < count; i++) {
    // Seven moments are four and three, not six and one.
    final end = start + ((moments.length - start) / (count - i)).ceil();
    pages.add(moments.sublist(start, end));
    start = end;
  }
  return pages;
}

/// Breaks a long title into two lines of about the same length.
List<String> titleLines(String title, {int longest = 30}) {
  if (title.length <= longest) return [title];
  int length(List<String> lines) =>
      lines.map((line) => line.length).reduce(max);
  final words = title.split(' ');
  var best = [title];
  for (var i = 1; i < words.length; i++) {
    final lines = [words.take(i).join(' '), words.skip(i).join(' ')];
    if (length(lines) < length(best)) best = lines;
  }
  return best;
}

/// A day as a page of a comic book, for sharing. It always has the same size,
/// so it looks the same from every phone.
class ComicPage extends StatelessWidget {
  static const size = Size(450, 600);

  final DateTime day;

  /// The title of the journal. Without one, the page shows the weekday.
  final String? title;

  /// From one to six, see [comicPages].
  final List<ComicMoment> moments;

  /// Starts at 1. Only the first page has the title.
  final int number;
  final bool showPlaces;

  /// Every number is another order of the panels.
  final int layout;
  final ValueChanged<ComicMoment>? onTap;

  /// How far a panel has landed on the page in a video, from 0 to 1.
  final double Function(int index)? landing;

  const ComicPage({
    super.key,
    required this.day,
    required this.title,
    required this.moments,
    this.number = 1,
    this.showPlaces = true,
    this.layout = 0,
    this.onTap,
    this.landing,
  });

  @override
  Widget build(BuildContext context) {
    final lines = titleLines(title ?? DateFormat('EEEE').format(day));
    final titleSize = _titleSize(lines);
    final titleHeight =
        number > 1
            ? 0.0
            : lines.length * titleSize * 1.05 + titleSize * 0.2 + 16;
    final panels = _panels(moments.length, layout, top: titleHeight + 33);

    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: ColoredBox(
          color: AppColors.paper,
          child: Stack(
            children: [
              if (number == 1) _buildTitle(lines, titleSize, titleHeight),
              Positioned(
                left: 15,
                right: 15,
                top: titleHeight + 6,
                child: _buildDate(),
              ),
              for (final (i, panel) in panels.indexed)
                Positioned.fill(child: _buildPanel(i, panel)),
              if (onTap case final onTap?)
                for (final (i, panel) in panels.indexed)
                  Positioned.fromRect(
                    rect: panel.inside,
                    child: Semantics(
                      button: true,
                      label: 'Change "${moments[i].words}"',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(moments[i]),
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanel(int index, PanelShape shape) {
    final panel = ComicPanel(
      shape: shape,
      moment: moments[index],
      showPlace: showPlaces,
    );
    final landing = this.landing?.call(index) ?? 1;
    if (landing == 1) return ExcludeSemantics(child: panel);
    if (landing == 0) return const SizedBox();
    return Transform.scale(
      scale: 1 + (1 - landing) * 0.5,
      origin: shape.bounds.center - size.center(Offset.zero),
      child: Opacity(opacity: min(1, landing * 2), child: panel),
    );
  }

  /// The colorful top of a comic book. The title is as wide as the page.
  Widget _buildTitle(List<String> lines, double titleSize, double height) {
    return Positioned(
      left: 0,
      top: 0,
      right: 0,
      height: height,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.ink, width: 4)),
        ),
        child: ClipRect(
          child: CustomPaint(
            painter: ComicBackground(titleColor(day)),
            child: Center(
              child: FittedBox(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final line in lines)
                      // The outlines of two lines are over each other.
                      Align(
                        heightFactor: 0.86,
                        widthFactor: 1,
                        child: StickerText(
                          line,
                          size: titleSize,
                          isCutOut: false,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One of the calm backgrounds, so that the yellow title can be read.
  static int titleColor(DateTime day) => const [2, 0, 3][day.day % 3];

  static double _titleSize(List<String> lines) {
    var width = 0.0;
    for (final line in lines) {
      final painter = TextPainter(
        text: TextSpan(
          text: line,
          style: const TextStyle(fontFamily: comicFont, fontSize: 100),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      width = max(width, painter.width);
      painter.dispose();
    }
    return (100 * (size.width - 44) / width).clamp(
      20,
      lines.length == 1 ? 68 : 50,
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
}

/// How many panels are next to each other in every row.
const _layouts = {
  1: [
    [1],
  ],
  2: [
    [1, 1],
  ],
  3: [
    [2, 1],
    [1, 2],
    [1, 1, 1],
  ],
  4: [
    [2, 1, 1],
    [1, 2, 1],
    [2, 2],
  ],
  5: [
    [2, 1, 2],
    [1, 2, 2],
    [2, 2, 1],
  ],
  6: [
    [2, 2, 2],
  ],
};

List<PanelShape> _panels(int count, int layout, {required double top}) {
  const left = 14.0;
  final right = ComicPage.size.width - 14;
  final bottom = ComicPage.size.height - 14;
  const halfGap = 5.5;

  final layouts = _layouts[count]!;
  final rows = layouts[layout % layouts.length];
  // After all of them, the lines lean to the other side.
  final isMirrored = (layout ~/ layouts.length).isOdd;
  final slope = isMirrored ? -9.0 : 9.0;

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

  final panels = <PanelShape>[];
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
        PanelShape(
          up(left),
          up(right),
          down(right),
          down(left),
          kind: heights[i] * unit > 158 ? PanelKind.large : PanelKind.strip,
        ),
      );
      continue;
    }
    // The larger one is left, then right.
    final isLeftLarger = i.isEven != isMirrored;
    final middle = left + (right - left) * (isLeftLarger ? 0.55 : 0.45);
    final lean = isLeftLarger ? 12.0 : -12.0;
    panels
      ..add(
        PanelShape(
          up(left),
          up(middle + lean - halfGap),
          down(middle - lean - halfGap),
          down(left),
          kind: PanelKind.small,
        ),
      )
      ..add(
        PanelShape(
          up(middle + lean + halfGap),
          up(right),
          down(right),
          down(middle - lean + halfGap),
          kind: PanelKind.small,
          isRight: true,
        ),
      );
  }
  return panels;
}
