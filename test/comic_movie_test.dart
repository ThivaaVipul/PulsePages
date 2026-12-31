import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/comic_movie.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/comic_panel.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/models/movie_sound.dart';
import 'package:pulsepages/theme.dart';

void main() {
  ComicMovie movie(int count, {String words = 'Moment'}) => ComicMovie(
    day: DateTime(2026, 12, 30),
    title: 'A day by the sea',
    moments: [
      for (var i = 1; i <= count; i++)
        ComicMoment(
          id: '$i',
          time: DateTime(2026, 12, 30, 8, i),
          words: '$words $i',
          shape: WordShape.box,
          sound: 'Whoosh',
          picture: 'sea',
        ),
    ],
  );

  test('is short enough for a status, whatever the day was like', () {
    expect(movie(1).duration, inInclusiveRange(5, 9));
    expect(movie(6).duration, inInclusiveRange(15, 22));
    for (final long in [movie(40), movie(20, words: 'A long text ' * 6)]) {
      expect(long.duration, lessThanOrEqualTo(ComicMovie.maxDuration + 0.01));
    }
  });

  test('has all its sounds before the end', () {
    for (final count in [1, 6, 7, 40]) {
      final film = movie(count);
      for (final cue in film.cues) {
        expect(cue.time, inInclusiveRange(0, film.duration));
      }
    }
  });

  test('mixes the sounds at their time', () {
    final sound = mixMovieSound(const [
      MovieCue(0.5, MovieSound.boom),
      MovieCue(0.95, MovieSound.pop),
    ], 1);
    int loudest(double from, double to) => sound
        .sublist(
          (from * movieSampleRate).round(),
          (to * movieSampleRate).round(),
        )
        .map((sample) => sample.abs())
        .reduce(max);

    expect(sound, hasLength(movieSampleRate));
    expect(loudest(0, 0.5), 0);
    expect(loudest(0.5, 0.6), greaterThan(8000));
    expect(loudest(0.95, 1), greaterThan(3000));
  });

  testWidgets('shows the title, every moment and then the page', (
    tester,
  ) async {
    tester.view.physicalSize = ComicMovieFrame.size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final film = movie(2);

    Future<void> show(double time) => tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Material(child: ComicMovieFrame(movie: film, time: time)),
      ),
    );

    await show(1);
    expect(find.text('Wednesday, 30 December'), findsOneWidget);
    expect(find.byType(ComicPanel), findsNothing);

    final flips = [
      for (final cue in film.cues)
        if (cue.sound == MovieSound.flip) cue.time,
    ];
    for (final (i, start) in flips.take(2).indexed) {
      await show(start + 1.8);
      expect(find.byType(ComicPanel), findsOneWidget);
      expect(find.text('Moment ${i + 1}'), findsOneWidget);
    }

    // The last moment is still moving away.
    await show(flips.last + 0.1);
    expect(find.text('Moment 2'), findsOneWidget);
    expect(find.byType(ComicPage), findsOneWidget);

    await show(film.duration);
    expect(find.byType(ComicPanel), findsNWidgets(2));
  });
}
