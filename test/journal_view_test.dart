import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/models/day_event.dart';
import 'package:pulsepages/screens/journal_view.dart';
import 'package:pulsepages/theme.dart';

void main() {
  final today = DateTime(2026, 12, 30, 21);
  final event = DayEvent(id: '1', description: 'Walk', time: today);
  const content =
      r'[{"insert": "A day by the sea"}, {"insert": "\n", "attributes": {"header": 1}}, {"insert": "It was good.\n"}]';

  late List<String> taps;
  setUp(() => taps = []);

  Future<void> show(
    WidgetTester tester,
    JournalDay? journal, {
    DateTime? day,
    bool hasError = false,
    bool isWriting = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: appTheme,
      localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
      home: Scaffold(
        body: JournalView(
          today: today,
          day: day ?? today,
          lastDay: today,
          journal: journal,
          hasError: hasError,
          isWriting: isWriting,
          onSelectDay: (day) => taps.add('day ${day.day}'),
          onSelectMonth: (month) => taps.add('month $month'),
          hasJournal: (_) => false,
          onReload: () => taps.add('reload'),
          onWrite: () => taps.add('write'),
          onWriteAgain: () => taps.add('write again'),
          onEdit: () => taps.add('edit'),
          onDelete: () => taps.add('delete'),
          onShare: () => taps.add('share'),
        ),
      ),
    ),
  );

  testWidgets('shows the journal and what can be done with it', (tester) async {
    await show(tester, JournalDay(content: content, events: [event]));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('It was good.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('A day by the sea'), findsOneWidget);

    await tester.tap(find.text('Share'));
    await tester.tap(find.text('Edit'));
    for (final action in ['Write again', 'Delete']) {
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }
    expect(taps, ['share', 'edit', 'write again', 'delete']);
  });

  testWidgets("can't share a journal without events", (tester) async {
    await show(tester, const JournalDay(content: content));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Share'), findsNothing);
  });

  testWidgets('offers to write only when there are events', (tester) async {
    await show(tester, JournalDay(events: [event]));
    await tester.pumpAndSettle();
    expect(find.text('1 event saved'), findsOneWidget);
    await tester.tap(find.text('Write journal'));
    expect(taps, ['write']);

    await show(tester, const JournalDay());
    expect(find.text('Add something on Today first.'), findsOneWidget);
    expect(find.text('Write journal'), findsNothing);

    await show(tester, const JournalDay(), day: DateTime(2026, 12, 28));
    expect(find.text('Nothing saved'), findsOneWidget);
    expect(find.text('Add something on Today first.'), findsNothing);
  });

  testWidgets("doesn't offer to write when the journal didn't load", (
    tester,
  ) async {
    await show(tester, null);
    expect(find.text('Write journal'), findsNothing);

    await show(tester, null, hasError: true);
    await tester.pumpAndSettle();
    expect(find.text('Write journal'), findsNothing);
    await tester.tap(find.text('Try again'));
    expect(taps, ['reload']);
  });

  testWidgets("can't be changed while it's being written", (tester) async {
    await show(tester, const JournalDay(content: content), isWriting: true);
    expect(find.bySemanticsLabel('Writing your journal'), findsOneWidget);
    expect(find.text('Edit'), findsNothing);
    expect(find.byTooltip('More'), findsNothing);
  });

  testWidgets('picks another day or month', (tester) async {
    await show(tester, const JournalDay());
    await tester.tap(find.text('28'));
    await tester.tap(find.byTooltip('Choose a month'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('November 2026').last);
    await tester.pumpAndSettle();
    expect(taps, ['day 28', 'month 11']);
  });

  testWidgets('fits small screens with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    // An overflow fails the test.
    await show(tester, JournalDay(content: content, events: [event]));
    await show(tester, JournalDay(events: [event]));
    await show(tester, null, hasError: true);
    await show(tester, JournalDay(events: [event]), isWriting: true);
    await tester.pump(const Duration(seconds: 7));
  });
}
