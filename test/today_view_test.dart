import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/day_trail.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/screens/today_view.dart';
import 'package:pulsepages/theme.dart';

DayEvent event(
  int hour,
  String description, {
  String? caption = 'A short caption that needs about two lines.',
  String? placeName,
}) => DayEvent(
  id: '$hour',
  description: description,
  time: DateTime(2026, 12, 30, hour, 5),
  caption: caption,
  placeName: placeName,
);

final busyDay = [
  event(7, 'Tea on the balcony'),
  event(9, 'The bus was late', caption: 'Late.'),
  event(12, 'Lunch with friends', placeName: 'Beach Road, Galle'),
  event(15, 'Fixed the login bug that kept coming back all week'),
  event(17, 'Walk on the beach', caption: ''),
  event(20, 'Call with my sister', caption: null),
];

void main() {
  setUpAll(() async {
    final manrope = FontLoader('Manrope')
      ..addFont(rootBundle.load('assets/fonts/Manrope.ttf'));
    await manrope.load();
  });

  Future<void> show(
    WidgetTester tester,
    List<DayEvent>? events, {
    Set<String> writingCaptions = const {},
    ValueChanged<DayEvent>? onOpen,
    ValueChanged<DayEvent>? onRetryCaption,
    bool hasError = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: nightTheme,
      home: Scaffold(
        body: TodayView(
          day: DateTime(2026, 12, 30),
          events: events,
          hasError: hasError,
          writingCaptions: writingCaptions,
          onAdd: (_) async => true,
          onOpen: onOpen ?? (_) {},
          onRetryCaption: onRetryCaption ?? (_) {},
          onWriteJournal: () {},
        ),
      ),
    ),
  );

  void useScreen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  List<Offset> stars(WidgetTester tester) =>
      tester.renderObject<RenderDayTrail>(find.byType(DayTrail)).stars;

  testWidgets('puts the stars on one straight line, newest at the bottom', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 700));

    for (var count = 2; count <= busyDay.length; count++) {
      await show(tester, busyDay.take(count).toList());
      final line = stars(tester);
      expect(line, hasLength(count));
      expect(line.last.dx, 42);

      final slope = (line.first - line.last).dx / (line.first - line.last).dy;
      for (final (i, star) in line.indexed) {
        final onLine = line.last.dx + slope * (star.dy - line.last.dy);
        expect(star.dx, moreOrLessEquals(onLine, epsilon: 0.01));
        if (i > 0) expect(star.dy, greaterThan(line[i - 1].dy));
      }
    }
  });

  testWidgets('fits small screens with large text', (tester) async {
    useScreen(tester, const Size(320, 568));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    // An overflow fails the test.
    await show(tester, busyDay);
    await show(tester, const []);
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(find.text('Add place'), findsOneWidget);
  });

  testWidgets('opens at the newest event', (tester) async {
    useScreen(tester, const Size(390, 700));
    await show(tester, busyDay);
    expect(find.text('Call with my sister').hitTestable(), findsOneWidget);
    expect(find.text('Tea on the balcony').hitTestable(), findsNothing);
  });

  testWidgets('invites to add the first event on an empty day', (tester) async {
    await show(tester, const []);
    expect(find.text('Nothing saved yet today'), findsOneWidget);
    expect(find.text('Write my journal'), findsNothing);

    await show(tester, busyDay);
    expect(find.text('Nothing saved yet today'), findsNothing);
    expect(find.text('Write my journal'), findsOneWidget);
  });

  testWidgets("doesn't call a day empty before it has loaded", (tester) async {
    await show(tester, null);
    expect(find.text('Nothing saved yet today'), findsNothing);
    await show(tester, null, hasError: true);
    expect(find.textContaining("Couldn't load your day"), findsOneWidget);
  });

  testWidgets('offers to try a missing caption again', (tester) async {
    DayEvent? opened;
    DayEvent? retried;
    final events = [event(20, 'Call with my sister', caption: null)];

    await show(tester, events, writingCaptions: {'20'});
    expect(find.text('Writing a caption…'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);

    await show(
      tester,
      events,
      onOpen: (event) => opened = event,
      onRetryCaption: (event) => retried = event,
    );
    await tester.tap(find.text('Try again'));
    expect(retried, events.single);
    expect(opened, isNull);

    await tester.tap(find.text('Call with my sister'));
    expect(opened, events.single);
  });

  testWidgets('leaves out a caption the user removed', (tester) async {
    await show(tester, [event(17, 'Walk on the beach', caption: '')]);
    expect(find.text("Caption didn't load."), findsNothing);
  });
}
