import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/screens/profile_view.dart';
import 'package:pulsepages/theme.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    String name = 'Nila',
    VoidCallback? onLogOut,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: nightTheme,
      home: Scaffold(
        body: ProfileView(
          name: name,
          email: 'nila@example.com',
          onLogOut: onLogOut ?? () {},
        ),
      ),
    ),
  );

  testWidgets('shows who is logged in and logs out', (tester) async {
    var isLoggedOut = false;
    await show(tester, onLogOut: () => isLoggedOut = true);
    expect(find.text('Nila'), findsOneWidget);
    expect(find.text('nila@example.com'), findsOneWidget);
    await tester.tap(find.text('Log out'));
    expect(isLoggedOut, isTrue);
  });

  testWidgets('uses the email when there is no name', (tester) async {
    await show(tester, name: '');
    expect(find.text('nila@example.com'), findsOneWidget);
  });
}
