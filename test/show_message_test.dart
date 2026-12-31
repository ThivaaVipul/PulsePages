import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/show_message.dart';

void main() {
  late BuildContext context;

  Future<void> open(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MessageHost(child: child!),
      home: Builder(
        builder: (pageContext) {
          context = pageContext;
          return const Scaffold();
        },
      ),
    ),
  );

  testWidgets('shows the last message at the top, then hides it', (
    tester,
  ) async {
    await open(tester);
    showMessage(context, 'First');
    await tester.pumpAndSettle();
    showMessage(context, 'Second');
    await tester.pumpAndSettle();
    expect(find.text('First'), findsNothing);
    expect(tester.getRect(find.text('Second')).bottom, lessThan(100));

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsNothing);
  });

  testWidgets('goes away with a tap', (tester) async {
    await open(tester);
    showMessage(context, 'Event saved');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Event saved'));
    await tester.pumpAndSettle();
    expect(find.text('Event saved'), findsNothing);
  });

  testWidgets('stays above a page that opens later', (tester) async {
    await open(tester);
    showMessage(context, 'Event saved');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Event saved').hitTestable(), findsOneWidget);
  });
}
