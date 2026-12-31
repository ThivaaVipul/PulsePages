import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'dart:convert';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

void main() {
  group('parseJournalDelta', () {
    test('reads the array and adds the final newline', () {
      final delta = parseJournalDelta(
        'Here you go:\n```json\n[{"insert": "My day 😊", "attributes": {"bold": true}}]\n```',
      );
      expect(delta.single['insert'], 'My day 😊\n');
      expect(quill.Document.fromJson(delta).toPlainText(), 'My day 😊\n');
    });

    test('rejects responses without a usable journal', () {
      final badResponses = [
        null,
        '',
        'Sorry, I cannot do that.',
        '[]',
        '[{"insert": "\\n"}]',
        '[{"text": "wrong key"}]',
        '["just text"]',
        // Cut off by the token limit.
        '[{"insert": "Title\\n"}, {"insert": "Today I went [out] and',
      ];
      for (final response in badResponses) {
        expect(
          () => parseJournalDelta(response),
          throwsFormatException,
          reason: '$response',
        );
      }
    });
  });

  test('leaves out the colors the AI picks', () {
    final delta = parseJournalDelta(
      r'[{"insert": "Title\n", "attributes": {"header": 1, "color": "#000000"}},'
      r'{"insert": "Text\n", "attributes": {"background": "#ffffff"}}]',
    );
    expect(delta, [
      {
        'insert': 'Title\n',
        'attributes': {'header': 1},
      },
      {'insert': 'Text\n'},
    ]);
  });

  test('makes the colors of older journals readable', () {
    Object? colorOf(String color) {
      final [op] = readableOnPaper([
        {
          'insert': 'Text',
          'attributes': {'bold': true, 'color': color, 'background': '#ffffff'},
        },
      ]);
      expect(op['attributes']['bold'], isTrue);
      expect(op['attributes'], isNot(contains('background')));
      return op['attributes']['color'];
    }

    double contrast(Object? color) {
      final rgb = int.parse('$color'.substring(1), radix: 16);
      final text = Color(0xFF000000 | rgb).computeLuminance();
      return (AppColors.paper.computeLuminance() + 0.05) / (text + 0.05);
    }

    for (final color in ['#007bff', '#28a745', '#FFFFEB3B']) {
      expect(contrast(colorOf(color)), greaterThanOrEqualTo(4.4));
    }
    expect(colorOf('#880000'), '#880000');
    expect(colorOf('#000000'), isNull);
    expect(colorOf('black'), isNull);
    expect(
      readableOnPaper([
        {'insert': 'Text\n'},
      ]),
      [
        {'insert': 'Text\n'},
      ],
    );
  });

  test('removes the second bullet in lists', () {
    const json =
        r'[{"insert": "• Ate crab\n", "attributes": {"list": "bullet"}}]';
    for (final delta in [
      parseJournalDelta(json),
      readableOnPaper(jsonDecode(json)),
    ]) {
      expect(delta.single['insert'], 'Ate crab\n');
    }
  });

  test('lists the last twelve months', () {
    final months = lastTwelveMonths(DateTime(2026, 2, 28));
    expect(months, hasLength(12));
    expect(months.first, DateTime(2026, 2));
    expect(months.last, DateTime(2025, 3));
  });

  group('dateForMonth', () {
    test('keeps the day inside shorter months', () {
      final now = DateTime(2026, 12, 31);
      expect(dateForMonth(now, 2, now), DateTime(2026, 2, 28));
      expect(dateForMonth(now, 4, now), DateTime(2026, 4, 30));
    });

    test('uses last year for months that have not happened yet', () {
      final now = DateTime(2027, 1, 5);
      expect(dateForMonth(now, 12, now), DateTime(2026, 12, 5));
    });

    test('never returns a future day', () {
      final now = DateTime(2027, 1, 5);
      expect(dateForMonth(DateTime(2026, 12, 20), 1, now), now);
    });
  });

  group('calendar days', () {
    final now = DateTime(2026, 12, 30, 23, 59);

    test('end today in the current month', () {
      expect(lastCalendarDay(now, now), DateTime(2026, 12, 30));
    });

    test('cover all of an earlier month', () {
      final lastDay = lastCalendarDay(DateTime(2026, 10, 12), now);
      final days = calendarDays(lastDay);
      expect(days.first, DateTime(2026, 10, 31));
      expect(days.last, DateTime(2026, 10, 1));
    });
  });
}
