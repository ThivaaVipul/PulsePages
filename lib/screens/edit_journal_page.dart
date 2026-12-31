import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:pulsepages/components/edit_layout.dart';
import 'package:pulsepages/components/journal_text.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/theme.dart';

class EditJournalPage extends StatefulWidget {
  final String contentJson;

  /// Saves the journal. Completes with false if the save is only queued on the
  /// device because there is no connection.
  final Future<bool> Function(String updatedContentJson) onSave;

  const EditJournalPage({
    super.key,
    required this.contentJson,
    required this.onSave,
  });

  @override
  State<EditJournalPage> createState() => _EditJournalPageState();
}

class _EditJournalPageState extends State<EditJournalPage> {
  late final quill.QuillController _controller = quill.QuillController(
    document: openJournal(widget.contentJson),
    selection: const TextSelection.collapsed(offset: 0),
  );
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      final isSynced = await widget.onSave(
        jsonEncode(_controller.document.toDelta().toJson()),
      );
      if (!mounted) return;
      showMessage(
        context,
        isSynced ? 'Journal saved' : "Saved on your phone. It syncs later.",
      );
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Saving the journal failed: $e');
      if (!mounted) return;
      showMessage(context, "Couldn't save. Try again.");
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return EditLayout(
      title: 'Edit journal',
      isSaving: _isSaving,
      onSave: _save,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Material(
          color: AppColors.paper,
          child: Column(
            children: [
              Expanded(
                child: AbsorbPointer(
                  absorbing: _isSaving,
                  child: quill.QuillEditor.basic(
                    controller: _controller,
                    config: quill.QuillEditorConfig(
                      expands: true,
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      customStyles: journalStyles,
                    ),
                  ),
                ),
              ),
              // Close to the keyboard, where the thumbs are.
              SizedBox(
                height: 56,
                child: quill.QuillSimpleToolbar(
                  controller: _controller,
                  config: const quill.QuillSimpleToolbarConfig(
                    multiRowsDisplay: false,
                    showDividers: false,
                    showFontFamily: false,
                    showFontSize: false,
                    showStrikeThrough: false,
                    showInlineCode: false,
                    showColorButton: false,
                    showBackgroundColorButton: false,
                    showClearFormat: false,
                    showListCheck: false,
                    showCodeBlock: false,
                    showIndent: false,
                    showLink: false,
                    showSearchButton: false,
                    showSubscript: false,
                    showSuperscript: false,
                    color: AppColors.yellow,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
