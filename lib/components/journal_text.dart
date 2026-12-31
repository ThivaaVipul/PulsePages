import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:pulsepages/components/notebook.dart';
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// Opens a saved journal, with colors that can be read on paper.
quill.Document openJournal(String content) =>
    quill.Document.fromJson(readableOnPaper(jsonDecode(content)));

/// Takes the title out of a journal, to show it in big letters. It's null when
/// the journal doesn't start with one.
({String? title, quill.Document text}) splitJournal(String content) {
  final document = openJournal(content);
  final first = document.root.children.first;
  final title =
      first is quill.Line && first.style.containsKey(quill.Attribute.header.key)
          // Emojis can't have an outline.
          ? first
              .toPlainText()
              .replaceAll(
                RegExp(
                  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{FE0F}\u{200D}]',
                  unicode: true,
                ),
                '',
              )
              .trim()
          : '';
  if (title.isEmpty) return (title: null, text: document);

  final rest = document.toDelta().slice(first.length);
  return (
    title: title,
    text: rest.isEmpty ? quill.Document() : quill.Document.fromDelta(rest),
  );
}

/// The text of a journal, for reading.
class JournalText extends StatefulWidget {
  final quill.Document document;

  const JournalText({super.key, required this.document});

  @override
  State<JournalText> createState() => _JournalTextState();
}

class _JournalTextState extends State<JournalText> {
  late quill.QuillController _controller = _open();

  quill.QuillController _open() => quill.QuillController(
    document: widget.document,
    selection: const TextSelection.collapsed(offset: 0),
    readOnly: true,
  );

  @override
  void didUpdateWidget(JournalText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document) {
      _controller.dispose();
      _controller = _open();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return quill.QuillEditor.basic(
      key: ObjectKey(_controller),
      controller: _controller,
      config: quill.QuillEditorConfig(
        scrollable: false,
        showCursor: false,
        customStyles: journalStyles,
      ),
    );
  }
}

/// The text styles for reading and editing a journal. Every line is as high as
/// a line of the notebook.
final journalStyles = quill.DefaultStyles(
  h1: _block(26, isTitle: true),
  h2: _block(22, isTitle: true),
  h3: _block(20, isTitle: true),
  paragraph: _block(18),
  lists: quill.DefaultListBlockStyle(
    _text(18),
    quill.HorizontalSpacing.zero,
    quill.VerticalSpacing.zero,
    quill.VerticalSpacing.zero,
    null,
    null,
  ),
  leading: _block(18),
  link: const TextStyle(
    color: AppColors.ink,
    decoration: TextDecoration.underline,
  ),
);

TextStyle _text(double size, {bool isTitle = false}) => TextStyle(
  fontFamily: 'Comic Neue',
  fontSize: size,
  height: Notebook.lineHeight / size,
  fontWeight: isTitle ? FontWeight.w700 : FontWeight.w400,
  color: AppColors.ink,
  decoration: TextDecoration.none,
);

quill.DefaultTextBlockStyle _block(double size, {bool isTitle = false}) =>
    quill.DefaultTextBlockStyle(
      _text(size, isTitle: isTitle),
      quill.HorizontalSpacing.zero,
      quill.VerticalSpacing.zero,
      quill.VerticalSpacing.zero,
      null,
    );
