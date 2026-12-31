# PulsePages

A diary for people who don't like writing long texts. You add small moments during
the day, like "Bus was late again", and in the evening AI turns them into a journal
page. It looks like a comic taped into a scrapbook.

<p align="center">
  <img src="docs/demo.gif" width="300" alt="Cards land on the table, a pencil writes the journal, and the pictures are taped in">
</p>

## What it does

- **Add a moment in seconds.** Type what happened, with a photo or a place if you like.
- **Every moment becomes a comic panel.** AI writes a caption and a sound word, and
  picks one of 164 drawings when there's no photo.
- **One tap writes the journal.** You can edit it, let the AI write it again, or delete it.
- **Look back.** The calendar opens the journal of any day in the last twelve months.

<p align="center">
  <img src="docs/today.png" width="150" alt="Today: the moments of the day as comic panels">
  <img src="docs/writing.png" width="150" alt="A pencil scribbles while the AI writes the journal">
  <img src="docs/journal.png" width="150" alt="The finished journal in a notebook">
  <img src="docs/login.png" width="150" alt="The login page">
</p>

<p align="center"><sub>The pictures show sample data.</sub></p>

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

## Problems I ran into

**The AI made things up.** For "Building the app" it wrote a caption about fixing a
button, and the journal then told that as a fact. Now the journal only gets what the
user wrote and what's in the photos, never the AI's own captions.

**Then it was too careful.** It only repeated the user's words, and called a printer a
"creature" because the user had joked about it. Now it has to say what's in the photo
before it writes the caption. The backend checks for captions that only repeat the user,
asks once more, and leaves the caption out if that doesn't help.

**The keys were inside the app.** Anyone could have taken them out of the APK. They're on
the backend now, which checks the Firebase login, limits the number of requests, and only
lets people upload and delete their own photos.

**AI can be slow or busy.** Events are saved right away and get their caption later. If a
model doesn't answer in 12 seconds, another one takes over.

**Loading screens flashed.** Opening a tab showed one for a split second, even when the
data was already on the phone. Now they only show when loading is really slow.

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
