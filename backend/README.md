# PulsePages backend

A small Cloudflare Worker that holds the Cloudinary and Gemini keys, so they
aren't inside the app. Every request needs the Firebase login of a PulsePages user.

| Request | What it does |
|---|---|
| `GET /` | Says whether the setup is complete |
| `POST /caption` | Writes a caption and a sound word for an event, picks a drawing, and asks one question if something is unclear |
| `POST /journal` | Writes a journal from the day's events, and says which events each paragraph is about |
| `POST /images/sign` | Allows one photo upload to the user's own Cloudinary folder |
| `POST /images/delete` | Deletes one of the user's own photos |

## Setup

In the Cloudflare dashboard, import this repository as a Worker named `pulsepages`
with `backend` as the root directory. Then add these under **Settings → Variables
and Secrets**, all with the type **Secret**:

- `FIREBASE_PROJECT_ID`
- `CLOUDINARY_CLOUD_NAME`
- `CLOUDINARY_API_KEY`
- `CLOUDINARY_API_SECRET`
- `GEMINI_API_KEY`, from [Google AI Studio](https://aistudio.google.com/apikey)

Open the Worker's address in a browser. It lists anything that's still missing.
Every push to `main` deploys it again.

## Tests

```
npm ci
npm test
```
