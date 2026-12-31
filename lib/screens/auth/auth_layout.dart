import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/opening_scene.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/theme.dart';

/// Some pictures and a title, with a form below them.
class AuthLayout extends StatelessWidget {
  final String title;

  /// Shown instead of the form while it's being sent.
  final String? progress;
  final List<Widget> children;

  const AuthLayout({
    super.key,
    required this.title,
    this.progress,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Desk(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child:
              progress != null
                  ? OpeningScene(text: progress!)
                  : Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                      child: Column(
                        children: [
                          const _Pictures(),
                          // Lies on top of the pictures.
                          Transform.translate(
                            offset: const Offset(0, -22),
                            child: Transform.rotate(
                              angle: -0.05,
                              child: FittedBox(
                                child: StickerText(title, size: 60),
                              ),
                            ),
                          ),
                          PrintCard(
                            padding: const EdgeInsets.fromLTRB(18, 20, 18, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 12,
                              children: children,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
        ),
      ),
    );
  }
}

/// A few moments of a day.
class _Pictures extends StatelessWidget {
  const _Pictures();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            for (final (index, name) in ['tea', 'stars', 'sea'].indexed)
              Transform.translate(
                offset: Offset(0, index == 1 ? -10 : 0),
                child: SizedBox(
                  width: 112,
                  child: PrintCard(
                    tilt: const [-7.0, 2.0, 8.0][index],
                    padding: const EdgeInsets.fromLTRB(7, 7, 7, 18),
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: ComicPicture(name, index: index),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool isPassword;
  final TextInputType? keyboardType;

  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    this.isPassword = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: isPassword,
      keyboardType: keyboardType,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(labelText: label),
    );
  }
}

/// The main button of the form.
class AuthButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const AuthButton({super.key, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
      child: Text(label),
    );
  }
}

class GoogleButton extends StatelessWidget {
  final VoidCallback onPressed;

  const GoogleButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        backgroundColor: AppColors.paper,
      ),
      icon: Image.asset('assets/google_icon.png', height: 22),
      label: const Text('Continue with Google'),
    );
  }
}
