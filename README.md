# CanteenGo

CanteenGo is a Flutter application for students and staff. It uses Firebase
Authentication, Cloud Firestore, and a Cloudflare Worker for secure image
uploads to ImageKit.

## Author's
- Ronnie Dexisne
- Joshua De Guzman
- John Wayne Lorda
- Zeus Xycris Mostoles

> **Login note:** If a command asks for a Google/Firebase login, sign in using
> the your own authorized Google account. Do not use Ronnie Dexisne's
> account or another teammate's account.

> **Troubleshooting:** If Firebase login or deployment does not work, ask an AI
> ai agent what is wrong and provide the full error message, the command that
> failed, and whether Ronnie Dexisne has added the account in **Users and
> permissions**.

## Requirements

Install these tools before setting up the project:

- Flutter SDK
- Android Studio and an Android emulator or a physical Android device
- Node.js and npm
- Firebase CLI
- Cloudflare Wrangler
- An ImageKit account with a private key

Check the required tools:

```powershell
flutter doctor
flutter --version
node --version
npm --version
firebase --version
npx wrangler --version
```

Install Firebase CLI and Wrangler if they are missing:

```powershell
npm install -g firebase-tools
npm install -g wrangler
```

## Get the project

```powershell
git clone https://github.com/Ronnie63/final_4-members.git
cd final_4-members
flutter pub get
```

Run the dependency command from the repository root.

## Firebase setup

The project uses Firebase project `canteengoappfiredb`. Sign in and select the
project before deploying Firebase configuration:

```powershell
firebase login
firebase use canteengoappfiredb
```

**Who needs Firebase access:**

- **Teammates deploying the Firestore rules:** log in with their own Google
  account using `firebase login`, after Ronnie Dexisne has added that account
  to project `canteengoappfiredb` under **Project settings → Users and
  permissions**.
- **Teammates only running or testing the app:** no Firebase CLI login is
  required. The app connects using `android/app/google-services.json`.
- **Teammates updating authentication settings:** do not change Firebase
  Authentication settings unless Ronnie Dexisne or another authorized Firebase
  member assigned that work to them.

If the group has not yet created the project alias, select it by project ID:

```powershell
firebase use --add canteengoappfiredb
```

Complete these settings in the Firebase Console:

1. Open **Authentication → Sign-in method**.
2. Enable **Email/Password**.
3. Open **Firestore Database** and create a database if it does not exist.

Firebase Storage is not required for the current image upload flow because
profile and menu images are uploaded through the Cloudflare Worker to ImageKit.
Do not enable or configure Firebase Storage unless it is added to the app later.

The Android Firebase configuration is stored in
`android/app/google-services.json`. Do not publish API keys or private keys
outside the project's normal Firebase configuration.

## Deploy Firebase rules

Deploy the Firestore rules from the repository root:

```powershell
firebase.cmd deploy --only firestore:rules --project canteengoappfiredb
```

To deploy the rules through Firebase Hosting later, the hosting target must
first be configured. This project currently has no web hosting configuration.

Email/password authentication does not require a Cloud Function.

## Set up the image upload Worker

The Worker is in `imagekit-worker/`. It validates Firebase ID tokens, allows
only staff users to upload menu images, and sends profile/menu images to
ImageKit.

**Who needs Cloudflare access:**

- **Teammates deploying or changing the Worker:** use their own Cloudflare
  account with `npx wrangler login`. Ask **Ronnie Dexisne** to invite that
  account to the Cloudflare account or Worker project and grant deployment
  permissions before using the deploy command.
- **Teammates only running or testing the Flutter app:** do not log in to
  Cloudflare and do not need the ImageKit private key. Use the already-deployed
  Worker URL in `IMAGE_UPLOAD_WORKER_URL`.
- **Only Ronnie Dexisne or an authorized maintainer** should set or replace the
  `IMAGEKIT_PRIVATE_KEY` secret. Never ask teammates to share or commit the
  private key.

Install Worker dependencies:

```powershell
cd imagekit-worker
npm install
```

Sign in to Cloudflare:

```powershell
npx wrangler login
```

Set the ImageKit private key as a secret:

```powershell
npx wrangler secret put IMAGEKIT_PRIVATE_KEY
```

Enter the private key when Wrangler asks for a value. Do not place the private
key in `wrangler.jsonc`, commit it to Git, or share it in chat.

Check and deploy the Worker:

```powershell
npm run typecheck
npm run deploy
```

After deployment, Wrangler prints a Worker URL similar to:

```text
https://canteengo-image-upload.<account-subdomain>.workers.dev
```

Verify the health endpoint:

```powershell
Invoke-WebRequest -Uri "https://canteengo-image-upload.<account-subdomain>.workers.dev/health"
```

Replace `<account-subdomain>` with the actual subdomain printed by Wrangler.

To run the Worker locally:

```powershell
npm run dev
```

Local secrets can be supplied to a dev session through Wrangler prompts or a
local `.dev.vars` file. Do not commit `.dev.vars`.

## Run the Flutter app

Return to the repository root and start the app on a connected Android device
or emulator:

```powershell
cd ..
flutter pub get
flutter run
```

Image uploads require the deployed Worker URL. Run with the URL as a Dart
define:

```powershell
flutter run --dart-define=IMAGE_UPLOAD_WORKER_URL=https://canteengo-image-upload.<account-subdomain>.workers.dev
```

Replace the URL with the real Worker URL printed by `wrangler deploy`. The
`--dart-define` value is required whenever image upload is tested.

If dependencies or generated Android files need to be refreshed:

```powershell
flutter clean
flutter pub get
```

## Build an Android APK

Build a release APK:

```powershell
flutter build apk --release --dart-define=IMAGE_UPLOAD_WORKER_URL=https://canteengo-image-upload.<account-subdomain>.workers.dev
```

The APK will be written to:

```text
build/app/outputs/flutter-apk/app-release.apk
```

For a single-device test APK:

```powershell
flutter build apk --debug --dart-define=IMAGE_UPLOAD_WORKER_URL=https://canteengo-image-upload.<account-subdomain>.workers.dev
flutter install
```

## Deploy updates

After changing Flutter code:

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release --dart-define=IMAGE_UPLOAD_WORKER_URL=https://canteengo-image-upload.<account-subdomain>.workers.dev
```

After changing Firestore rules:

```powershell
firebase.cmd deploy --only firestore:rules --project canteengoappfiredb
```

After changing the Cloudflare Worker:

```powershell
cd imagekit-worker
npm run typecheck
npm run deploy
```

After changing the ImageKit secret:

```powershell
npx wrangler secret put IMAGEKIT_PRIVATE_KEY
```
