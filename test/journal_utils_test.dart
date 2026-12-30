import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_test/flutter_test.dart';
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
