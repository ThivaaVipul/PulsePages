import { verifyUser } from './auth.js';
import { writeCaption, writeJournal } from './ai.js';
import { deleteImage, signUpload } from './images.js';
import { HttpError } from './http_error.js';

const REQUIRED_SETTINGS = [
  'FIREBASE_PROJECT_ID',
  'CLOUDINARY_CLOUD_NAME',
  'CLOUDINARY_API_KEY',
  'CLOUDINARY_API_SECRET',
  'OPENROUTER_API_KEY',
];

const ROUTES = {
  '/caption': writeCaption,
  '/journal': writeJournal,
  '/images/sign': signUpload,
  '/images/delete': deleteImage,
};

const MAX_BODY_LENGTH = 200_000;

export default {
  async fetch(request, env) {
    try {
      return Response.json(await handle(request, env));
    } catch (error) {
      if (error instanceof HttpError) {
        return Response.json({ error: error.message }, { status: error.status });
      }
      console.error(error);
      return Response.json({ error: 'Something went wrong' }, { status: 500 });
    }
  },
};

async function handle(request, env) {
  const { pathname } = new URL(request.url);
  const missing = REQUIRED_SETTINGS.filter((name) => !env[name]);

  if (pathname === '/' && request.method === 'GET') {
    // Only names, never values.
    return missing.length ? { ready: false, missing } : { ready: true };
  }

  const route = Object.hasOwn(ROUTES, pathname) ? ROUTES[pathname] : null;
  if (!route) throw new HttpError(404, 'Not found');
  if (request.method !== 'POST') throw new HttpError(405, 'Use POST');
  if (missing.length) throw new HttpError(503, 'The backend is not set up yet');

  const userId = await verifyUser(request, env);
  const { success } = await env.RATE_LIMITER.limit({ key: userId });
  if (!success) throw new HttpError(429, 'Too many requests, try again in a minute');

  return route(await readJson(request), userId, env);
}

async function readJson(request) {
  const text = await request.text();
  if (text.length > MAX_BODY_LENGTH) throw new HttpError(413, 'The request is too large');
  try {
    const body = JSON.parse(text || '{}');
    if (body !== null && typeof body === 'object' && !Array.isArray(body)) return body;
  } catch {
    // Reported below.
  }
  throw new HttpError(400, 'Expected a JSON object');
}
