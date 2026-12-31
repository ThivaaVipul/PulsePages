# PulsePages

A diary for people who don't like writing long texts. You add small moments during
the day, like "Bus was late again", and in the evening AI turns them into a journal
page. It looks like a comic taped into a scrapbook.

**[Download the app](https://github.com/ThivaaVipul/PulsePages/releases/latest)** for
Android 7 or newer. It's a portfolio project and your entries are saved in my Firebase
project, so try it with small everyday things, not with secrets.

<p align="center">
  <img src="docs/demo.gif" width="280" alt="A pencil writes the journal of the day, then every picture is taped in next to the text about it">
  <img src="docs/ask.gif" width="280" alt="After a walk by the sea is added, a yellow note asks who was there. The answer, my sister, goes into the caption">
</p>

## What it does

- **Add a moment in seconds.** Type what happened, with a photo or a place if you like.
- **Every moment becomes a comic panel.** AI writes a caption and a sound word, and
  picks one of 164 drawings when there's no photo.
- **It asks when it can't know.** AI sees toys in a photo, but not whose they are. So it
  asks one short question, and the answer goes into the caption and the journal.
- **One tap writes the journal.** Every picture is next to the text about it. You can edit it,
  let the AI write it again, or delete it.
- **Share a day as a comic page or a video.** Tap a panel to change its words, bubble,
  sound, drawing or effect, or leave it out. Photos are turned into comic drawings, and
  everything is made on the phone.
- **Give the video music.** HONK! honks and CLICK! clicks. The sounds and four tunes are
  calculated in the app, and the pictures change on the beat. A song from the phone works
  too.
- **Look back.** The calendar marks the days with a journal, and goes back twelve months.

<p align="center">
  <img src="docs/video.gif" width="225" alt="The video of a day: every moment fills the screen with its sound word, then all of them land on a comic page">
  <img src="docs/comic.png" width="300" alt="A day as a comic page: tea, a late bus, a book and a walk by the sea">
</p>

<p align="center">
  <img src="docs/tabs.gif" width="180" alt="Switching between Journal and Today">
  <img src="docs/edit.gif" width="180" alt="The page for changing an event slides in and out">
  <img src="docs/login.gif" width="180" alt="Comic cards fall on a pile while logging in">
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

- **The keys stay on the backend.** It checks the login of every request, limits how many
  someone can send, and only lets people upload and delete their own photos.
- **Your diary is yours.** The Firestore rules only let you read your own events and journals.
- **The journal sticks to the facts.** It's written from what you typed or answered and
  what's in your photos, not from the AI's own captions.
- **No waiting for AI.** An event is saved right away and gets its caption later. If one AI
  model is too slow, another one takes over.

## Tests

GitHub Actions runs these for every pull request:

- unit and widget tests, also with large text on a small screen
- backend tests
- the whole app on an Android emulator, with the Firebase emulators: log in, add events,
  answer a question, write a journal, edit it and delete it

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
