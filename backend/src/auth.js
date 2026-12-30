import { createRemoteJWKSet, jwtVerify } from 'jose';
import { HttpError } from './http_error.js';

// The keys Firebase signs logins with. jose caches them between requests.
const firebaseKeys = createRemoteJWKSet(
  new URL(
    'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com',
  ),
);

/** Returns the user's id if the request has a valid Firebase login. */
export async function verifyUser(request, env) {
  const token = request.headers.get('Authorization')?.match(/^Bearer (.+)$/)?.[1];
  if (!token) throw new HttpError(401, 'Log in first');

  let payload;
  try {
    // https://firebase.google.com/docs/auth/admin/verify-id-tokens
    ({ payload } = await jwtVerify(token, firebaseKeys, {
      algorithms: ['RS256'],
      audience: env.FIREBASE_PROJECT_ID,
      issuer: `https://securetoken.google.com/${env.FIREBASE_PROJECT_ID}`,
      requiredClaims: ['exp', 'iat', 'sub'],
    }));
  } catch (error) {
    console.warn('Login rejected:', error.code);
    throw new HttpError(401, 'Your login is no longer valid');
  }

  // The id is used in Cloudinary folder names.
  if (typeof payload.sub !== 'string' || !/^[\w-]{1,128}$/.test(payload.sub)) {
    throw new HttpError(401, 'Your login is no longer valid');
  }
  return payload.sub;
}
