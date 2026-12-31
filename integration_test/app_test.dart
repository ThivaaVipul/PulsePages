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
import 'package:pulsepages/audio/synth.dart';
import 'package:pulsepages/components/show_message.dart';
import 'package:pulsepages/main.dart' as app;
import 'package:pulsepages/screens/auth/login_page.dart';
import 'package:pulsepages/screens/edit_event_page.dart';
import 'package:pulsepages/services/sound_service.dart';
import 'package:share_plus_platform_interface/share_plus_platform_interface.dart';

import 'fakes.dart';

/// Runs the real app against the Firebase emulators. See test.yml.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late FakeServices services;
  final share = FakeShare();

  setUpAll(() async {
    services = await FakeServices.start();
    HttpOverrides.global = services;
    ImagePickerPlatform.instance = FakeImagePicker(services.photo);
    PermissionHandlerPlatform.instance = FakePermissions();
    GeolocatorPlatform.instance = FakeLocation();
    SharePlatform.instance = share;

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
    await waitFor(tester, find.text('Nothing here yet'));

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

    step('add an event with a photo and a place');
    services.aiReply = 'Fresh crab by the sea.';
    services.aiQuestion = 'Who was there?';
    await enterText(tester, composer, 'Lunch at the beach');
    await tap(tester, find.byTooltip('Add a photo'));
    await tap(tester, find.text('Choose from gallery'));
    await waitFor(tester, find.byTooltip('Remove photo'));
    expect(services.placeLookups, 0);
    await tap(tester, find.text('Add place'));
    await waitFor(tester, find.text('Beach Road, Galle'));
    await tap(tester, find.byTooltip('Add event'));
    await waitFor(tester, find.text('Fresh crab by the sea.'));

    var event = (await events.get()).docs.single;
    expect(event['description'], 'Lunch at the beach');
    expect(event['placeName'], 'Beach Road, Galle');
    expect(event['sound'], 'Crunch');
    expect(event['picture'], 'seafood');
    expect(event['photo'], 'a plate of crab');
    expect(find.text('Crunch!'), findsOneWidget);
    expect(event['location'], containsPair('latitude', 6.03));
    expect(event['imageUrl'], endsWith('/$folder/photo1.png'));

    expect(services.aiRequests.single, {
      'description': 'Lunch at the beach',
      'placeName': 'Beach Road, Galle',
      'imageUrl': event['imageUrl'],
      'usedPictures': [],
      'usedSounds': [],
      'canAsk': true,
      'asked': [],
    });

    step('answer the question of the AI');
    services
      ..aiReply = 'Crab with my friends.'
      ..aiQuestion = null;
    await tap(tester, find.text('Friends'));
    await waitFor(tester, find.text('Crab with my friends.'));
    expect(find.text('Who was there?'), findsNothing);
    event = (await events.get()).docs.single;
    expect(event['answer'], 'Friends');
    expect(event['question'], 'Who was there?');
    expect(event['caption'], 'Crab with my friends.');
    final answered = services.aiRequests.last;
    expect(answered['question'], 'Who was there?');
    expect(answered['answer'], 'Friends');
    expect(answered, isNot(contains('canAsk')));

    step('replace the photo');
    await tap(tester, find.text('Lunch at the beach'));
    await tap(tester, find.text('Change photo'));
    await tap(tester, find.text('Choose from gallery'));
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.text('Event saved'));

    event = (await events.get()).docs.single;
    expect(event['imageUrl'], endsWith('/$folder/photo2.png'));
    expect(event['caption'], 'Crab with my friends.');
    // It was about the old photo.
    expect(event['photo'], isNull);
    expect(services.imageLog, [
      'upload $folder/photo1',
      'upload $folder/photo2',
      'delete $folder/photo1',
    ]);

    step('keep the old photo when the upload fails');
    services.uploadsWork = false;
    await tap(tester, find.text('Lunch at the beach'));
    await tap(tester, find.text('Change photo'));
    await tap(tester, find.text('Choose from gallery'));
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.textContaining("Couldn't save"));
    // The page stays open, to try again.
    await tap(tester, find.byType(BackButton));

    event = (await events.get()).docs.single;
    expect(event['imageUrl'], endsWith('/$folder/photo2.png'));
    expect(services.imageLog, hasLength(3));

    step('keep a new event when its photo fails to upload');
    await enterText(tester, composer, 'Evening walk');
    await tap(tester, find.byTooltip('Add a photo'));
    await tap(tester, find.text('Choose from gallery'));
    await tap(tester, find.byTooltip('Add event'));
    await waitFor(tester, find.textContaining("Couldn't upload the photo"));
    expect((await events.get()).docs, hasLength(1));

    step('save it without a photo or place when the AI caption fails');
    services.aiReply = null;
    await tap(tester, find.byTooltip('Remove photo'));
    await tap(tester, find.byTooltip('Add event'));
    await waitFor(tester, find.text('Try the AI again'));

    Future<DocumentSnapshot> walk() async =>
        (await events.where('description', isEqualTo: 'Evening walk').get())
            .docs
            .single;
    final saved = await walk();
    expect(saved['caption'], isNull);
    expect(saved['location'], isNull);
    expect(saved['placeName'], isNull);
    expect(saved['placeAddress'], isNull);
    expect(services.aiRequests.last['description'], 'Evening walk');
    expect(services.aiRequests.last['placeName'], isNull);
    // The first event has a photo, so only its sound is taken.
    expect(services.aiRequests.last['usedPictures'], isEmpty);
    expect(services.aiRequests.last['usedSounds'], ['Crunch']);
    expect(services.aiRequests.last['asked'], ['Who was there?']);
    expect(services.placeLookups, 1);

    step('try the caption again');
    services.aiReply = 'A slow walk home.';
    await tap(tester, find.text('Try the AI again'));
    await waitFor(tester, find.text('A slow walk home.'));
    expect((await walk())['caption'], 'A slow walk home.');

    step('write a journal');
    final yesterday = DateFormat(
      'yyyy-MM-dd',
    ).format(DateTime.now().subtract(const Duration(days: 1)));
    await FirebaseFirestore.instance
        .doc('journals/${user.uid}/$yesterday/journal')
        .set({'content': journalReply('Yesterday')});
    services
      ..aiReply = journalReply('A day by the sea')
      ..aiParagraphs = [
        [1],
      ];
    await tap(tester, find.text('Write journal'));
    await waitFor(tester, moreButton);
    final content = (await journal.get())['content'] as String;
    expect(content, contains('A day by the sea'));
    // So its picture is next to the text about it.
    expect(content, contains('{"event":"${event.id}"}'));

    step('mark the days with a journal');
    await waitUntil(
      tester,
      () async => markedDays.evaluate().length == 2,
      what: 'two marks in the calendar',
    );

    final written = services.aiRequests.last['events'] as List;
    expect(written, hasLength(2));
    // The AI's own captions aren't facts.
    expect('$written', isNot(contains('Crab with my friends')));
    // What the user said is one.
    expect(written.first['answer'], 'Friends');

    step('ask before replacing the journal');
    final requestsBefore = services.aiRequests.length;
    await tap(tester, moreButton);
    await tap(tester, find.text('Write again'));
    await tap(tester, find.text('Cancel'));
    expect(services.aiRequests, hasLength(requestsBefore));

    step('keep the journal when the AI is not available');
    services.aiReply = null;
    await writeAgain(tester);
    await waitFor(tester, find.textContaining('The AI is not available'));
    expect((await journal.get())['content'], contains('A day by the sea'));

    step('keep the journal when the new one is cut off');
    services.aiReply = '[{"insert": "Broken\\n"}, {"insert": "Today I';
    await writeAgain(tester);
    await waitFor(tester, find.textContaining("Couldn't write it"));
    expect((await journal.get())['content'], contains('A day by the sea'));

    step('regenerate the journal');
    services.aiReply = journalReply('Crab and a long walk');
    await writeAgain(tester);
    await waitUntil(
      tester,
      () async =>
          ((await journal.get())['content'] as String).contains('long walk'),
    );

    step('save the day as a comic in the gallery');
    await waitFor(tester, moreButton);
    await tap(tester, find.text('Share'));
    await tap(tester, find.text('Save to gallery'));
    await waitFor(tester, find.text('Saved to your gallery'));

    step('share the comic');
    await tap(tester, find.text('Share'));
    await waitUntil(tester, () async => share.shared.isNotEmpty);
    final comic = share.shared.single;
    expect(comic.fileNameOverrides, ['pulse-pages-$today-1.png']);
    final picture = await decodeImageFromList(
      await comic.files!.single.readAsBytes(),
    );
    expect((picture.width, picture.height), (1080, 1440));

    step('make a video of the comic');
    share.shared.clear();
    await tap(tester, find.text('Video'));
    await tap(tester, find.text('Beat'));
    await tap(tester, find.text('Share'));
    // The emulator is much slower than a phone.
    await waitUntil(
      tester,
      () async => share.shared.isNotEmpty,
      timeout: const Duration(minutes: 4),
    );
    final video = share.shared.single.files!.single;
    expect(video.path, endsWith('pulse-pages-$today.mp4'));
    expect(await video.length(), greaterThan(100000));
    expect(
      String.fromCharCodes((await video.readAsBytes()).sublist(4, 8)),
      'ftyp',
    );
    await tap(tester, find.text('Save to gallery'));
    await waitFor(tester, find.text('Saved to your gallery'));

    step('read the sound of the video like a song, and play it');
    const sounds = SoundService();
    final song = await sounds.readSong(
      SongFile(
        uri: Uri.file(video.path).toString(),
        name: 'Video',
        duration: 5,
      ),
      start: 1,
      length: 2,
    );
    expect(song.samples.length / sampleRate, closeTo(2, 0.3));
    expect(song.samples.any((sample) => sample.abs() > 1000), isTrue);
    await sounds.play(song.samples, start: 0.5);
    await sounds.stop();
    await tap(tester, find.byType(BackButton));

    step('save an edited journal');
    await tap(tester, find.text('Edit'));
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.text('Journal saved'));
    expect((await journal.get()).data(), contains('updatedAt'));

    step("open today's journal without writing it again");
    final requests = services.aiRequests.length;
    await tap(tester, find.text('Today'));
    await tap(tester, find.text('Write journal'));
    await waitFor(tester, moreButton);
    expect(services.aiRequests, hasLength(requests));
    expect((await journal.get()).data(), contains('updatedAt'));

    step('ask before deleting the journal');
    await tap(tester, moreButton);
    await tap(tester, find.text('Delete'));
    await tap(tester, find.text('Cancel'));
    expect((await journal.get()).exists, isTrue);
    await tap(tester, moreButton);
    await tap(tester, find.text('Delete'));
    await tap(tester, inDialog('Delete'));
    await waitFor(tester, find.text('Journal deleted'));
    expect((await journal.get()).exists, isFalse);
    await waitUntil(
      tester,
      () async => markedDays.evaluate().length == 1,
      what: 'only the mark of yesterday',
    );

    step('change an event after its day is over');
    final lateEvent = FirebaseFirestore.instance
        .collection('events')
        .doc(user.uid)
        .collection(yesterday)
        .doc('late');
    await lateEvent.set({
      'description': 'Late train',
      'caption': 'Almost home.',
      'imageUrl':
          'https://res.cloudinary.com/placeholder/image/upload/v1/$folder/late.png',
      'timestamp': Timestamp.now(),
    });
    await openEvent(tester, lateEvent);
    await enterText(tester, field('What happened'), 'Last train');
    await tap(tester, find.text('Save'));
    await waitFor(tester, find.text('Event saved'));
    expect((await lateEvent.get())['description'], 'Last train');

    step('ask before deleting an event');
    await openEvent(tester, lateEvent);
    await tap(tester, find.text('Delete event'));
    await tap(tester, find.text('Cancel'));
    expect((await lateEvent.get()).exists, isTrue);
    expect(services.imageLog, hasLength(3));
    await tap(tester, find.text('Delete event'));
    await tap(tester, inDialog('Delete'));
    await waitFor(tester, find.text('Event deleted'));
    expect((await lateEvent.get()).exists, isFalse);
    expect(services.imageLog.last, 'delete $folder/late');
  });

  testWidgets('shows the name of someone who signed up with email', (
    tester,
  ) async {
    await FirebaseAuth.instance.signOut();
    app.main();

    await tap(tester, find.text('Create account'));
    await enterText(tester, field('Name'), 'Nila');
    await enterText(tester, field('Email'), 'nila@example.com');
    await enterText(tester, field('Password'), 'a-test-password');
    await enterText(tester, field('Password again'), 'a-test-password');
    await tap(tester, find.widgetWithText(FilledButton, 'Sign up'));
    await waitFor(tester, find.text('Nothing here yet'));

    await tap(tester, find.text('Profile'));
    await waitFor(tester, find.text('Nila'));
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
  Duration timeout = const Duration(seconds: 45),
}) async {
  final deadline = DateTime.now().add(timeout);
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
  // Not '$finder', which reads the widgets it found last time. They can be gone.
  what: finder.describeMatch(Plurality.many),
);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await waitFor(tester, finder);
  // Messages from the previous step can cover buttons.
  hideMessage(tester.element(find.byType(Navigator).first));
  // Let page transitions finish, so the button is where it will be tapped.
  await tester.pump(const Duration(milliseconds: 600));
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Opens the menu of a journal.
final moreButton = find.byTooltip('More');

/// The days in the calendar that have a journal.
final markedDays = find.byWidgetPredicate(
  (widget) =>
      widget is Semantics &&
      (widget.properties.label?.endsWith('has a journal') ?? false),
);

Future<void> writeAgain(WidgetTester tester) async {
  await tap(tester, moreButton);
  await tap(tester, find.text('Write again'));
  await tap(tester, inDialog('Write again'));
}

Finder inDialog(String text) =>
    find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

Future<void> openEvent(
  WidgetTester tester,
  DocumentReference<Map<String, dynamic>> event,
) async {
  final data = (await event.get()).data()!;
  // Otherwise the next step can find a button on the page that is closing.
  await waitUntil(
    tester,
    () async => find.byType(EditEventPage).evaluate().isEmpty,
    what: 'the last event to close',
  );
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  navigator.push(
    MaterialPageRoute(
      builder: (context) => EditEventPage(eventData: data, eventRef: event),
    ),
  );
}

/// The line for adding an event, the only text field on the Today screen.
final composer = find.byType(TextField);

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> enterText(WidgetTester tester, Finder field, String text) async {
  // enterText doesn't focus a field again if it was the last one it typed in,
  // so tap it first, like a user does.
  await tap(tester, field);

  // The device's own keyboard can put back the text a field already had, so
  // check that the new text stays.
  final controller = tester.widget<TextField>(field).controller!;
  await waitUntil(tester, () async {
    await tester.enterText(field, text);
    await tester.pump(const Duration(seconds: 1));
    if (controller.text == text) return true;
    debugPrint('Back to "${controller.text}", typing "$text" again');
    return false;
  }, what: '"$text" in the field');
}
