import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/components/navbar.dart';

void main() {
  testWidgets('leaves room for the page and reports taps', (tester) async {
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: Navbar(
            currentIndex: 0,
            onTap: (index) => tapped = index,
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(Navbar)).height, lessThan(100));

    await tester.tap(find.text('Journal'));
    expect(tapped, 1);
  });
}
