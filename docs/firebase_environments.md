# Firebase environments

Snap & Go uses `snap-and-go-dev` for development and `snap-and-go-prod` for
production. Both register app ID `com.snapandgo.shadowwrestling`.

The Flutter app lives in `frontend/`; Firebase deployments and emulators are
configured in `backend/`. Native Firebase JSON/plist files remain with the app
because they are packaged into the client, rather than deployed as server code.

## App builds (working directory: `frontend/`)

```sh
flutter run --flavor dev
flutter build appbundle --flavor prod --release
```

Android selects `android/app/src/dev/google-services.json` or
`android/app/src/prod/google-services.json`. Gradle validates the selected
project ID. Never add a shared service file directly under `android/app/`.

iOS uses the standard Runner scheme. Debug/profile packages
`firebase/environments/dev/GoogleService-Info.plist`; release packages the prod
file. The Xcode phase validates and copies the selected plist. From `frontend/`
on a Mac:

```sh
flutter build ipa --release --dart-define=FIREBASE_ENV=prod
```

Flutter's native `appFlavor` takes priority over `FIREBASE_ENV`. Startup checks
that the native project matches the selected environment. Production builds do
not enable emulators, even if the emulator Dart define is supplied.

## Emulators (working directory: `backend/`)

```sh
firebase emulators:start --project dev --only auth,firestore,functions,storage
```

For isolated automated integration tests, run `npm run test:integration` from
`backend/functions/`; the scripts explicitly select `demo-snap-and-go`.

In a second terminal, from `frontend/`:

```sh
flutter run --flavor dev --dart-define=USE_FIREBASE_EMULATORS=true
```

Android emulators use `10.0.2.2`; other platforms use `127.0.0.1`. A physical
device can set `--dart-define=FIREBASE_EMULATOR_HOST=192.168.1.10` to a reachable
development machine. Ports match `backend/firebase.json`.

Development uses App Check debug providers. Register printed debug tokens only
in the development Firebase project. A registered token can be passed through
`--dart-define=FIREBASE_APP_CHECK_DEBUG_TOKEN=...` without committing it.
Production Android uses Play Integrity; production Apple uses App Attest with
DeviceCheck fallback.

## Regenerate native client configuration

Run these commands from `frontend/` after changing a Firebase app registration:

```sh
flutterfire configure --yes --project=snap-and-go-dev --platforms=android,ios --android-package-name=com.snapandgo.shadowwrestling --ios-bundle-id=com.snapandgo.shadowwrestling --out=lib/firebase_options_dev.dart --android-out=android/app/src/dev/google-services.json --ios-out=firebase/environments/dev/GoogleService-Info.plist
flutterfire configure --yes --project=snap-and-go-prod --platforms=android,ios --android-package-name=com.snapandgo.shadowwrestling --ios-bundle-id=com.snapandgo.shadowwrestling --out=lib/firebase_options_prod.dart --android-out=android/app/src/prod/google-services.json --ios-out=firebase/environments/prod/GoogleService-Info.plist
```

## Backend deployments (working directory: `backend/`)

`backend/.firebaserc` defines `dev` and `prod`. Always pass the intended alias:

```sh
firebase deploy --only "functions,firestore,storage" --project dev
```

Production callables fail closed for App Check; the predeploy check verifies
`backend/functions/.env.snap-and-go-prod` has `ENFORCE_APP_CHECK=true`.
Follow [App Check rollout](app_check_rollout.md) before production deployment.
Confirm client and Functions configurations use the same default Storage bucket
for team photos, and deploy Storage rules with Firestore rules and Functions.

Verified production resources and remaining release gates are recorded in [production Firebase setup](production_firebase_setup.md).
