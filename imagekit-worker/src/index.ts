import {
  createRemoteJWKSet,
  errors,
  importPKCS8,
  jwtVerify,
  SignJWT,
} from 'jose';

interface Env {
  FIREBASE_PROJECT_ID: string;
  IMAGEKIT_PRIVATE_KEY: string;
  IMAGEKIT_MENU_FOLDER: string;
  IMAGEKIT_PROFILE_FOLDER: string;
  FIREBASE_SERVICE_ACCOUNT_EMAIL: string;
  FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY: string;
}

interface AuthenticatedUser {
  uid: string;
  idToken: string;
  email: string;
}

interface RequestedOrderItem {
  itemId: string;
  quantity: number;
}

interface PricedOrderItem {
  item_id: string;
  name: string;
  price: number;
  quantity: number;
}

interface FirestoreRestDocument {
  name?: string;
  fields?: Record<string, unknown>;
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

const firestoreApiBase =
  'https://firestore.googleapis.com/v1/projects';
const serviceAccountTokenUrl = 'https://oauth2.googleapis.com/token';
const firestoreScope = 'https://www.googleapis.com/auth/datastore';
let cachedServiceAccountToken:
  | { accessToken: string; expiresAt: number }
  | undefined;
let serviceAccountTokenRequest: Promise<string> | undefined;

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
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
    if (url.pathname === '/orders') {
      if (request.method !== 'POST') {
        return json({ error: 'Method not allowed.' }, 405);
      }
      try {
        const user = await authenticate(request, env.FIREBASE_PROJECT_ID);
        const order = await placeOrder(request, env, user);
        return json(order);
      } catch (error) {
        if (error instanceof HttpError) {
          return json({ error: error.message }, error.status);
        }
        console.error('Order creation failed.', error);
        return json({ error: 'The order could not be placed.' }, 500);
      }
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
    return {
      uid: payload.sub,
      idToken,
      email: typeof payload.email === 'string' ? payload.email : '',
    };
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

async function placeOrder(
  request: Request,
  env: Env,
  user: AuthenticatedUser,
): Promise<{ orderId: string; total: number }> {
  const body = await readOrderRequest(request);
  const items = normalizeOrderItems(body.items);
  const expectedCents = Math.round(body.expectedTotal * 100);
  if (!Number.isSafeInteger(expectedCents)) {
    throw new HttpError(400, 'The cart total is invalid.');
  }

  const accessToken = await getFirestoreAccessToken(env);
  const documentsBase =
    `${firestoreApiBase}/${env.FIREBASE_PROJECT_ID}` +
    '/databases/(default)/documents';
  const profileResponse = await firestoreFetch(
    `${documentsBase}/users/${encodeURIComponent(user.uid)}`,
    accessToken,
  );
  if (profileResponse.status === 404) {
    throw new HttpError(403, 'Only student accounts can place orders.');
  }
  if (!profileResponse.ok) {
    throw new HttpError(503, 'Could not verify the student profile.');
  }
  const profileDocument =
    (await profileResponse.json()) as FirestoreRestDocument;
  const profile = decodeFirestoreFields(profileDocument.fields);
  if (profile.role !== 'student') {
    throw new HttpError(403, 'Only student accounts can place orders.');
  }

  const menuDocuments = await getMenuItems(
    documentsBase,
    env.FIREBASE_PROJECT_ID,
    accessToken,
    items,
  );
  const pricedItems = priceOrderItems(items, menuDocuments);
  const totalCents = pricedItems.reduce(
    (total, item) => total + Math.round(item.price * 100) * item.quantity,
    0,
  );
  if (totalCents !== expectedCents) {
    throw new HttpError(
      409,
      'Menu prices or availability changed. Refresh your cart and try again.',
    );
  }

  const customerName =
    typeof profile.fullname === 'string'
      ? profile.fullname.trim()
      : typeof profile.name === 'string'
        ? profile.name.trim()
        : '';
  if (!customerName) {
    throw new HttpError(
      400,
      'Add your full name to your profile before ordering.',
    );
  }

  const orderId = crypto.randomUUID().replace(/-/g, '');
  const orderPath =
    `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)` +
    `/documents/orders/${orderId}`;
  const fields: Record<string, unknown> = {
    user_id: { stringValue: user.uid },
    customer_name: { stringValue: customerName },
    customer_email: {
      stringValue:
        (typeof profile.email === 'string' && profile.email) || user.email,
    },
    customer_phone: {
      stringValue: typeof profile.phone === 'string' ? profile.phone : '',
    },
    customer_address: {
      stringValue: typeof profile.address === 'string' ? profile.address : '',
    },
    order_number: { stringValue: orderId },
    items: {
      arrayValue: {
        values: pricedItems.map((item) => ({
          mapValue: {
            fields: {
              item_id: { stringValue: item.item_id },
              name: { stringValue: item.name },
              price: { doubleValue: item.price },
              quantity: { integerValue: String(item.quantity) },
            },
          },
        })),
      },
    },
    total_amount: { doubleValue: totalCents / 100 },
    pickup_notes: { stringValue: body.pickupNote },
    payment_method: { stringValue: 'cash_on_pickup' },
    status: { stringValue: 'pending' },
    payment_status: { stringValue: 'pending' },
  };
  const commitResponse = await firestoreFetch(
    `${documentsBase}:commit`,
    accessToken,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        writes: [
          {
            update: { name: orderPath, fields },
            updateTransforms: [
              { fieldPath: 'created_at', setToServerValue: 'REQUEST_TIME' },
              { fieldPath: 'updated_at', setToServerValue: 'REQUEST_TIME' },
            ],
            currentDocument: { exists: false },
          },
        ],
      }),
    },
  );
  if (!commitResponse.ok) {
    const responseBody: unknown = await commitResponse.json().catch(() => null);
    const firestoreError =
      isRecord(responseBody) && isRecord(responseBody.error)
        ? responseBody.error
        : {};
    const code =
      typeof firestoreError.status === 'string'
        ? firestoreError.status
        : undefined;
    const message =
      typeof firestoreError.message === 'string'
        ? firestoreError.message
        : undefined;

    console.error('Firestore order commit failed.', {
      httpStatus: commitResponse.status,
      code,
      message,
    });
    throw new HttpError(
      503,
      `Firestore could not save the order (HTTP ${commitResponse.status}` +
        `${code ? ` ${code}` : ''}).`,
    );
  }

  return { orderId, total: totalCents / 100 };
}

async function readOrderRequest(
  request: Request,
): Promise<{
  items: unknown;
  expectedTotal: number;
  pickupNote: string;
}> {
  if (!request.headers.get('Content-Type')?.includes('application/json')) {
    throw new HttpError(415, 'Send order details as JSON.');
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    throw new HttpError(400, 'The order request is not valid JSON.');
  }
  if (!isRecord(body)) {
    throw new HttpError(400, 'The order request is invalid.');
  }
  if (
    typeof body.expectedTotal !== 'number' ||
    !Number.isFinite(body.expectedTotal) ||
    body.expectedTotal < 0
  ) {
    throw new HttpError(400, 'The cart total is invalid.');
  }
  if (typeof body.pickupNote !== 'string' || body.pickupNote.length > 500) {
    throw new HttpError(400, 'Pickup notes must be 500 characters or fewer.');
  }
  return {
    items: body.items,
    expectedTotal: body.expectedTotal,
    pickupNote: body.pickupNote.trim(),
  };
}

function normalizeOrderItems(rawItems: unknown): RequestedOrderItem[] {
  if (!Array.isArray(rawItems) || rawItems.length === 0) {
    throw new HttpError(400, 'Add at least one item to your order.');
  }
  if (rawItems.length > 50) {
    throw new HttpError(400, 'An order can contain at most 50 different items.');
  }

  const seenItemIds = new Set<string>();
  return rawItems.map((rawItem) => {
    if (!isRecord(rawItem)) {
      throw new HttpError(400, 'An order item is invalid.');
    }
    const itemId = rawItem.itemId;
    const quantity = rawItem.quantity;
    if (
      typeof itemId !== 'string' ||
      itemId.trim().length === 0 ||
      itemId.length > 150 ||
      itemId.includes('/')
    ) {
      throw new HttpError(400, 'An order item has an invalid menu item ID.');
    }
    if (
      typeof quantity !== 'number' ||
      !Number.isInteger(quantity) ||
      quantity < 1 ||
      quantity > 99
    ) {
      throw new HttpError(400, 'Item quantities must be between 1 and 99.');
    }
    if (seenItemIds.has(itemId)) {
      throw new HttpError(
        400,
        'Each menu item can only appear once in the order.',
      );
    }
    seenItemIds.add(itemId);
    return { itemId, quantity };
  });
}

async function getMenuItems(
  documentsBase: string,
  projectId: string,
  accessToken: string,
  items: RequestedOrderItem[],
): Promise<Map<string, Record<string, unknown>>> {
  const response = await firestoreFetch(`${documentsBase}:batchGet`, accessToken, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      documents: items.map(
        ({ itemId }) =>
          `projects/${projectId}/databases/(default)/documents/menu_items/${encodeURIComponent(itemId)}`,
      ),
    }),
  });
  if (!response.ok) {
    throw new HttpError(503, 'Could not verify current menu items.');
  }

  const responseText = await response.text();
  let results: unknown[];
  try {
    const parsed: unknown = JSON.parse(responseText);
    results = Array.isArray(parsed) ? parsed : [parsed];
  } catch {
    try {
      results = responseText
        .split(/\r?\n/)
        .filter((line) => line.trim().length > 0)
        .map((line) => JSON.parse(line) as unknown);
    } catch {
      throw new HttpError(502, 'Firestore returned invalid menu data.');
    }
  }

  const menuItems = new Map<string, Record<string, unknown>>();
  for (const result of results) {
    if (!isRecord(result) || !isRecord(result.found)) continue;
    const document = result.found as FirestoreRestDocument;
    const resourceName = document.name;
    if (typeof resourceName !== 'string') continue;
    const encodedId = resourceName.slice(resourceName.lastIndexOf('/') + 1);
    const itemId = decodeURIComponent(encodedId);
    menuItems.set(itemId, decodeFirestoreFields(document.fields));
  }
  return menuItems;
}

function priceOrderItems(
  items: RequestedOrderItem[],
  menuItems: Map<string, Record<string, unknown>>,
): PricedOrderItem[] {
  return items.map(({ itemId, quantity }) => {
    const item = menuItems.get(itemId);
    if (!item) {
      throw new HttpError(409, 'A menu item in this cart no longer exists.');
    }
    if (item.is_available === false || item.available === false) {
      throw new HttpError(
        409,
        `${typeof item.name === 'string' ? item.name : 'A menu item'} is no longer available.`,
      );
    }
    if (
      typeof item.name !== 'string' ||
      item.name.trim().length === 0 ||
      typeof item.price !== 'number' ||
      !Number.isFinite(item.price) ||
      item.price <= 0
    ) {
      throw new HttpError(409, 'A menu item has invalid pricing.');
    }

    const discountedPrice = item.discounted_price;
    const unitPrice =
      typeof discountedPrice === 'number' &&
      Number.isFinite(discountedPrice) &&
      discountedPrice > 0 &&
      discountedPrice < item.price
        ? discountedPrice
        : item.price;
    const priceInCents = Math.round(unitPrice * 100);
    if (!Number.isSafeInteger(priceInCents) || priceInCents <= 0) {
      throw new HttpError(409, 'A menu item has invalid pricing.');
    }
    return {
      item_id: itemId,
      name: item.name.trim(),
      price: priceInCents / 100,
      quantity,
    };
  });
}

async function getFirestoreAccessToken(env: Env): Promise<string> {
  if (!env.FIREBASE_SERVICE_ACCOUNT_EMAIL || !env.FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY) {
    throw new HttpError(
      503,
      'Order placement is not configured on the Worker.',
    );
  }
  if (
    cachedServiceAccountToken &&
    cachedServiceAccountToken.expiresAt > Date.now() + 60_000
  ) {
    return cachedServiceAccountToken.accessToken;
  }
  if (serviceAccountTokenRequest) return serviceAccountTokenRequest;

  const attempt = requestFirestoreAccessToken(env);
  serviceAccountTokenRequest = attempt;
  try {
    return await attempt;
  } finally {
    if (serviceAccountTokenRequest === attempt) {
      serviceAccountTokenRequest = undefined;
    }
  }
}

async function requestFirestoreAccessToken(env: Env): Promise<string> {
  let privateKey: CryptoKey;
  try {
    privateKey = await importPKCS8(
      env.FIREBASE_SERVICE_ACCOUNT_PRIVATE_KEY.replace(/\\n/g, '\n'),
      'RS256',
    );
  } catch {
    throw new HttpError(
      503,
      'The Worker service-account key is invalid.',
    );
  }

  const now = Math.floor(Date.now() / 1000);
  const assertion = await new SignJWT({ scope: firestoreScope })
    .setProtectedHeader({ alg: 'RS256', typ: 'JWT' })
    .setIssuer(env.FIREBASE_SERVICE_ACCOUNT_EMAIL)
    .setAudience(serviceAccountTokenUrl)
    .setIssuedAt(now)
    .setExpirationTime(now + 3600)
    .sign(privateKey);
  let response: Response;
  try {
    response = await fetch(serviceAccountTokenUrl, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({
        grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
        assertion,
      }),
    });
  } catch {
    throw new HttpError(503, 'Could not authenticate with Firestore.');
  }
  if (!response.ok) {
    throw new HttpError(503, 'Could not authenticate with Firestore.');
  }
  const tokenData: unknown = await response.json();
  if (
    !isRecord(tokenData) ||
    typeof tokenData.access_token !== 'string' ||
    typeof tokenData.expires_in !== 'number'
  ) {
    throw new HttpError(502, 'Google returned an invalid access token.');
  }

  cachedServiceAccountToken = {
    accessToken: tokenData.access_token,
    expiresAt: Date.now() + tokenData.expires_in * 1000,
  };
  return tokenData.access_token;
}

async function firestoreFetch(
  url: string,
  accessToken: string,
  init: RequestInit = {},
): Promise<Response> {
  try {
    return await fetch(url, {
      ...init,
      headers: {
        ...init.headers,
        Authorization: `Bearer ${accessToken}`,
      },
    });
  } catch {
    throw new HttpError(503, 'Firestore is temporarily unavailable.');
  }
}

function decodeFirestoreFields(
  fields: Record<string, unknown> | undefined,
): Record<string, unknown> {
  if (!fields) return {};
  return Object.fromEntries(
    Object.entries(fields).map(([key, value]) => [
      key,
      decodeFirestoreValue(value),
    ]),
  );
}

function decodeFirestoreValue(value: unknown): unknown {
  if (!isRecord(value)) return null;
  if (typeof value.stringValue === 'string') return value.stringValue;
  if (typeof value.integerValue === 'string') {
    return Number(value.integerValue);
  }
  if (typeof value.doubleValue === 'number') return value.doubleValue;
  if (typeof value.booleanValue === 'boolean') return value.booleanValue;
  if (isRecord(value.mapValue)) {
    return decodeFirestoreFields(
      value.mapValue.fields as Record<string, unknown> | undefined,
    );
  }
  if (isRecord(value.arrayValue)) {
    const values = value.arrayValue.values;
    return Array.isArray(values) ? values.map(decodeFirestoreValue) : [];
  }
  return null;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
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
