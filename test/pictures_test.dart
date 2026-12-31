import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/pictures.dart';

void main() {
  String pick(String description, {String? picture, int hour = 12}) =>
      pictureFor(
        DayEvent(
          id: '1',
          description: description,
          time: DateTime(2026, 12, 30, hour),
          picture: picture,
        ),
      );

  test('every drawing exists', () {
    for (final name in pictures.keys) {
      expect(File(pictureAsset(name)).existsSync(), isTrue, reason: name);
    }
  });

  test('uses the drawing the AI picked', () {
    expect(pick('Walk', picture: 'sea'), 'sea');
  });

  test('finds one in the text when there is none from the AI', () {
    expect(pick('Bus was late again'), 'bus');
    expect(pick('Walk', picture: 'dinosaur'), 'walk');
    // Not every word that has "tea" in it.
    expect(pick('Met the team'), 'sun');
  });

  test('falls back to the time of day', () {
    expect(pick('வணக்கம்', hour: 6), 'morning');
    expect(pick('வணக்கம்', hour: 18), 'sunset');
    expect(pick('வணக்கம்', hour: 2), 'night');
  });
}
