import 'dart:math';

import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/sticker_text.dart';

/// A single card, for a screen with nothing else to show.
class DeskNote extends StatelessWidget {
  final String picture;
  final int background;
  final String sound;
  final String title;
  final String? text;
  final Widget? action;

  const DeskNote({
    super.key,
    required this.picture,
    this.background = 0,
    required this.sound,
    required this.title,
    this.text,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 300),
          child: Landing(
            child: PrintCard(
              tilt: -2,
              hasTape: true,
              padding: const EdgeInsets.fromLTRB(11, 11, 11, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      AspectRatio(
                        aspectRatio: 1.35,
                        child: ComicPicture(
                          picture,
                          index: background,
                          alignment: const Alignment(-0.3, 0.8),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: -18,
                        child: Stuck(
                          child: Transform.rotate(
                            angle: 9 * pi / 180,
                            child: StickerText(
                              sound,
                              size: 42,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 23,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (text != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        text!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 17, height: 1.25),
                      ),
                    ),
                  if (action != null) ...[const SizedBox(height: 12), action!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
