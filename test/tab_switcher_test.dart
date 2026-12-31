import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/tab_switcher.dart';

void main() {
  var opened = 0;
  setUp(() => opened = 0);

  Future<void> open(WidgetTester tester, int index) => tester.pumpWidget(
    MaterialApp(
      home: TabSwitcher(
        index: index,
        child: _Page('Page $index', onOpen: () => opened++),
      ),
    ),
  );

  testWidgets('pushes the old page away from the new tab', (tester) async {
    await open(tester, 0);
    final middle = tester.getCenter(find.text('Page 0')).dx;

    await open(tester, 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('Page 0')).dx, lessThan(middle));
    expect(tester.getCenter(find.text('Page 1')).dx, middle);
    // The old page isn't loaded again while it leaves.
    expect(opened, 2);

    await tester.pumpAndSettle();
    expect(find.text('Page 0'), findsNothing);

    await open(tester, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getCenter(find.text('Page 1')).dx, greaterThan(middle));
    await tester.pumpAndSettle();
  });

  testWidgets('can go back before the old page is gone', (tester) async {
    await open(tester, 0);
    await open(tester, 1);
    await tester.pump(const Duration(milliseconds: 60));
    await open(tester, 0);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpAndSettle();
    expect(find.text('Page 0'), findsOneWidget);
    expect(find.text('Page 1'), findsNothing);
  });

  testWidgets('keeps the page when the same tab is opened again', (
    tester,
  ) async {
    await open(tester, 0);
    await open(tester, 0);
    await tester.pumpAndSettle();
    expect(opened, 1);
  });
}

class _Page extends StatefulWidget {
  final String text;
  final VoidCallback onOpen;

  const _Page(this.text, {required this.onOpen});

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    widget.onOpen();
  }

  @override
  Widget build(BuildContext context) => Center(child: Text(widget.text));
}
