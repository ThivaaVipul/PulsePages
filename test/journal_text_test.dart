import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/journal_text.dart';

void main() {
  test('takes the title out of a journal', () {
    final (:title, :text) = splitJournal(
      r'[{"insert": "A day by the sea 🌊\n", "attributes": {"header": 1}}, {"insert": "It was "}, {"insert": "good", "attributes": {"bold": true}}, {"insert": ".\n"}]',
    );
    expect(title, 'A day by the sea');
    expect(text.toPlainText(), 'It was good.\n');
  });

  test('keeps a journal without a title whole', () {
    for (final content in [
      r'[{"insert": "It was good.\n"}]',
      r'[{"insert": "• Tea\n", "attributes": {"list": "bullet"}}]',
      r'[{"insert": "\n"}]',
    ]) {
      expect(splitJournal(content).title, isNull);
    }
    expect(
      splitJournal(r'[{"insert": "It was good.\n"}]').text.toPlainText(),
      'It was good.\n',
    );
  });

  test('can be only a title', () {
    final (:title, :text) = splitJournal(
      r'[{"insert": "Tea"}, {"insert": "\n", "attributes": {"header": 1}}]',
    );
    expect(title, 'Tea');
    expect(text.toPlainText().trim(), isEmpty);
  });
}
