import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pulsepages/theme.dart';

/// A page of a notebook with lines and rings, which scrolls when it's long.
class Notebook extends StatelessWidget {
  /// The height of a line of text, before the user's text size.
  static const lineHeight = 32.0;

  final List<Widget> children;

  /// Stays at the bottom of the page.
  final Widget footer;

  const Notebook({super.key, required this.children, required this.footer});

  /// The distance between the lines, with the user's text size.
  static double lineOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(18) / 18 * lineHeight;

  @override
  Widget build(BuildContext context) {
    final line = lineOf(context);

    return CustomPaint(
      foregroundPainter: const _RingsPainter(),
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Material(
          color: AppColors.paper,
          borderRadius: BorderRadius.circular(6),
          clipBehavior: Clip.antiAlias,
          elevation: 5,
          child: LayoutBuilder(
            builder: (context, page) {
              // With large text on a small screen, the footer would cover the
              // page.
              final isShort = page.maxHeight < line * 9;
              return Column(
                children: [
                  const SizedBox(height: 18),
                  Expanded(child: _buildPage(line, footer: isShort)),
                  if (!isShort) footer,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPage(double line, {required bool footer}) => LayoutBuilder(
    builder:
        (context, page) => SingleChildScrollView(
          child: Column(
            children: [
              ConstrainedBox(
                // The lines go on to the end of the page.
                constraints: BoxConstraints(minHeight: page.maxHeight),
                child: CustomPaint(
                  painter: _LinesPainter(line),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final child in children)
                        _WholeLines(line: line, child: child),
                    ],
                  ),
                ),
              ),
              if (footer) this.footer,
            ],
          ),
        ),
  );
}

class _LinesPainter extends CustomPainter {
  final double line;

  const _LinesPainter(this.line);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.rule;
    for (var y = line - 4; y < size.height; y += line) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_LinesPainter oldDelegate) => oldDelegate.line != line;
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final count = (size.width - 20) ~/ 22;
    final space = size.width / count;
    for (var i = 0; i < count; i++) {
      final x = space * (i + 0.5);
      canvas
        ..drawCircle(Offset(x, 23), 4, Paint()..color = AppColors.desk)
        ..drawPath(
          Path()
            ..moveTo(x, 23)
            ..cubicTo(x - 9, 2, x + 7, 0, x + 2, 23),
          Paint()
            ..color = AppColors.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter oldDelegate) => false;
}

/// Makes its child as tall as a whole number of lines, so that the text after
/// it stays on the lines.
class _WholeLines extends SingleChildRenderObjectWidget {
  final double line;

  const _WholeLines({required this.line, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderWholeLines(line);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderWholeLines renderObject,
  ) => renderObject.line = line;
}

class _RenderWholeLines extends RenderProxyBox {
  _RenderWholeLines(this._line);

  double _line;
  set line(double value) {
    if (value == _line) return;
    _line = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    child!.layout(constraints.loosen(), parentUsesSize: true);
    // A tiny rounding error is not another line.
    final lines = (child!.size.height / _line - 0.01).ceil();
    size = constraints.constrain(Size(constraints.maxWidth, lines * _line));
  }
}
