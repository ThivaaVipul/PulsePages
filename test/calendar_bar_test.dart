import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/calendar_bar.dart';
import 'package:pulsepages/theme.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    required DateTime selected,
    required DateTime lastDay,
    ValueChanged<DateTime>? onSelected,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalendarBar(
            selectedDate: selected,
            lastDay: lastDay,
            onSelected: onSelected ?? (_) {},
            hasJournal: (date) => date.day == 28,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// The numbers of the highlighted days.
  List<String?> highlighted(WidgetTester tester) => [
    for (final text in tester.widgetList<Text>(find.byType(Text)))
      if (text.style?.color == AppColors.ink &&
          int.tryParse(text.data!) != null)
        text.data,
  ];

  testWidgets('highlights only the selected day', (tester) async {
    // 30 November and 30 December are both in this row.
    final lastDay = DateTime(2026, 12, 30);
    await show(tester, selected: DateTime(2026, 12, 30, 9), lastDay: lastDay);
    expect(highlighted(tester), ['30']);

    await show(tester, selected: DateTime(2026, 10, 12), lastDay: lastDay);
    expect(highlighted(tester), isEmpty);
  });

  testWidgets('scrolls to the selected day of another month', (tester) async {
    final december = DateTime(2026, 12, 5);
    await show(tester, selected: december, lastDay: DateTime(2026, 12, 30));
    await show(
      tester,
      selected: DateTime(2026, 11, 5),
      lastDay: DateTime(2026, 11, 30),
    );
    expect(highlighted(tester), ['5']);
    expect(find.text('5').hitTestable(), findsOneWidget);
  });

  testWidgets('marks the days with a journal', (tester) async {
    final lastDay = DateTime(2026, 12, 30);
    await show(tester, selected: lastDay, lastDay: lastDay);
    expect(
      find.bySemanticsLabel('Monday, 28 December, has a journal'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Tuesday, 29 December'), findsOneWidget);
  });

  testWidgets('reports the tapped day', (tester) async {
    DateTime? tapped;
    await show(
      tester,
      selected: DateTime(2026, 12, 30),
      lastDay: DateTime(2026, 12, 30),
      onSelected: (date) => tapped = date,
    );
    await tester.tap(find.text('28'));
    expect(tapped, DateTime(2026, 12, 28));
  });
}
