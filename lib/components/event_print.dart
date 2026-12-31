import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pulsepages/components/comic_picture.dart';
import 'package:pulsepages/components/landing.dart';
import 'package:pulsepages/components/print_card.dart';
import 'package:pulsepages/components/stamp.dart';
import 'package:pulsepages/components/sticker_text.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/pictures.dart';
import 'package:pulsepages/theme.dart';

/// The user's photo of an event, or a drawing.
class EventPicture extends StatelessWidget {
  final DayEvent event;
  final int index;
  final Alignment alignment;

  const EventPicture({
    super.key,
    required this.event,
    required this.index,
    this.alignment = Alignment.center,
  });

  @override
  Widget build(BuildContext context) {
    final drawing = ComicPicture(
      pictureFor(event),
      index: index,
      alignment: alignment,
    );
    final imageUrl = event.imageUrl;
    if (imageUrl == null) return drawing;
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      placeholder: (context, url) => drawing,
      errorWidget: (context, url, error) => drawing,
    );
  }
}

/// One event on the Today screen. The newest one is large.
class EventPrint extends StatelessWidget {
  final DayEvent event;
  final int index;
  final bool isLarge;

  /// The AI is thinking about the caption and the sound.
  final bool isWriting;
  final VoidCallback onOpen;
  final VoidCallback onRetry;

  const EventPrint({
    super.key,
    required this.event,
    required this.index,
    required this.isLarge,
    required this.isWriting,
    required this.onOpen,
    required this.onRetry,
  });

  /// Like "7:40 am". The font has no narrow space, which DateFormat uses.
  String get _time => DateFormat(
    'h:mm a',
  ).format(event.time).toLowerCase().replaceAll('\u202f', ' ');

  @override
  Widget build(BuildContext context) {
    final isLeft = index.isEven;
    final place = event.placeName ?? '';

    return PrintCard(
      tilt: isLarge ? -2 : (isLeft ? -3 : 3),
      hasTape: isLarge,
      padding: EdgeInsets.zero,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  9,
                  9,
                  9,
                  // Room for the stamp.
                  isLarge && place.isNotEmpty ? 22 : 11,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AspectRatio(
                      aspectRatio: isLarge ? 1.5 : 1.2,
                      child: EventPicture(
                        event: event,
                        index: index,
                        alignment:
                            isLarge
                                ? const Alignment(-0.45, 0.8)
                                : const Alignment(0, 0.9),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildText(hasStamp: isLarge && place.isNotEmpty),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: isLarge ? 16 : -6,
            left: isLarge || isLeft ? -8 : null,
            right: isLarge || isLeft ? null : -8,
            child: IgnorePointer(child: ComicTag(_time)),
          ),
          _buildSound(isLeft: isLeft),
          if (isLarge && place.isNotEmpty)
            Positioned(
              right: -14,
              bottom: -14,
              child: IgnorePointer(child: Stuck(child: Stamp(place))),
            ),
        ],
      ),
    );
  }

  Widget _buildText({required bool hasStamp}) {
    final caption = event.caption;
    const small = TextStyle(fontSize: 16, height: 1.25, color: AppColors.muted);

    return Padding(
      padding: EdgeInsets.only(left: 3, right: hasStamp ? 74 : 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            event.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isLarge ? 23 : 17,
              height: 1.15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (caption == null && !isWriting)
            // The AI wasn't available.
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              child: const Text(
                'Try the AI again',
                style: TextStyle(decoration: TextDecoration.underline),
              ),
            )
          else if (isLarge && caption != null && caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: small,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSound({required bool isLeft}) {
    final sound = event.sound;
    final text = sound != null ? '$sound!' : (isWriting ? '...' : null);

    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder:
              (context, card) => Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: isLarge ? 4 : 12,
                    left: isLarge || isLeft ? null : -14,
                    right: isLarge ? -18 : (isLeft ? -12 : null),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: card.maxWidth * (isLarge ? 0.66 : 0.74),
                      ),
                      // The word pops up when the AI has found it.
                      child: Stuck(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 450),
                          switchInCurve: Curves.elasticOut,
                          switchOutCurve: const Threshold(0.99),
                          transitionBuilder:
                              (child, animation) => ScaleTransition(
                                scale: animation,
                                child: child,
                              ),
                          child:
                              text == null
                                  ? const SizedBox.shrink()
                                  : Transform.rotate(
                                    key: ValueKey(text),
                                    angle:
                                        (isLarge || isLeft ? 9 : -9) * pi / 180,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Semantics(
                                        label:
                                            sound == null ? 'Thinking' : null,
                                        child: StickerText(
                                          text,
                                          size: isLarge ? 52 : 34,
                                          color:
                                              index % 5 == 1
                                                  ? AppColors.yellow
                                                  : Colors.white,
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
        ),
      ),
    );
  }
}
