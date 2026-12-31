import 'package:flutter/material.dart';
import 'package:pulsepages/components/day_trail.dart';
import 'package:pulsepages/theme.dart';

/// A [DayTrail] that fills the space it gets, and scrolls when it's longer.
class TrailView extends StatelessWidget {
  final bool isEmpty;
  final List<Widget> children;

  const TrailView({super.key, this.isEmpty = false, required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder:
          (context, constraints) => SingleChildScrollView(
            // Opens at the newest event, at the bottom.
            reverse: true,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: DayTrail(isEmpty: isEmpty, children: children),
            ),
          ),
    );
  }
}

/// Text next to a star, for a screen with nothing else to show.
class TrailMessage extends StatelessWidget {
  final String title;
  final String text;
  final Widget? action;

  const TrailMessage({
    super.key,
    required this.title,
    required this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 22,
            height: 30 / 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            height: 1.5,
            color: AppColors.softCream,
          ),
        ),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    );
  }
}
