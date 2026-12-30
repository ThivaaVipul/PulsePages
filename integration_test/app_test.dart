import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator_platform_interface/geolocator_platform_interface.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler_platform_interface/permission_handler_platform_interface.dart';
import 'package:pulsepages/main.dart' as app;
import 'package:pulsepages/screens/auth/login_page.dart';

import 'fakes.dart';

/// Runs the real app against the Firebase emulators. See test.yml.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FakeServices services;

  setUpAll(() async {
    services = await FakeServices.start();
    HttpOverrides.global = services;
    ImagePickerPlatform.instance = FakeImagePicker(services.photo);
    PermissionHandlerPlatform.instance = FakePermissions();
    GeolocatorPlatform.instance = FakeLocation();

    // 10.0.2.2 is the computer the Android emulator runs on.
    await Firebase.initializeApp();
    await FirebaseAuth.instance.useAuthEmulator('10.0.2.2', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('10.0.2.2', 8080);
  });

  testWidgets('starts on the login page with Google sign-in set up', (
    tester,
  ) async {
    app.main();
    await waitFor(tester, find.byType(LoginPage));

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
    debugPrint('Google sign-in result: $error');
    if (error is GoogleSignInException) {
      expect(
        error.code,
        isNot(GoogleSignInExceptionCode.clientConfigurationError),
      );
    }
  });

  testWidgets('signs in, manages events and writes a journal', (tester) async {
    GoogleSignInPlatform.instance = FakeGoogleSignIn();
    app.main();

    step('sign in with Google');
    await tap(tester, find.text('Continue with Google'));
    await waitFor(tester, find.text('Add an Event'));

    final user = FirebaseAuth.instance.currentUser!;
    final folder = 'pulsepages_images/${user.uid}';
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final events = FirebaseFirestore.instance
        .collection('events')
        .doc(user.uid)
        .collection(today);
    final journal = FirebaseFirestore.instance
        .collection('journals')
        .doc(user.uid)
        .collection(today)
        .doc('journal');

    step("can't read someone else's journal");
    await expectLater(
      FirebaseFirestore.instance.doc('journals/other/$today/journal').get(),
      throwsA(
        isA<FirebaseException>().having(
          (e) => e.code,
          'code',
          'permission-denied',
        ),
      ),
    );

    step('create an event with a photo');
    services.aiReply = 'Fresh crab by the sea.';
    await tap(tester, find.text('Add an Event'));
    await enterDescription(tester, 'Lunch at the beach');
    await tap(tester, find.text('Tap to add a photo'));
    await tap(tester, find.text('Choose from gallery'));
    await waitFor(tester, find.byType(Image));
    await tap(tester, find.widgetWithText(ElevatedButton, 'Create Event'));
    await waitFor(tester, find.text('Fresh crab by the sea.'));

    var event = (await events.get()).docs.single;
    expect(event['description'], 'Lunch at the beach');
    expect(event['placeName'], 'Beach Road, Galle');
    expect(event['imageUrl'], endsWith('/$folder/photo1.png'));

    expect(services.aiRequests.single, {
      'description': 'Lunch at the beach',
      'placeName': 'Beach Road, Galle',
      'imageUrl': event['imageUrl'],
    });

    step('replace the photo');
    await tap(tester, find.byTooltip('Edit Event'));
    await tap(tester, find.text('Change Image'));
    await tap(tester, find.text('Choose from gallery'));
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.text('Event updated successfully!'));

    event = (await events.get()).docs.single;
    expect(event['imageUrl'], endsWith('/$folder/photo2.png'));
    expect(services.imageLog, [
      'upload $folder/photo1',
      'upload $folder/photo2',
      'delete $folder/photo1',
    ]);

    step('keep the old photo when the upload fails');
    services.uploadsWork = false;
    await tap(tester, find.byTooltip('Edit Event'));
    await tap(tester, find.text('Change Image'));
    await tap(tester, find.text('Choose from gallery'));
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.textContaining('Failed to update event'));

    event = (await events.get()).docs.single;
    expect(event['imageUrl'], endsWith('/$folder/photo2.png'));
    expect(services.imageLog, hasLength(3));

    step('save an event when the AI caption fails');
    services.aiReply = null;
    await tap(tester, find.byType(FloatingActionButton));
    await enterDescription(tester, 'Evening walk');
    await tap(tester, find.widgetWithText(ElevatedButton, 'Create Event'));
    await waitFor(tester, find.textContaining('the AI caption failed'));

    final walk =
        (await events.where('description', isEqualTo: 'Evening walk').get())
            .docs
            .single;
    expect(walk['caption'], isNull);

    step('generate a journal');
    services.aiReply = journalReply('A day by the sea');
    await tap(tester, find.text('Journal'));
    await tap(tester, find.text("Generate Today's Journal"));
    await waitFor(tester, find.text('Regenerate Journal'));
    expect((await journal.get())['content'], contains('A day by the sea'));

    expect(services.aiRequests.last['events'], hasLength(2));

    step('keep the journal when the AI is not available');
    services.aiReply = null;
    await tap(tester, find.text('Regenerate Journal'));
    await waitFor(tester, find.textContaining('The AI is not available'));
    expect((await journal.get())['content'], contains('A day by the sea'));

    step('keep the journal when the new one is cut off');
    services.aiReply = '[{"insert": "Broken\\n"}, {"insert": "Today I';
    await tap(tester, find.text('Regenerate Journal'));
    await waitFor(tester, find.textContaining('Nothing was changed'));
    expect((await journal.get())['content'], contains('A day by the sea'));

    step('regenerate the journal');
    services.aiReply = journalReply('Crab and a long walk');
    await tap(tester, find.text('Regenerate Journal'));
    await waitUntil(
      tester,
      () async =>
          ((await journal.get())['content'] as String).contains('long walk'),
    );

    step('save an edited journal');
    await waitFor(tester, find.text('Regenerate Journal'));
    await tap(tester, find.byIcon(Icons.edit));
    await tap(tester, find.byIcon(Icons.save));
    await waitFor(tester, find.text('Journal saved successfully!'));
    expect((await journal.get()).data(), contains('updatedAt'));
  });
}

String journalReply(String title) => jsonEncode([
  {
    'insert': '$title\n',
    'attributes': {'header': 1},
  },
  {'insert': 'It was a good day. 😊\n'},
]);

void step(String name) => debugPrint('STEP: $name');

/// Pumps until [condition] is true. pumpAndSettle can't be used, because the
/// app's loading animations never settle.
Future<void> waitUntil(
  WidgetTester tester,
  Future<bool> Function() condition, {
  String what = 'condition',
}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 45));
  while (!await condition()) {
    if (DateTime.now().isAfter(deadline)) {
      final texts = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data);
      fail('Timed out waiting for $what. On screen: ${texts.toList()}');
    }
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> waitFor(WidgetTester tester, Finder finder) => waitUntil(
  tester,
  () async => finder.evaluate().isNotEmpty,
  what: '$finder',
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  // Messages from the previous step can cover buttons.
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
      .removeCurrentSnackBar();
  // Let page transitions finish, so the button is where it will be tapped.
  await tester.pump(const Duration(milliseconds: 600));
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> enterDescription(WidgetTester tester, String text) async {
  final field = find.widgetWithText(TextField, 'Event Description');
  await waitFor(tester, field);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.enterText(field, text);
  await tester.pump(const Duration(milliseconds: 300));
}
