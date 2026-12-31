import 'package:flutter/material.dart';
import 'package:pulsepages/components/comic_button.dart';
import 'package:pulsepages/components/desk.dart';
import 'package:pulsepages/components/sticker_text.dart';

/// A page for changing something, with a Save button at the top.
class EditLayout extends StatelessWidget {
  final String title;
  final bool isSaving;
  final VoidCallback onSave;
  final Widget child;

  const EditLayout({
    super.key,
    required this.title,
    required this.isSaving,
    required this.onSave,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Desk(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          scrolledUnderElevation: 0,
          toolbarHeight: 64,
          titleSpacing: 0,
          title: FittedBox(child: StickerText(title, size: 32)),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 14),
              child: ComicButton.main(
                isSaving ? 'Saving…' : 'Save',
                onPressed: isSaving ? null : onSave,
              ),
            ),
          ],
        ),
        body: SafeArea(child: child),
      ),
    );
  }
}
