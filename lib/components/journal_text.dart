import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:pulsepages/theme.dart';
import 'package:pulsepages/utils/journal_utils.dart';

/// Opens a saved journal, with colors that can be read on the dark background.
quill.Document openJournal(String content) =>
    quill.Document.fromJson(readableOnDark(jsonDecode(content)));

/// The text of a journal, for reading.
class JournalText extends StatefulWidget {
  /// A Quill delta.
  final String content;

  const JournalText({super.key, required this.content});

  @override
  State<JournalText> createState() => _JournalTextState();
}

class _JournalTextState extends State<JournalText> {
  late quill.QuillController _controller = _open();

  quill.QuillController _open() => quill.QuillController(
    document: openJournal(widget.content),
    selection: const TextSelection.collapsed(offset: 0),
    readOnly: true,
  );

  @override
  void didUpdateWidget(JournalText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content) {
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

/// The text styles for reading and editing a journal.
final journalStyles = quill.DefaultStyles(
  h1: _block(26, 34, before: 20, isTitle: true),
  h2: _block(20, 28, before: 18, isTitle: true),
  h3: _block(18, 26, before: 16, isTitle: true),
  paragraph: _block(16, 26, before: 8),
  lists: quill.DefaultListBlockStyle(
    _text(16, 26),
    quill.HorizontalSpacing.zero,
    const quill.VerticalSpacing(8, 0),
    quill.VerticalSpacing.zero,
    null,
    null,
  ),
  link: const TextStyle(
    color: AppColors.cream,
    decoration: TextDecoration.underline,
  ),
);

TextStyle _text(double size, double height, {bool isTitle = false}) =>
    TextStyle(
      fontFamily: 'Manrope',
      fontSize: size,
      height: height / size,
      fontWeight: isTitle ? FontWeight.w700 : FontWeight.w400,
      color: isTitle ? AppColors.cream : AppColors.softCream,
      decoration: TextDecoration.none,
    );

quill.DefaultTextBlockStyle _block(
  double size,
  double height, {
  required double before,
  bool isTitle = false,
}) => quill.DefaultTextBlockStyle(
  _text(size, height, isTitle: isTitle),
  quill.HorizontalSpacing.zero,
  quill.VerticalSpacing(before, 0),
  quill.VerticalSpacing.zero,
  null,
);
