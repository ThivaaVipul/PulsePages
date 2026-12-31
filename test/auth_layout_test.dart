import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pulsepages/screens/auth/auth_layout.dart';
import 'package:pulsepages/theme.dart';

void main() {
  testWidgets('the sign-up form fits small screens with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    var isSent = false;

    // An overflow fails the test.
    await tester.pumpWidget(
      MaterialApp(
        theme: skyTheme,
        home: AuthLayout(
          title: 'Create account',
          children: [
            for (final label in ['Name', 'Email', 'Password', 'Password again'])
              AuthField(controller: controller, label: label),
            AuthButton(
              label: 'Sign up',
              isLoading: false,
              onPressed: () => isSent = true,
            ),
            GoogleButton(onPressed: () {}),
          ],
        ),
      ),
    );
    await tester.ensureVisible(find.text('Sign up'));
    await tester.tap(find.text('Sign up'));
    expect(isSent, isTrue);
  });
}
