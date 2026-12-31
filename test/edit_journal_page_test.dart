import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/screens/edit_journal_page.dart';

void main() {
  Future<void> openAndSave(
    WidgetTester tester,
    Future<bool> Function(String) onSave,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MessageHost(child: child!),
        localizationsDelegates:
            FlutterQuillLocalizations.localizationsDelegates,
        home: Builder(
          builder:
              (context) => Scaffold(
                body: TextButton(
                  onPressed:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder:
                              (_) => EditJournalPage(
                                contentJson: r'[{"insert": "Hello\n"}]',
                                onSave: onSave,
                              ),
                        ),
                      ),
                  child: const Text('open'),
                ),
              ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
  }

  testWidgets('waits for the save before reporting success', (tester) async {
    final save = Completer<bool>();
    await openAndSave(tester, (_) => save.future);
    expect(find.text('Saving…'), findsOneWidget);
    expect(find.text('Journal saved'), findsNothing);

    save.complete(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Journal saved'), findsOneWidget);
    expect(find.byType(EditJournalPage), findsNothing);
  });

  testWidgets('keeps the editor open when the save fails', (tester) async {
    await openAndSave(tester, (_) async => throw Exception('denied'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining("Couldn't save"), findsOneWidget);
    expect(find.byType(EditJournalPage), findsOneWidget);
  });
}
