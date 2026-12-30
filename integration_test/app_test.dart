import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pulsepages/main.dart' as app;
import 'package:pulsepages/screens/auth/login_page.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('starts on the login page with Google sign-in set up', (
    tester,
  ) async {
    app.main();

    final deadline = DateTime.now().add(const Duration(minutes: 1));
    while (find.byType(LoginPage).evaluate().isEmpty &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(LoginPage), findsOneWidget);

    // The emulator has no Google account, so signing in can't succeed. It must
    // get past the app's own setup though, which fails with
    // clientConfigurationError when initialize() wasn't called.
    Object? error;
    try {
      await GoogleSignIn.instance.authenticate().timeout(
        const Duration(seconds: 20),
      );
    } catch (e) {
      error = e;
    }
    // ignore: avoid_print
    print('Google sign-in result: $error');
    if (error is GoogleSignInException) {
      expect(
        error.code,
        isNot(GoogleSignInExceptionCode.clientConfigurationError),
      );
    }
  });
}
