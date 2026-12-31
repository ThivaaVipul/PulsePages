import 'package:flutter/painting.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/panel_effect.dart';
import 'package:pulsepages/models/pictures.dart';

/// Sounds to pick from, for when the AI's one doesn't fit.
const comicSounds = [
  'Boom',
  'Pow',
  'Zap',
  'Whoosh',
  'Click',
  'Yum',
  'Haha',
  'Yay',
  'Sigh',
  'Zzz',
  'Honk',
  'Plop',
  'Ding',
  'Squeak',
];

/// How the words of a panel look.
enum WordShape {
  box('Box', EdgeInsets.fromLTRB(9, 5, 9, 6)),
  speech('Speech', EdgeInsets.fromLTRB(15, 8, 15, 9)),
  thought('Thought', EdgeInsets.fromLTRB(17, 11, 17, 12));

  final String label;
  final EdgeInsets padding;

  const WordShape(this.label, this.padding);

  /// Someone says "I don't know", but "Lunch at the beach" is for a box. Long
  /// texts are too, because a bubble needs more room.
  static WordShape of(String text) =>
      text.length <= 45 &&
              RegExp(
                r"[?!]\s*\S?$|\bI\b|^(what|why|how|who|see|look|let's|oh|wow)\b",
                caseSensitive: false,
              ).hasMatch(text)
          ? speech
          : box;
}

/// An event in the comic. Changing it doesn't change the event.
class ComicMoment {
  final String id;
  final DateTime time;
  final String? photoUrl;
  final String? place;
  final String words;
  final WordShape shape;

  /// Empty for a moment without a sound.
  final String sound;

  /// A name in [pictures].
  final String picture;

  /// See ComicBackground.
  final int color;

  /// The photo looks like a drawing.
  final bool isDrawn;
  final PanelEffect effect;

  const ComicMoment({
    required this.id,
    required this.time,
    this.photoUrl,
    this.place,
    required this.words,
    required this.shape,
    this.sound = '',
    required this.picture,
    this.color = 0,
    this.isDrawn = true,
    this.effect = PanelEffect.none,
  });

  factory ComicMoment.of(DayEvent event, int index) {
    final picture = pictureFor(event);
    final place = event.placeName?.split(',').first.trim() ?? '';
    return ComicMoment(
      id: event.id,
      time: event.time,
      photoUrl: event.imageUrl,
      place: place.isEmpty ? null : place,
      words: event.description,
      shape: WordShape.of(event.description),
      sound: event.sound ?? '',
      picture: picture,
      color: index,
      // A photo shows the real weather.
      effect:
          event.imageUrl == null ? PanelEffect.of(picture) : PanelEffect.none,
    );
  }

  ComicMoment copyWith({
    String? words,
    WordShape? shape,
    String? sound,
    String? picture,
    int? color,
    bool? isDrawn,
    PanelEffect? effect,
  }) => ComicMoment(
    id: id,
    time: time,
    photoUrl: photoUrl,
    place: place,
    words: words ?? this.words,
    shape: shape ?? this.shape,
    sound: sound ?? this.sound,
    picture: picture ?? this.picture,
    color: color ?? this.color,
    isDrawn: isDrawn ?? this.isDrawn,
    effect: effect ?? this.effect,
  );
}
