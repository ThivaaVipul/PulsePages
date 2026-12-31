import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/comic_page.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/screens/share_page.dart';
import 'package:pulsepages/theme.dart';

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

  test('puts up to six events on a page', () {
    List<int> sizes(int count) => [
      for (final page in comicPages(events(count))) page.length,
    ];
    expect(sizes(0), isEmpty);
    expect(sizes(6), [6]);
    expect(sizes(7), [4, 3]);
    expect(sizes(13), [5, 4, 4]);
    expect(
      [for (final page in comicPages(events(13))) ...page.map((e) => e.id)],
      [for (var i = 1; i <= 13; i++) '$i'],
    );
  });

  late List<Uint8List> shared;
  late List<Uint8List> saved;

  Future<void> show(
    WidgetTester tester,
    List<DayEvent> events, {
    String? title = 'A day by the sea',
    bool canSave = true,
  }) async {
    shared = [];
    saved = [];
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        builder: (context, child) => MessageHost(child: child!),
        home: SharePage(
          day: day,
          title: title,
          events: events,
          onShare: (pages) async => shared = pages,
          onSave: (pages) async {
            if (!canSave) throw StateError('full');
            saved = pages;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder onPage(String text) =>
      find.descendant(of: find.byType(ComicPage), matching: find.text(text));

  Future<void> choose(WidgetTester tester, String label) async {
    final choice = find.widgetWithText(CheckboxListTile, label);
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
  }

  /// Making the pictures needs real time.
  Future<void> press(WidgetTester tester, String label) async {
    await tester.tap(find.text(label));
    for (var i = 0; i < 20; i++) {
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

    expect(shared, hasLength(2));
    for (final page in shared) {
      final size = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(page);
        final image = (await codec.getNextFrame()).image;
        return (image.width, image.height);
      });
      expect(size, (1080, 1440));
    }
    expect(saved, isEmpty);
  });

  testWidgets('leaves out what is private', (tester) async {
    await show(tester, events(3));
    expect(onPage('A day by the sea'), findsOneWidget);
    expect(onPage('Beach Road'), findsOneWidget);
    expect(onPage('Moment 2'), findsOneWidget);

    await choose(tester, 'Title');
    await choose(tester, 'Places');
    await choose(tester, 'Moment 2');
    expect(onPage('A day by the sea'), findsNothing);
    expect(onPage('Wednesday'), findsOneWidget);
    expect(onPage('Beach Road'), findsNothing);
    expect(onPage('Moment 2'), findsNothing);
    expect(onPage('Moment 3'), findsOneWidget);
  });

  testWidgets("can't share an empty page", (tester) async {
    await show(tester, events(1));
    await choose(tester, 'Moment 1');
    expect(find.byType(ComicPage), findsNothing);
    await press(tester, 'Share');
    expect(shared, isEmpty);
  });

  testWidgets('tells if saving worked', (tester) async {
    await show(tester, events(2));
    await press(tester, 'Save to gallery');
    expect(saved, hasLength(1));
    expect(find.text('Saved to your gallery'), findsOneWidget);

    await show(tester, events(2), canSave: false);
    await press(tester, 'Save to gallery');
    expect(find.text("Couldn't save it. Try again."), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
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
    await show(tester, events(1), title: null);
  });
}
