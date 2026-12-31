import 'dart:convert';

import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/journal_text.dart';
import 'package:pulsepages/utils/journal_utils.dart';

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

  test('keeps the events of a paragraph when the text is edited', () {
    final delta = markEvents(
      [
        {'insert': 'A day'},
        {
          'insert': '\n',
          'attributes': {'header': 1},
        },
        {'insert': 'I had tea.\n'},
        {'insert': 'Then toys.\n'},
        {'insert': 'The end.\n'},
      ],
      [
        ['a'],
        ['b', 'c'],
        [],
      ],
    );
    List<(String, String)> parts(Document document) => [
      for (final part in journalParts(
        splitJournal(jsonEncode(document.toDelta().toJson())).text,
      ))
        (part.events.join(), part.text.toPlainText()),
    ];

    final document = openJournal(jsonEncode(delta));
    expect(parts(document), [
      ('a', 'I had tea.\n'),
      ('bc', 'Then toys.\nThe end.\n'),
    ]);

    // New words, and a paragraph split in two.
    int at(String text) => document.toPlainText().indexOf(text);
    document.insert(at('tea'), 'sweet ');
    document.insert(at('toys'), '\n');
    document.format(at('toys'), 4, Attribute.bold);
    expect(parts(document), [
      ('a', 'I had sweet tea.\n'),
      ('bc', 'Then \ntoys.\nThe end.\n'),
    ]);

    // A list, and a paragraph that is deleted.
    document.format(at('toys'), 1, Attribute.ul);
    document.delete(at('I had'), 'I had sweet tea.\n'.length);
    expect(parts(document).last.$1, 'bc');
    expect(parts(document), hasLength(1));
  });
}
