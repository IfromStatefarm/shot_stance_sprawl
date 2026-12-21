# Snap & Go

Shadow wrestling drill assistant, organized as one repository with independently
buildable frontend and backend projects.

The combined testing version is **1.1.0 (build 2)**. See
[included changes and device installation](docs/consolidated_version.md).

| Directory | Responsibility |
| --- | --- |
| [`frontend/`](frontend/README.md) | Flutter app, Android/iOS projects, client Firebase configuration, bundled media, and Flutter tests |
| [`backend/`](backend/README.md) | Firebase Functions, Firestore/Storage rules, indexes, emulator configuration, and server tests |
| [`docs/`](docs/) | Shared architecture, release, privacy, and operating instructions |

## Develop the app

From the repository root:

```sh
cd frontend
flutter pub get
flutter run --flavor dev
```

Local workouts do not need a running backend. Account, team, sharing, push, and
subscription features use Firebase; the app's Firebase client SDKs stay in the
frontend, while server code and access rules are owned by the backend.

## Develop the backend

In a second terminal, from the repository root:

```sh
cd backend/functions
npm ci
npm run check
npm test
cp .secret.local.example .secret.local
npm run serve
```

Before starting the Functions emulator, copy
`backend/functions/.secret.local.example` to `backend/functions/.secret.local`
for local-only fake store credentials. The emulator commands require Firebase CLI and Java. To connect the Android app
to those emulators, run this from `frontend/`:

```sh
flutter run --flavor dev --dart-define=USE_FIREBASE_EMULATORS=true
```

## Verify the split

Run `node scripts/verify_project_layout.mjs` from the repository root. GitHub
Actions independently checks the app and backend when their files change.

## Publish Android

From `frontend/`, build the signed production upload bundle:

```sh
flutter clean
flutter pub get
flutter build appbundle --flavor prod --release --build-name=1.1.0 --build-number=2
python ../scripts/verify_android_release_artifact.py build/app/outputs/bundle/prodRelease/app-prod-release.aab
```

Choose an unused build number for each Play upload. The bundle is generated at
`frontend/build/app/outputs/bundle/prodRelease/app-prod-release.aab`. Signing
material remains outside Git; see [Android signing](docs/android_release_signing.md).

Deploy backend changes separately, from `backend/`, only after testing them:

```sh
firebase deploy --only "functions,firestore,storage" --project prod
```

A store build does not deploy Firebase. A backend deployment does not publish a
store build. Keep callable names, document schemas, Firebase project IDs, and
the Android package compatible with already installed clients.

See [publishing and migration](docs/publishing.md), [Firebase environments](docs/firebase_environments.md),
[store disclosures](docs/store_privacy_disclosures.md), and [iOS release](docs/ios_release.md).

Interface languages are English, Español, and Русский, selected in **Setup > App preferences > Language**.

Verified production resources and remaining release gates are recorded in [production Firebase setup](docs/production_firebase_setup.md).
