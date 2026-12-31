import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/event_print.dart';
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
  Future<void> show(
    WidgetTester tester,
    List<DayEvent>? events, {
    Set<String> writingCaptions = const {},
    ValueChanged<DayEvent>? onOpen,
    ValueChanged<DayEvent>? onRetryCaption,
    bool hasError = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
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

  testWidgets('shows the newest event largest, below the others', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 2000));

    for (var count = 1; count <= busyDay.length; count++) {
      await show(tester, busyDay.take(count).toList());
      await tester.pumpAndSettle();
      final prints = [
        for (final event in busyDay.take(count))
          tester.getRect(find.byKey(ValueKey(event.id))),
      ];
      expect(find.byType(EventPrint), findsNWidgets(count));
      for (final other in prints.take(count - 1)) {
        expect(prints.last.width, greaterThan(other.width));
        expect(prints.last.top, greaterThan(other.bottom));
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
    expect(find.text('Nothing here yet'), findsOneWidget);
    expect(find.text('Write journal'), findsNothing);

    await show(tester, busyDay);
    expect(find.text('Nothing here yet'), findsNothing);
    expect(find.text('Write journal'), findsOneWidget);
  });

  testWidgets("doesn't call a day empty before it has loaded", (tester) async {
    await show(tester, null);
    expect(find.text('Nothing here yet'), findsNothing);
    await show(tester, null, hasError: true);
    expect(find.textContaining("Couldn't load your day"), findsOneWidget);
  });

  testWidgets('lands only a new event when the day is already there', (
    tester,
  ) async {
    useScreen(tester, const Size(390, 2000));
    Rect textOf(DayEvent event) => tester.getRect(find.text(event.description));

    await show(tester, busyDay.take(3).toList());
    await tester.pump();
    final falling = textOf(busyDay.first);
    await tester.pumpAndSettle();
    expect(textOf(busyDay.first).height, lessThan(falling.height));

    await show(tester, busyDay.take(4).toList());
    await tester.pump();
    final places = [for (final event in busyDay.take(4)) textOf(event)];
    await tester.pumpAndSettle();
    for (final (index, event) in busyDay.take(3).indexed) {
      expect(textOf(event), places[index]);
    }
    expect(textOf(busyDay[3]), isNot(places[3]));
  });

  testWidgets('offers to ask the AI again', (tester) async {
    DayEvent? opened;
    DayEvent? retried;
    final events = [event(20, 'Call with my sister', caption: null)];

    await show(tester, events, writingCaptions: {'20'});
    expect(find.text('...'), findsOneWidget);
    expect(find.text('Try the AI again'), findsNothing);

    await show(
      tester,
      events,
      onOpen: (event) => opened = event,
      onRetryCaption: (event) => retried = event,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try the AI again'));
    expect(retried, events.single);
    expect(opened, isNull);

    await tester.tap(find.text('Call with my sister'));
    expect(opened, events.single);
  });

  testWidgets('leaves out a caption the user removed', (tester) async {
    await show(tester, [event(17, 'Walk on the beach', caption: '')]);
    expect(find.text('Try the AI again'), findsNothing);
  });

  testWidgets('shows the sound only when the event has one', (tester) async {
    await show(tester, [
      DayEvent(
        id: '1',
        description: 'Tea',
        time: DateTime(2026, 12, 30, 7),
        caption: 'Warm.',
        sound: 'Slurp',
      ),
      event(9, 'An event from an older version'),
    ]);
    expect(find.text('Slurp!'), findsOneWidget);
    expect(find.textContaining('!'), findsOneWidget);
  });
}
