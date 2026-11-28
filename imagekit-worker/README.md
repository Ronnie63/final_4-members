# ImageKit upload Worker

This Worker accepts authenticated profile-photo and staff menu-image uploads,
then sends the files to ImageKit. It keeps the ImageKit private key on the
server and returns an ImageKit URL to the Flutter app.

## Deploy

1. In `wrangler.jsonc`, set `name` to the Worker name you created in Cloudflare.
2. From this directory, install dependencies and sign in:

   ```powershell
   npm.cmd install
   npx.cmd wrangler login
   ```

3. Add the ImageKit **private API key** as a Worker secret:

   ```powershell
   npx.cmd wrangler secret put IMAGEKIT_PRIVATE_KEY
   ```

   Paste the private key only into the terminal prompt. Do not put it in
   `wrangler.jsonc`, Flutter, or source control.

4. Deploy and copy the URL printed by Wrangler:

   ```powershell
   npm.cmd run deploy
   ```

The Worker URL is the base `https://...workers.dev` address. The Flutter app
adds `/upload/profile` or `/upload/menu`. Check the deployed Worker with
`GET /health`; it should return `{"status":"ok"}`.

## Configure Flutter

Pass the Worker base URL to Flutter when running or building:

```powershell
flutter run --dart-define=IMAGE_UPLOAD_WORKER_URL=https://YOUR-WORKER.YOUR-SUBDOMAIN.workers.dev
```

The ImageKit URL endpoint is for displaying images; it is not the Worker URL.
The Worker stores profile images in `canteengo-user-profiles` and menu images
in `canteengo-menu-items`. Change those folder names in `wrangler.jsonc` if
needed.

## Authorization

All upload requests require a valid Firebase ID token. Menu uploads also read
`users/{uid}` through Firestore and require `role == "staff"`. The signed-in
user must be allowed to read their own user document by Firestore rules.
