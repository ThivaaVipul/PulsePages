import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/audio/sound_effect.dart';
import 'package:pulsepages/audio/tune.dart';
import 'package:pulsepages/components/comic_movie.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/comic_panel.dart';
import 'package:pulsepages/components/panel_effect_painter.dart';
import 'package:pulsepages/components/scene_change.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/models/panel_effect.dart';
import 'package:pulsepages/theme.dart';

void main() {
  ComicMovie movie(int count, {String words = 'Moment', double? tempo}) =>
      ComicMovie(
        tempo: tempo,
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

  /// When the scenes change.
  List<double> changes(ComicMovie film) {
    final sounds = [for (final change in SceneChange.values) change.sound];
    return [
      for (final cue in film.cues)
        if (sounds.contains(cue.effect)) cue.time,
    ];
  }

  test('changes the scenes on the beat of the music', () {
    for (final tune in Tune.values) {
      final times = changes(movie(6, tempo: tune.tempo));
      expect(times, hasLength(7));
      for (final time in times) {
        final beats = time * tune.tempo / 60;
        expect(beats, closeTo(beats.round(), 0.001));
      }
    }
  });

  test('has another sound for every change', () {
    final film = movie(6);
    expect({
      for (var scene = 1; scene <= 5; scene++) film.changeTo(scene),
    }, SceneChange.values.toSet());
    expect(film.cues.map((cue) => cue.effect), contains(SoundEffect.whoosh));
  });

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

  testWidgets('draws every change and effect', (tester) async {
    for (final change in SceneChange.values) {
      for (final progress in [0.0, 0.3, 0.7, 1.0]) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: ChangingScenes(
              change: change,
              progress: progress,
              last: const Text('last'),
              next: const Text('next'),
            ),
          ),
        );
        expect(find.text('last'), findsOneWidget);
        expect(find.text('next'), findsOneWidget);
      }
    }
    for (final effect in PanelEffect.values) {
      for (final time in [0.0, 1.3, 9.0]) {
        await tester.pumpWidget(
          CustomPaint(painter: PanelEffectPainter(effect, time)),
        );
        expect(tester.takeException(), isNull);
      }
    }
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

    final flips = changes(film);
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
