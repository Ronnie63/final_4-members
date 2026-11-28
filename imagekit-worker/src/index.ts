import { createRemoteJWKSet, errors, jwtVerify } from 'jose';

interface Env {
  FIREBASE_PROJECT_ID: string;
  IMAGEKIT_PRIVATE_KEY: string;
  IMAGEKIT_MENU_FOLDER: string;
  IMAGEKIT_PROFILE_FOLDER: string;
}

interface AuthenticatedUser {
  uid: string;
  idToken: string;
}

interface FirestoreUserDocument {
  fields?: {
    role?: {
      stringValue?: string;
    };
  };
}

const firebaseJwks = createRemoteJWKSet(
  new URL(
    'https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com',
  ),
);
const maxImageBytes = 25 * 1024 * 1024;
const mimeExtensions: Record<string, string> = {
  'image/avif': 'avif',
  'image/bmp': 'bmp',
  'image/gif': 'gif',
  'image/heic': 'heic',
  'image/heif': 'heif',
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/svg+xml': 'svg',
  'image/tiff': 'tiff',
  'image/vnd.microsoft.icon': 'ico',
  'image/webp': 'webp',
};

class HttpError extends Error {
  constructor(
    readonly status: number,
    message: string,
  ) {
    super(message);
  }
}

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Access-Control-Allow-Headers':
    'Authorization, Content-Type, X-File-Name',
  'Access-Control-Max-Age': '86400',
};

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: corsHeaders });
    }

    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname === '/health') {
      return json({ status: 'ok' });
    }
    if (request.method !== 'POST') {
      return json({ error: 'Method not allowed.' }, 405);
    }

    const purpose = uploadPurpose(url.pathname);
    if (purpose === null) {
      return json({ error: 'Upload route not found.' }, 404);
    }

    try {
      const user = await authenticate(request, env.FIREBASE_PROJECT_ID);
      if (purpose === 'menu') {
        await requireStaff(user, env.FIREBASE_PROJECT_ID);
      }

      const imageUrl = await uploadToImageKit(request, env, purpose);
      return json({ url: imageUrl });
    } catch (error) {
      if (error instanceof HttpError) {
        return json({ error: error.message }, error.status);
      }
      console.error('Image upload request failed.', error);
      return json({ error: 'The image upload could not be completed.' }, 500);
    }
  },
};

function uploadPurpose(pathname: string): 'menu' | 'profile' | null {
  if (pathname === '/upload/menu') return 'menu';
  if (pathname === '/upload/profile') return 'profile';
  return null;
}

async function authenticate(
  request: Request,
  projectId: string,
): Promise<AuthenticatedUser> {
  const authorization = request.headers.get('Authorization');
  const match = authorization?.match(/^Bearer\s+(.+)$/i);
  if (!match) {
    throw new HttpError(401, 'A Firebase sign-in token is required.');
  }

  const idToken = match[1].trim();
  try {
    const { payload } = await jwtVerify(idToken, firebaseJwks, {
      audience: projectId,
      issuer: `https://securetoken.google.com/${projectId}`,
      algorithms: ['RS256'],
    });
    if (typeof payload.sub !== 'string' || payload.sub.length === 0) {
      throw new HttpError(401, 'The Firebase sign-in token is invalid.');
    }
    return { uid: payload.sub, idToken };
  } catch (error) {
    if (error instanceof HttpError) throw error;
    if (error instanceof errors.JOSEError) {
      if (
        error.code === 'ERR_JWKS_TIMEOUT' ||
        error.code === 'ERR_JWKS_INVALID'
      ) {
        throw new HttpError(
          503,
          'Firebase token verification is temporarily unavailable.',
        );
      }
      throw new HttpError(401, 'The Firebase sign-in token is invalid or expired.');
    }
    throw error;
  }
}

async function requireStaff(
  user: AuthenticatedUser,
  projectId: string,
): Promise<void> {
  const documentUrl =
    `https://firestore.googleapis.com/v1/projects/${projectId}` +
    `/databases/(default)/documents/users/${encodeURIComponent(user.uid)}`;
  const response = await fetch(documentUrl, {
    headers: { Authorization: `Bearer ${user.idToken}` },
  });

  if (response.status === 401 || response.status === 403) {
    throw new HttpError(403, 'Could not verify staff access in Firestore.');
  }
  if (response.status === 404) {
    throw new HttpError(403, 'Only staff users can upload menu images.');
  }
  if (!response.ok) {
    throw new HttpError(502, 'Could not verify staff access in Firestore.');
  }

  const document = (await response.json()) as FirestoreUserDocument;
  if (document.fields?.role?.stringValue !== 'staff') {
    throw new HttpError(403, 'Only staff users can upload menu images.');
  }
}

async function uploadToImageKit(
  request: Request,
  env: Env,
  purpose: 'menu' | 'profile',
): Promise<string> {
  if (!env.IMAGEKIT_PRIVATE_KEY) {
    throw new HttpError(500, 'The ImageKit private key is not configured.');
  }

  const contentType = request.headers
    .get('Content-Type')
    ?.split(';', 1)[0]
    .trim()
    .toLowerCase();
  const extension = contentType ? mimeExtensions[contentType] : undefined;
  if (!contentType || !extension) {
    throw new HttpError(415, 'Use a supported image format.');
  }

  const contentLength = Number(request.headers.get('Content-Length') ?? 0);
  if (contentLength > maxImageBytes) {
    throw new HttpError(413, 'Images must be 25 MB or smaller.');
  }

  const imageBytes = await request.arrayBuffer();
  if (imageBytes.byteLength === 0) {
    throw new HttpError(400, 'The image file is empty.');
  }
  if (imageBytes.byteLength > maxImageBytes) {
    throw new HttpError(413, 'Images must be 25 MB or smaller.');
  }

  const suppliedName = request.headers.get('X-File-Name') ?? '';
  let decodedName: string;
  try {
    decodedName = decodeURIComponent(suppliedName);
  } catch {
    throw new HttpError(400, 'The image filename is invalid.');
  }
  const originalName = decodedName.split(/[\\/]/).pop() ?? '';
  const baseName = originalName
    .replace(/\.[^.]*$/, '')
    .replace(/[^A-Za-z0-9_-]+/g, '-')
    .replace(/^-+|-+$/g, '')
    .slice(0, 60);
  const fileName = `${baseName || purpose}-${crypto.randomUUID()}.${extension}`;
  const folder =
    purpose === 'menu'
      ? env.IMAGEKIT_MENU_FOLDER
      : env.IMAGEKIT_PROFILE_FOLDER;
  const formData = new FormData();
  formData.append('file', new Blob([imageBytes], { type: contentType }), fileName);
  formData.append('fileName', fileName);
  formData.append('folder', `/${folder.replace(/^\/+|\/+$/g, '')}`);
  formData.append('useUniqueFileName', 'true');

  const uploadResponse = await fetch(
    'https://upload.imagekit.io/api/v1/files/upload',
    {
      method: 'POST',
      headers: {
        Authorization: `Basic ${btoa(`${env.IMAGEKIT_PRIVATE_KEY}:`)}`,
      },
      body: formData,
    },
  );
  const responseBody = await uploadResponse.text();
  if (!uploadResponse.ok) {
    const errorMessage = imageKitErrorMessage(responseBody);
    throw new HttpError(
      502,
      `ImageKit rejected the upload (${uploadResponse.status}): ${errorMessage}`,
    );
  }

  let result: unknown;
  try {
    result = JSON.parse(responseBody);
  } catch {
    throw new HttpError(502, 'ImageKit returned an invalid upload response.');
  }
  if (
    typeof result !== 'object' ||
    result === null ||
    !('url' in result) ||
    typeof result.url !== 'string' ||
    !result.url.startsWith('https://')
  ) {
    throw new HttpError(502, 'ImageKit did not return a valid image URL.');
  }
  return result.url;
}

function imageKitErrorMessage(body: string): string {
  try {
    const parsed: unknown = JSON.parse(body);
    if (typeof parsed !== 'object' || parsed === null) {
      return 'Check the ImageKit private key and upload settings.';
    }
    const error = parsed as { message?: unknown; help?: unknown };
    if (typeof error.message === 'string') return error.message;
    if (typeof error.help === 'string') return error.help;
  } catch {
    return 'Check the ImageKit private key and upload settings.';
  }
  return 'Check the ImageKit private key and upload settings.';
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json; charset=utf-8',
      'Cache-Control': 'no-store',
    },
  });
}
