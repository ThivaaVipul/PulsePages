# PulsePages

A diary for people who don't like writing long texts. You add small moments during
the day, like "Bus was late again", and in the evening AI turns them into a journal
page. It looks like a comic taped into a scrapbook.

<p align="center">
  <img src="docs/demo.gif" width="300" alt="A pencil writes the journal, the pictures are taped in, and the cards land on the table">
</p>

## What it does

- **Add a moment in seconds.** Type what happened, with a photo or a place if you like.
- **Every moment becomes a comic panel.** AI writes a caption and a sound word, and
  picks one of 164 drawings when there's no photo.
- **One tap writes the journal.** You can edit it, let the AI write it again, or delete it.
- **Look back.** The calendar opens the journal of any day in the last twelve months.

<p align="center">
  <img src="docs/today.png" width="150" alt="Today: the moments of the day as comic panels">
  <img src="docs/journal.png" width="150" alt="The finished journal in a notebook">
  <img src="docs/edit.png" width="150" alt="Changing an event">
  <img src="docs/login.png" width="150" alt="The login page">
</p>

<p align="center"><sub>All pictures show sample data.</sub></p>

## Animations

Everything in the app behaves like paper on a table.

1. **Switching tabs:** the old page is pushed off the table, and the new cards land one by one.
2. **A new moment:** its card drops down, and the sound word pops up when the AI has found it.
3. **Editing:** the page slides in like a sheet of paper, and back out.
4. **Logging in:** comic cards are thrown on a pile.

<p align="center">
  <img src="docs/tabs.gif" width="150" alt="Switching between Journal and Today">
  <img src="docs/new.gif" width="150" alt="A new card lands on the Today screen">
  <img src="docs/edit.gif" width="150" alt="The edit page slides in and out">
  <img src="docs/login.gif" width="150" alt="Comic cards fall on a pile">
</p>

They're made with Flutter's own animation tools, and stay still when animations are turned
off on the phone.

## How it works

```mermaid
flowchart LR
  App[Flutter app] -->|login, events, journals| Firebase
  App -->|login token| Worker[Cloudflare Worker]
  Worker -->|text and photo| Gemini
  Worker -->|signs the upload| App
  App -->|photo| Cloudinary
```

| Part | Made with |
|---|---|
| App | Flutter, for Android |
| Login and data | Firebase Auth and Cloud Firestore |
| Backend | Cloudflare Worker in JavaScript, in [`backend`](backend) |
| AI | Gemini |
| Photos | Cloudinary |
| Place names | OpenStreetMap |

- **The keys stay on the backend.** It checks the login of every request, limits how many
  someone can send, and only lets people upload and delete their own photos.
- **Your diary is yours.** The Firestore rules only let you read your own events and journals.
- **The journal sticks to the facts.** It's written from what you typed and what's in your
  photos, not from the AI's own captions.
- **No waiting for AI.** An event is saved right away and gets its caption later. If one AI
  model is too slow, another one takes over.

## Tests

GitHub Actions runs these for every pull request:

- unit and widget tests, also with large text on a small screen
- backend tests
- the whole app on an Android emulator, with the Firebase emulators: log in, add events,
  write a journal, edit it and delete it

Another workflow builds the signed APK.

```
flutter test
cd backend && npm ci && npm test
```

## Run it yourself

1. Create a Firebase project with Authentication (email and Google) and Firestore, and
   publish the rules in [`firestore.rules`](firestore.rules).
2. Put its `google-services.json` in `android/app`.
3. Set up the backend as described in [`backend/README.md`](backend/README.md), and put
   its address in `lib/services/backend_service.dart`.
4. Run `flutter pub get` and `flutter run`.

## Credits

- Drawings: [OpenMoji](https://openmoji.org), [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
- Fonts: Bangers and Comic Neue, SIL Open Font License
- Place names: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors
