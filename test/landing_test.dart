import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/landing.dart';

void main() {
  Future<void> show(
    WidgetTester tester,
    Widget child, {
    bool isStill = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: isStill),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: child),
      ),
    ),
  );

  const print = SizedBox(
    key: Key('print'),
    width: 100,
    height: 100,
    child: Center(
      child: Stuck(child: SizedBox(key: Key('tape'), width: 40, height: 40)),
    ),
  );

  double widthOf(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(Key(key))).width;

  testWidgets('lands, and gets its tape after that', (tester) async {
    await show(
      tester,
      const Landing(delay: Duration(milliseconds: 100), child: print),
    );
    await tester.pump();
    expect(widthOf(tester, 'print'), greaterThan(115));

    await tester.pump(const Duration(milliseconds: 100 + 290));
    expect(widthOf(tester, 'print'), closeTo(100, 5));
    expect(widthOf(tester, 'tape'), 0);

    await tester.pumpAndSettle();
    expect(widthOf(tester, 'print'), 100);
    expect(widthOf(tester, 'tape'), 40);
  });

  testWidgets('is there at once when it is not new or animations are off', (
    tester,
  ) async {
    await show(tester, const Landing(isNew: false, child: print));
    expect(widthOf(tester, 'print'), 100);
    expect(widthOf(tester, 'tape'), 40);

    await tester.pumpWidget(const SizedBox());
    await show(tester, const Landing(child: print), isStill: true);
    expect(widthOf(tester, 'print'), 100);
    expect(widthOf(tester, 'tape'), 40);
  });

  testWidgets('shows the loading screen only when it takes a while', (
    tester,
  ) async {
    await show(tester, const SlowLoading(child: Text('Loading')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Loading'), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Loading'), findsOneWidget);
  });
}
