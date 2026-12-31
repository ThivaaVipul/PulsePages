import 'package:flutter/material.dart';

/// Shows the page of a tab. When another tab is opened, the old page is pushed
/// off the table, and the things on the new one land with their own Landing.
class TabSwitcher extends StatefulWidget {
  final int index;

  static const sweepTime = Duration(milliseconds: 220);

  /// The page of the tab.
  final Widget child;

  const TabSwitcher({super.key, required this.index, required this.child});

  @override
  State<TabSwitcher> createState() => _TabSwitcherState();
}

class _TabSwitcherState extends State<TabSwitcher> {
  bool _wentRight = true;

  /// Goes up with each switch, so that going back and forth quickly doesn't mix
  /// up the old page and the new one of the same tab.
  int _number = 0;

  @override
  void didUpdateWidget(TabSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index != oldWidget.index) {
      _wentRight = widget.index > oldWidget.index;
      _number++;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 1),
      reverseDuration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : TabSwitcher.sweepTime,
      // A new function each time, or the old page wouldn't notice that it has
      // to go.
      transitionBuilder: (page, animation) => _buildPage(page, animation),
      layoutBuilder:
          (page, oldPages) => Stack(
            fit: StackFit.expand,
            children: [if (page != null) page, ...oldPages],
          ),
      child: KeyedSubtree(key: ValueKey(_number), child: widget.child),
    );
  }

  Widget _buildPage(Widget page, Animation<double> animation) {
    final isOpen = page.key == ValueKey(_number);
    final position = Tween(
      begin: Offset(_wentRight ? -1 : 1, 0),
      end: Offset.zero,
    ).chain(CurveTween(curve: Curves.easeOut));

    // The same widgets for both, so the old page keeps what it shows.
    return SlideTransition(
      position:
          isOpen
              ? const AlwaysStoppedAnimation(Offset.zero)
              : animation.drive(position),
      child: IgnorePointer(ignoring: !isOpen, child: page),
    );
  }
}
