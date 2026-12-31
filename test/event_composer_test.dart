import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/components/event_composer.dart';
import 'package:pulsepages/services/place_service.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    required Future<bool> Function(NewEvent) onAdd,
    Future<Place> Function()? onFindPlace,
  }) => tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MessageHost(child: child!),
      home: Scaffold(
        body: EventComposer(
          onAdd: onAdd,
          onFindPlace:
              onFindPlace ?? () => fail('Asked for the location unasked'),
        ),
      ),
    ),
  );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump();
  }

  testWidgets('adds an event without asking for the location', (tester) async {
    final added = <NewEvent>[];
    await show(
      tester,
      onAdd: (event) async {
        added.add(event);
        return true;
      },
    );
    expect(find.byTooltip('Add event'), findsNothing);

    await type(tester, '  Tea on the balcony ');
    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();

    expect(added.single.description, 'Tea on the balcony');
    expect(added.single.place, isNull);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
    expect(field.focusNode!.hasFocus, isFalse);

    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(field.focusNode!.hasFocus, isTrue);
    expect(find.text('Add place'), findsOneWidget);
  });

  testWidgets('adds the place only when asked, and can remove it', (
    tester,
  ) async {
    final added = <NewEvent>[];
    await show(
      tester,
      onAdd: (event) async {
        added.add(event);
        return true;
      },
      onFindPlace: () async => const Place(name: 'Beach Road, Galle'),
    );

    await type(tester, 'Walk');
    await tester.tap(find.text('Add place'));
    await tester.pump();
    await tester.tap(find.byTooltip('Remove place'));
    await tester.pump();
    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    expect(added.last.place, isNull);

    await type(tester, 'Walk');
    await tester.tap(find.text('Add place'));
    await tester.pump();
    await tester.tap(find.byTooltip('Add event'));
    await tester.pumpAndSettle();
    expect(added.last.place?.name, 'Beach Road, Galle');
    // The next event starts without a place again.
    expect(find.text('Beach Road, Galle'), findsNothing);
  });

  testWidgets('says why the place could not be added', (tester) async {
    await show(
      tester,
      onAdd: (_) async => true,
      onFindPlace: () async => throw const PlaceException('Allow location.'),
    );
    await type(tester, 'Walk');
    await tester.tap(find.text('Add place'));
    await tester.pump();
    expect(find.text('Allow location.'), findsOneWidget);
    expect(find.text('Add place'), findsOneWidget);
  });

  testWidgets('keeps the text when saving fails, and saves only once', (
    tester,
  ) async {
    final save = Completer<bool>();
    var saves = 0;
    await show(
      tester,
      onAdd: (_) {
        saves++;
        return save.future;
      },
    );
    await type(tester, 'Walk');
    await tester.tap(find.byTooltip('Add event'));
    await tester.pump();
    expect(find.byTooltip('Add event'), findsNothing);

    save.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Walk'), findsOneWidget);
    expect(find.byTooltip('Add event'), findsOneWidget);
    expect(saves, 1);
  });

  test('names a place by its road and town', () {
    expect(
      placeName({'road': 'Beach Road', 'city': 'Galle'}),
      'Beach Road, Galle',
    );
    expect(placeName({'village': 'Unawatuna'}), 'Unawatuna');
    expect(placeName({'road': 'Beach Road'}), 'Beach Road');
    expect(placeName({'country': 'Sri Lanka'}), isNull);
  });
}
