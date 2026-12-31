// The fake below stands in for a Firestore document.
// ignore_for_file: subtype_of_sealed_class, must_be_immutable

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/screens/edit_event_page.dart';

/// Records what the page does to the event it was opened with.
class FakeEvent extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  Map<Object, Object?>? updated;
  bool works = true;
  bool deleted = false;

  @override
  String get id => '1';

  @override
  Future<void> update(Map<Object, Object?> data) async {
    if (!works) throw Exception('permission-denied');
    updated = data;
  }

  @override
  Future<void> delete() async => deleted = true;
}

void main() {
  Future<FakeEvent> open(
    WidgetTester tester, {
    Map<String, dynamic> more = const {},
  }) async {
    final event = FakeEvent();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MessageHost(child: child!),
        home: const Scaffold(),
      ),
    );
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute(
            builder:
                (context) => EditEventPage(
                  eventData: {
                    'description': 'Late train',
                    'caption': 'Almost home.',
                    ...more,
                  },
                  eventRef: event,
                ),
          ),
        );
    await tester.pumpAndSettle();
    return event;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('saves the changes to the event that was opened', (tester) async {
    final event = await open(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'What happened'),
      'Last train',
    );
    await tap(tester, find.text('Save'));

    expect(event.updated?['description'], 'Last train');
    // It wasn't skipped, there was no question.
    expect(event.updated, isNot(contains('answer')));
    // Left alone, in case the AI wrote one in the meantime.
    expect(event.updated, isNot(contains('caption')));
    expect(event.updated, isNot(contains('isOwnCaption')));
    expect(find.text('Event saved'), findsOneWidget);
    expect(find.byType(EditEventPage), findsNothing);
  });

  testWidgets('remembers that the user wrote the caption', (tester) async {
    final event = await open(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Caption'), 'Home!');
    await tap(tester, find.text('Save'));
    expect(event.updated?['caption'], 'Home!');
    expect(event.updated?['isOwnCaption'], isTrue);
  });

  testWidgets('can answer the question later', (tester) async {
    final event = await open(tester, more: {'question': 'Who was there?'});
    await tester.enterText(
      find.widgetWithText(TextField, 'Who was there?'),
      ' Nila ',
    );
    await tap(tester, find.text('Save'));
    expect(event.updated?['answer'], 'Nila');
  });

  testWidgets('stays open when saving fails', (tester) async {
    final event = await open(tester);
    event.works = false;
    await tester.enterText(
      find.widgetWithText(TextField, 'What happened'),
      'Last train',
    );
    await tap(tester, find.text('Save'));

    expect(find.textContaining("Couldn't save"), findsOneWidget);
    expect(find.textContaining('permission-denied'), findsNothing);
    expect(find.text('Last train'), findsOneWidget);
  });

  testWidgets('asks before deleting', (tester) async {
    final event = await open(tester);
    await tap(tester, find.text('Delete event'));
    await tap(tester, find.text('Cancel'));
    expect(event.deleted, isFalse);
    expect(find.byType(EditEventPage), findsOneWidget);

    await tap(tester, find.text('Delete event'));
    await tap(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Delete'),
      ),
    );
    expect(event.deleted, isTrue);
    expect(find.byType(EditEventPage), findsNothing);
  });
}
