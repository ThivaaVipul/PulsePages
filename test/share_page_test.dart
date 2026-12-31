import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/audio/soundtrack.dart';
import 'package:pulsepages/audio/synth.dart';
import 'package:pulsepages/audio/tune.dart';
import 'package:pulsepages/components/comic_movie.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/comic_panel.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/components/word_bubble.dart';
import 'package:pulsepages/models/comic_moment.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/models/panel_effect.dart';
import 'package:pulsepages/screens/share_page.dart';
import 'package:pulsepages/services/share_service.dart';
import 'package:pulsepages/services/sound_service.dart';
import 'package:pulsepages/theme.dart';

class FakeShareService extends ShareService {
  FakeShareService() : super('test');

  final shared = <Object>[];
  final saved = <Object>[];
  bool canSave = true;
  int videos = 0;
  final frames = <Uint8List>[];
  Int16List? sound;

  @override
  Future<void> sharePages(List<Uint8List> pages) async => shared.addAll(pages);

  @override
  Future<void> savePages(List<Uint8List> pages) async {
    if (!canSave) throw StateError('full');
    saved.addAll(pages);
  }

  @override
  Future<String> makeVideo({
    required int frameCount,
    required Future<Uint8List> Function(int frame) drawFrame,
    required Int16List sound,
  }) async {
    videos++;
    this.sound = sound;
    for (var i = 0; i < frameCount; i += 40) {
      frames.add(await drawFrame(i));
    }
    return 'video$videos.mp4';
  }

  @override
  Future<void> shareVideo(String path) async => shared.add(path);

  @override
  Future<void> saveVideo(String path) async => saved.add(path);
}

class FakeSoundService extends SoundService {
  final mixed = <Soundtrack>[];

  /// Where every sound was started. A null is a stop.
  final played = <double?>[];
  final starts = <double>[];
  SongFile? song;
  bool canRead = true;

  bool get isPlaying => played.isNotEmpty && played.last != null;

  @override
  Future<Int16List> mix(Soundtrack soundtrack) async {
    mixed.add(soundtrack);
    return Int16List((soundtrack.duration * sampleRate).ceil());
  }

  @override
  Future<void> play(Int16List samples, {double start = 0}) async =>
      played.add(start);

  @override
  Future<void> stop() async => played.add(null);

  @override
  Future<SongFile?> pickSong() async => song;

  @override
  Future<Song> readSong(
    SongFile file, {
    required double start,
    required double length,
  }) async {
    if (!canRead) throw StateError('no audio');
    starts.add(start);
    return Song(Int16List(sampleRate));
  }
}

void main() {
  final day = DateTime(2026, 12, 30);

  List<DayEvent> events(int count) => [
    for (var i = 1; i <= count; i++)
      DayEvent(
        id: '$i',
        description: 'Moment $i',
        time: day.add(Duration(hours: 6 + i)),
        placeName: i == 1 ? 'Beach Road, Galle' : null,
        sound: 'Whoosh',
      ),
  ];

  List<ComicMoment> moments(int count) => [
    for (final (i, event) in events(count).indexed) ComicMoment.of(event, i),
  ];

  test('puts up to six moments on a page', () {
    List<int> sizes(int count) => [
      for (final page in comicPages(moments(count))) page.length,
    ];
    expect(sizes(0), isEmpty);
    expect(sizes(6), [6]);
    expect(sizes(7), [4, 3]);
    expect(sizes(13), [5, 4, 4]);
    expect(
      [for (final page in comicPages(moments(13))) ...page.map((m) => m.id)],
      [for (var i = 1; i <= 13; i++) '$i'],
    );
  });

  test('puts what someone says in a bubble', () {
    for (final words in [
      "I don't know",
      'What is this creature 👽',
      "See what I've got",
      'We won!',
    ]) {
      expect(WordShape.of(words), WordShape.speech, reason: words);
    }
    for (final words in [
      'Tea on the balcony',
      'Got in the office',
      'Wifi',
      'It rained all day, so I stayed in and watched a movie',
    ]) {
      expect(WordShape.of(words), WordShape.box, reason: words);
    }
  });

  late FakeShareService service;
  late FakeSoundService sounds;
  setUp(() {
    service = FakeShareService();
    sounds = FakeSoundService();
  });

  Future<void> show(
    WidgetTester tester,
    List<DayEvent> events, {
    String? title = 'A day by the sea',
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        builder: (context, child) => MessageHost(child: child!),
        home: SharePage(
          key: UniqueKey(),
          day: day,
          title: title,
          events: events,
          service: service,
          sounds: sounds,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder onPage(String text) =>
      find.descendant(of: find.byType(ComicPage), matching: find.text(text));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String words) =>
      tap(tester, find.bySemanticsLabel('Change "$words"'));

  /// Making the pictures needs real time.
  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 20)),
      );
    }
  }

  testWidgets('shares every page as a picture of the same size', (
    tester,
  ) async {
    await show(tester, events(7));
    expect(find.byType(ComicPage), findsNWidgets(2));
    await press(tester, 'Share');

    expect(service.shared, hasLength(2));
    for (final page in service.shared) {
      final size = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(page as Uint8List);
        final image = (await codec.getNextFrame()).image;
        return (image.width, image.height);
      });
      expect(size, (1080, 1440));
    }
    expect(service.saved, isEmpty);
  });

  testWidgets('leaves out what is private', (tester) async {
    await show(tester, events(3));
    expect(onPage('A day by the sea'), findsOneWidget);
    expect(onPage('Moment 2'), findsOneWidget);
    expect(find.textContaining('Beach Road'), findsOneWidget);

    await tap(tester, find.text('Title'));
    await tap(tester, find.text('Places'));
    expect(onPage('A day by the sea'), findsNothing);
    expect(onPage('Wednesday'), findsOneWidget);
    expect(find.textContaining('Beach Road'), findsNothing);

    await open(tester, 'Moment 2');
    await tap(tester, find.text('Leave it out'));
    expect(onPage('Moment 2'), findsNothing);
    expect(onPage('Moment 3'), findsOneWidget);

    await tap(tester, find.text('Add "Moment 2"'));
    expect(onPage('Moment 2'), findsOneWidget);
  });

  testWidgets('changes a panel', (tester) async {
    tester.view.physicalSize = const Size(400, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await show(tester, events(3));
    await open(tester, 'Moment 2');
    await tester.enterText(find.widgetWithText(TextField, 'Words'), 'So tired');
    await tap(tester, find.text('Thought'));
    await tap(tester, find.text('Zzz'));
    await tap(tester, find.text('Hearts'));
    await tap(tester, find.bySemanticsLabel('Background 4'));
    await tap(tester, find.text('Done'));

    expect(onPage('Moment 2'), findsNothing);
    expect(onPage('So tired'), findsOneWidget);
    expect(onPage('Zzz!'), findsOneWidget);
    final bubble = tester.widget<WordBubble>(
      find.ancestor(of: onPage('So tired'), matching: find.byType(WordBubble)),
    );
    expect(bubble.shape, WordShape.thought);
    final panel = tester.widget<ComicPanel>(
      find.ancestor(of: onPage('So tired'), matching: find.byType(ComicPanel)),
    );
    expect(panel.moment.effect, PanelEffect.hearts);
    // The new sound was played.
    expect(sounds.isPlaying, isTrue);

    // The change is kept without "Done", and an empty sound is no sound.
    await open(tester, 'So tired');
    await tap(tester, find.text('None').first);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(onPage('Zzz!'), findsNothing);
  });

  testWidgets('puts the panels in another order', (tester) async {
    await show(tester, events(4));
    List<Rect> places() => [
      for (final panel in tester.widgetList<ComicPanel>(
        find.byType(ComicPanel),
      ))
        panel.shape.bounds,
    ];
    final seen = {places().toString()};
    for (var i = 0; i < 5; i++) {
      await tap(tester, find.text('Mix panels'));
      expect(places(), hasLength(4));
      seen.add(places().toString());
    }
    expect(seen, hasLength(6));
  });

  testWidgets("can't share an empty comic", (tester) async {
    await show(tester, events(1));
    await open(tester, 'Moment 1');
    await tap(tester, find.text('Leave it out'));
    expect(find.byType(ComicPage), findsNothing);
    await press(tester, 'Share');
    expect(service.shared, isEmpty);

    await tap(tester, find.text('Video'));
    expect(find.byType(ComicMovieFrame), findsNothing);
  });

  testWidgets('tells if saving worked', (tester) async {
    await show(tester, events(2));
    await press(tester, 'Save to gallery');
    expect(service.saved, hasLength(1));
    expect(find.text('Saved to your gallery'), findsOneWidget);

    service.canSave = false;
    await press(tester, 'Save to gallery');
    expect(find.text("Couldn't save it. Try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  group('video', () {
    Future<void> showVideo(WidgetTester tester, {int count = 1}) async {
      await show(tester, events(count));
      await tester.tap(find.text('Video'));
      await tester.pump();
    }

    testWidgets('is made with sound, and only once', (tester) async {
      await showVideo(tester);
      await press(tester, 'Share');
      expect(service.shared, ['video1.mp4']);
      for (final frame in service.frames) {
        expect(
          frame,
          hasLength(ShareService.videoWidth * ShareService.videoHeight * 4),
        );
      }
      // The pictures aren't all the same.
      expect(
        service.frames.map((f) => Object.hashAll(f)).toSet().length,
        greaterThan(2),
      );
      expect(service.sound!.length, greaterThan(5 * sampleRate));

      await press(tester, 'Save to gallery');
      expect(service.saved, ['video1.mp4']);
      expect(service.videos, 1);

      // A changed comic needs a new video.
      await tester.ensureVisible(find.text('Title'));
      await tester.pump();
      await tester.tap(find.text('Title'));
      await tester.pump();
      await press(tester, 'Share');
      expect(service.shared.last, 'video2.mp4');
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('can be paused', (tester) async {
      await showVideo(tester);
      double time() =>
          tester.widget<ComicMovieFrame>(find.byType(ComicMovieFrame)).time;
      await tester.pump(const Duration(seconds: 1));
      expect(time(), closeTo(1, 0.1));
      await tester.tap(find.byType(ComicMovieFrame));
      await tester.pump(const Duration(seconds: 1));
      expect(time(), closeTo(1, 0.1));
      await tester.tap(find.byType(ComicMovieFrame));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(time(), closeTo(2, 0.1));
    });

    testWidgets('is played again with its sound', (tester) async {
      await showVideo(tester);
      expect(sounds.mixed.single.tune, Tune.happy);
      expect(sounds.played.last, 0);
      final duration = sounds.mixed.single.duration;
      await tester.pump(Duration(milliseconds: (duration * 1000).round() + 50));
      await tester.pump();
      expect(sounds.played.where((start) => start == 0), hasLength(2));
      // It wasn't mixed again.
      expect(sounds.mixed, hasLength(1));

      await tester.tap(find.bySemanticsLabel('Sound off'));
      await tester.pump();
      expect(sounds.isPlaying, isFalse);
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.bySemanticsLabel('Sound on'));
      await tester.pump();
      expect(sounds.played.last, closeTo(1, 0.2));

      await tester.tap(find.text('Picture'));
      await tester.pumpAndSettle();
      expect(sounds.isPlaying, isFalse);
    });

    Future<void> choose(WidgetTester tester, String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pump();
      await tester.tap(find.text(label));
      await tester.pump();
      await tester.pump();
    }

    testWidgets('can have other music', (tester) async {
      await showVideo(tester);
      await choose(tester, 'Beat');
      expect(sounds.mixed.last.tune, Tune.beat);
      await choose(tester, 'None');
      expect(sounds.mixed.last.tune, isNull);
      expect(sounds.mixed.last.cues, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
      expect(sounds.isPlaying, isFalse);
    });

    testWidgets('can have a song from the phone', (tester) async {
      await showVideo(tester);
      // Going back without a song keeps the music.
      await choose(tester, 'From my phone');
      expect(find.text('From my phone'), findsOneWidget);

      sounds.song = const SongFile(uri: 'a', name: 'Our song', duration: 200);
      await choose(tester, 'From my phone');
      expect(find.text('Our song'), findsOneWidget);
      expect(sounds.mixed.last.song, isNotNull);
      expect(find.text('Starts at 0:00'), findsOneWidget);

      await tester.ensureVisible(find.byType(Slider));
      await tester.pump();
      await tester.tapAt(tester.getCenter(find.byType(Slider)));
      await tester.pump();
      await tester.pump();
      expect(find.text('Starts at 1:35'), findsOneWidget);
      expect(sounds.starts, [0, 95]);

      sounds.canRead = false;
      await choose(tester, 'Our song');
      expect(find.textContaining("Couldn't open this song"), findsOneWidget);
      expect(find.text('Our song'), findsOneWidget);

      await choose(tester, 'Chill');
      expect(sounds.mixed.last.song, isNull);
      expect(sounds.mixed.last.tune, Tune.chill);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('is stopped when the user goes back', (tester) async {
      await showVideo(tester);
      await tester.tap(find.text('Share'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(
          () => Future.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(service.shared, isEmpty);
    });
  });

  testWidgets('fits small screens with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    // An overflow fails the test.
    for (final count in [1, 2, 3, 4, 5, 6, 8]) {
      await show(tester, events(count));
    }
    await open(tester, 'Moment 2');
    await tester.pumpWidget(const SizedBox());
    await show(tester, events(1), title: null);
    await tester.tap(find.text('Video'));
    await tester.pump(const Duration(seconds: 1));
  });
}
