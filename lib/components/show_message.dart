import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pulsepages/theme.dart';

/// Shows a short message at the top of the screen, in place of the last one.
///
/// It's not a snack bar, because that would cover the line for adding events
/// and the buttons at the bottom.
void showMessage(BuildContext context, String message) =>
    MessageHost._of(context)._show(message);

/// Removes the message, if there is one.
void hideMessage(BuildContext context) => MessageHost._of(context)._hide();

/// The place where messages appear, above all pages.
class MessageHost extends StatefulWidget {
  final Widget child;

  const MessageHost({super.key, required this.child});

  static _MessageHostState _of(BuildContext context) =>
      context.findAncestorStateOfType<_MessageHostState>()!;

  @override
  State<MessageHost> createState() => _MessageHostState();
}

class _MessageHostState extends State<MessageHost> {
  String? _message;
  Timer? _timer;

  void _show(String message) {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 4), _hide);
    setState(() => _message = message);
  }

  void _hide() {
    _timer?.cancel();
    if (mounted) setState(() => _message = null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final message = _message;

    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              switchInCurve: Curves.easeOutBack,
              transitionBuilder:
                  (child, animation) => SlideTransition(
                    position: Tween(
                      begin: const Offset(0, -2),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
              child:
                  message == null
                      ? const SizedBox.shrink()
                      : _Message(
                        key: ValueKey(message),
                        message: message,
                        onTap: _hide,
                      ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Like the box in a comic where the narrator talks.
class _Message extends StatelessWidget {
  final String message;
  final VoidCallback onTap;

  const _Message({super.key, required this.message, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 12),
      child: Transform.rotate(
        angle: -0.012,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [BoxShadow(color: AppColors.ink, offset: Offset(4, 4))],
          ),
          child: Material(
            // Not yellow, because the title below it is.
            color: AppColors.blue,
            shape: const RoundedRectangleBorder(side: inkSide),
            child: InkWell(
              onTap: onTap,
              child: Semantics(
                liveRegion: true,
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 56),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
