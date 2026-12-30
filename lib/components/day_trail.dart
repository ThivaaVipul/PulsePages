import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pulsepages/theme.dart';

/// Places the events of a day along a shooting star, like the ones in the logo.
///
/// The first child is the start of the day at the top, the last one is the
/// newest at the bottom left. The trail always starts and ends in the same
/// places, so it gets steeper as the day fills up.
class DayTrail extends MultiChildRenderObjectWidget {
  /// Shows a dotted trail that waits for the first event.
  final bool isEmpty;

  const DayTrail({super.key, this.isEmpty = false, required super.children});

  @override
  RenderDayTrail createRenderObject(BuildContext context) =>
      RenderDayTrail(isEmpty: isEmpty);

  @override
  void updateRenderObject(BuildContext context, RenderDayTrail renderObject) {
    renderObject.isEmpty = isEmpty;
  }
}

class _TrailParentData extends ContainerBoxParentData<RenderBox> {}

class RenderDayTrail extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TrailParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TrailParentData> {
  RenderDayTrail({required bool isEmpty}) : _isEmpty = isEmpty;

  /// Where the newest star is.
  static const _left = 42.0;

  /// How far the trail moves to the right for each pixel up, on a short day.
  static const _slope = 0.443;
  static const _spaceAbove = 60.0;
  static const _spaceBetween = 24.0;
  static const _spaceRight = 20.0;

  bool _isEmpty;
  set isEmpty(bool value) {
    if (value == _isEmpty) return;
    _isEmpty = value;
    markNeedsLayout();
  }

  /// The middle of each star, from the start of the day to the newest event.
  List<Offset> get stars => List.unmodifiable(_stars);
  List<Offset> _stars = const [];

  /// From the top of an event to the middle of its star.
  double get _starTop => _isEmpty ? 15 : 11;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TrailParentData) {
      child.parentData = _TrailParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final events = getChildrenAsList();
    if (events.isEmpty) {
      _stars = const [];
      size = constraints.constrain(Size(width, 0));
      return;
    }
    final last = events.length - 1;
    final maxSpread = min(126.0, width * 0.32);
    double eventLeft(int i, double starX) => starX + (i == last ? 36 : 27);

    // How far right a star is depends on its height on the screen. That depends
    // on how the text above it wraps, which depends on how far right it is. So
    // start with an estimate and correct it.
    var xs = [
      for (var i = 0; i <= last; i++)
        _left + (last == 0 ? 0 : maxSpread * (last - i) / last),
    ];
    var ys = <double>[];
    var height = 0.0;
    for (var pass = 0; pass < 3; pass++) {
      ys = [];
      height = _spaceAbove;
      for (var i = 0; i <= last; i++) {
        final eventWidth = width - eventLeft(i, xs[i]) - _spaceRight;
        events[i].layout(
          BoxConstraints.tightFor(width: max(0, eventWidth)),
          parentUsesSize: true,
        );
        ys.add(height + _starTop);
        height += events[i].size.height + _spaceBetween;
      }
      final length = ys.last - ys.first;
      final spread = min(maxSpread, length * _slope);
      xs = [
        for (final y in ys)
          _left + (length == 0 ? 0 : spread * (ys.last - y) / length),
      ];
    }

    size = constraints.constrain(Size(width, height));
    // Keep a short day at the bottom, close to where the user types.
    final down = size.height - height;
    _stars = [for (var i = 0; i <= last; i++) Offset(xs[i], ys[i] + down)];
    for (var i = 0; i <= last; i++) {
      (events[i].parentData! as _TrailParentData).offset = Offset(
        eventLeft(i, xs[i]),
        _stars[i].dy - _starTop,
      );
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_stars.isNotEmpty) {
      final canvas = context.canvas;
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      _paintTrail(canvas);
      canvas.restore();
    }
    defaultPaint(context, offset);
  }

  void _paintTrail(Canvas canvas) {
    final first = _stars.first;
    final newest = _stars.last;
    final slope =
        _stars.length == 1
            ? _slope
            : (first.dx - newest.dx) / (newest.dy - first.dy);

    // The tail goes on above the first star, as far as there's room.
    final tailHeight = [
      first.dy - 8,
      400.0,
      (size.width - 24 - first.dx) / slope,
    ].reduce(min);
    final tailEnd = first + Offset(slope * tailHeight, -tailHeight);

    if (_isEmpty) {
      _paintDashes(canvas, newest, tailEnd, AppColors.muted, (_) => (1, 14, 3));
      final star = _starPath(newest, 1.3);
      canvas.drawPath(star, Paint()..color = AppColors.charcoal);
      canvas.drawPath(
        star,
        Paint()
          ..color = AppColors.cream
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2.5,
      );
      return;
    }

    // Solid behind the newest star, then dashes that get shorter and thinner.
    if (_stars.length > 1) {
      final previous = _stars[_stars.length - 2];
      // Ends just before the star, so no bit of a dash sticks out below it.
      final up = first - newest;
      _paintDashes(
        canvas,
        previous,
        previous == first ? first : first - up / up.distance * 14,
        AppColors.cream,
        (_) => (42, 15, 4),
      );
      canvas.drawLine(newest, previous, _line(AppColors.cream, 5));
    }
    _paintDashes(
      canvas,
      first,
      tailEnd,
      AppColors.cream,
      (left) => (max(1, 40 * left), 13, 2 + 2 * left),
    );

    for (var i = 0; i < _stars.length; i++) {
      final isNewest = i == _stars.length - 1;
      final star = _starPath(
        _stars[i],
        isNewest ? 1.3 : 0.62 + 0.2 * i / _stars.length,
      );
      // A gap between the star and the trail.
      canvas.drawPath(
        star,
        Paint()
          ..color = AppColors.charcoal
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 6,
      );
      canvas.drawPath(star, Paint()..color = AppColors.cream);
    }
  }

  static Paint _line(Color color, double width) =>
      Paint()
        ..color = color
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width;

  /// Draws dashes from [start] to [end]. [dash] gets how much of the line is
  /// left (1 to 0) and returns the dash, the gap and the line width.
  static void _paintDashes(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    (double, double, double) Function(double left) dash,
  ) {
    final length = (end - start).distance;
    if (length == 0) return;
    final direction = (end - start) / length;
    var position = 0.0;
    while (position < length) {
      final (dashLength, gap, width) = dash(1 - position / length);
      final dashEnd = min(position + dashLength, length);
      canvas.drawLine(
        start + direction * position,
        start + direction * dashEnd,
        _line(color, width),
      );
      position = dashEnd + gap;
    }
  }

  static Path _starPath(Offset center, double scale) {
    const points = [
      Offset(0, -15),
      Offset(4.4, -5),
      Offset(15, -4.2),
      Offset(7, 3),
      Offset(9.4, 13.4),
      Offset(0, 7.8),
      Offset(-9.4, 13.4),
      Offset(-7, 3),
      Offset(-15, -4.2),
      Offset(-4.4, -5),
    ];
    return Path()
      ..addPolygon([for (final p in points) center + p * scale], true);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
