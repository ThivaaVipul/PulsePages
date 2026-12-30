import { HttpError } from './http_error.js';

const FOLDER = 'pulsepages_images';

/** Lets the app upload one photo, only to the user's own folder. */
export async function signUpload(_body, userId, env) {
  const params = {
    public_id: `${FOLDER}/${userId}/${crypto.randomUUID()}`,
    timestamp: now(),
  };
  return {
    url: `https://api.cloudinary.com/v1_1/${env.CLOUDINARY_CLOUD_NAME}/image/upload`,
    fields: await sign(params, env),
  };
}

export async function deleteImage(body, userId, env) {
  const publicId = publicIdOf(body.imageUrl, env);

  // Photos from before the backend aren't in a user's folder, so there's no way
  // to tell whose they are. They're left alone.
  if (publicId.split('/').length === 2) return { deleted: false };

  requireOwner(publicId, userId);
  const response = await fetch(
    `https://api.cloudinary.com/v1_1/${env.CLOUDINARY_CLOUD_NAME}/image/destroy`,
    {
      method: 'POST',
      body: new URLSearchParams(await sign({ public_id: publicId, timestamp: now() }, env)),
    },
  );
  const result = response.ok ? (await response.json()).result : response.status;
  if (result !== 'ok' && result !== 'not found') {
    console.error('Cloudinary delete failed:', result);
    throw new HttpError(502, "Couldn't delete the photo");
  }
  return { deleted: true };
}

/** Downloads a small version of the user's photo for the AI. */
export async function fetchSmallImage(imageUrl, userId, env) {
  const publicId = publicIdOf(imageUrl, env);
  requireOwner(publicId, userId);
  const response = await fetch(
    `https://res.cloudinary.com/${env.CLOUDINARY_CLOUD_NAME}/image/upload/c_limit,w_768,h_768,q_auto,f_jpg/${publicId}`,
  );
  if (!response.ok) {
    console.error('Cloudinary download failed:', response.status);
    throw new HttpError(502, "Couldn't load the photo");
  }
  return Buffer.from(await response.arrayBuffer()).toString('base64');
}

function publicIdOf(imageUrl, env) {
  const prefix = `https://res.cloudinary.com/${env.CLOUDINARY_CLOUD_NAME}/image/upload/`;
  if (typeof imageUrl === 'string' && imageUrl.startsWith(prefix)) {
    const match = imageUrl
      .slice(prefix.length)
      .match(/^(?:v\d+\/)?(pulsepages_images(?:\/[\w-]+){1,2})\.\w+$/);
    if (match) return match[1];
  }
  throw new HttpError(400, 'Not a PulsePages photo');
}

function requireOwner(publicId, userId) {
  if (!publicId.startsWith(`${FOLDER}/${userId}/`)) {
    throw new HttpError(403, "This isn't your photo");
  }
}

function now() {
  return String(Math.floor(Date.now() / 1000));
}

// https://cloudinary.com/documentation/signatures
async function sign(params, env) {
  const text = Object.keys(params)
    .sort()
    .map((name) => `${name}=${params[name]}`)
    .join('&');
  const hash = await crypto.subtle.digest(
    'SHA-1',
    new TextEncoder().encode(text + env.CLOUDINARY_API_SECRET),
  );
  return {
    ...params,
    api_key: env.CLOUDINARY_API_KEY,
    signature: Buffer.from(hash).toString('hex'),
  };
}
