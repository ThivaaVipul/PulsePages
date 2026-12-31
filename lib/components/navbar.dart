import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// The tabs at the bottom, like the dividers of a folder.
class Navbar extends StatelessWidget {
  static const _tabs = [
    ('Today', AppColors.blue),
    ('Journal', AppColors.yellow),
    ('Profile', AppColors.pink),
  ];

  final int currentIndex;
  final ValueChanged<int> onTap;

  const Navbar({super.key, required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final below = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (index, (label, color)) in _tabs.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Semantics(
                  selected: index == currentIndex,
                  button: true,
                  child: CustomPaint(
                    painter: _TabPainter(
                      index == currentIndex ? AppColors.paper : color,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        onTap: () => onTap(index),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                        child: Padding(
                          // The open one is taller.
                          padding: EdgeInsets.only(
                            top: index == currentIndex ? 20 : 14,
                            bottom: 14 + below,
                          ),
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A tab without a line at the bottom.
class _TabPainter extends CustomPainter {
  final Color color;

  const _TabPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path =
        Path()
          ..moveTo(1, size.height)
          ..lineTo(1, 12)
          ..quadraticBezierTo(1, 1, 12, 1)
          ..lineTo(size.width - 12, 1)
          ..quadraticBezierTo(size.width - 1, 1, size.width - 1, 12)
          ..lineTo(size.width - 1, size.height);
    canvas
      ..drawPath(path, Paint()..color = color)
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = inkSide.width,
      );
  }

  @override
  bool shouldRepaint(_TabPainter oldDelegate) => oldDelegate.color != color;
}
