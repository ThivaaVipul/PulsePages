import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/theme.dart';

/// A piece of white paper on the table, like an instant photo.
class PrintCard extends StatelessWidget {
  /// In degrees.
  final double tilt;
  final bool hasTape;
  final EdgeInsets padding;
  final Widget child;

  const PrintCard({
    super.key,
    this.tilt = 0,
    this.hasTape = false,
    this.padding = const EdgeInsets.all(9),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: tilt * pi / 180,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.paper,
              boxShadow: [
                BoxShadow(
                  color: Color(0x66000000),
                  offset: Offset(0, 5),
                  blurRadius: 9,
                  spreadRadius: -1,
                ),
              ],
            ),
            child: Padding(padding: padding, child: child),
          ),
          if (hasTape)
            Positioned(
              top: -12,
              child: Stuck(
                child: Transform.rotate(
                  angle: -tilt * 1.6 * pi / 180,
                  child: const ColoredBox(
                    color: Color(0xE0FFD84D),
                    child: SizedBox(width: 74, height: 22),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The small yellow box of a comic that says when or where.
class ComicTag extends StatelessWidget {
  final String text;
  final double size;

  const ComicTag(this.text, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.yellow,
        border: Border.fromBorderSide(inkSide),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: size * 0.55,
          vertical: size * 0.22,
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: size,
            height: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
