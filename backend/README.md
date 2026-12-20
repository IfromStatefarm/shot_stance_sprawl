# Firebase backend

This directory is the Firebase deployment root. It owns `firebase.json`,
`.firebaserc`, Firestore rules/indexes, Storage rules, and `functions/`.
The Flutter app is built independently from `../frontend/`.

## Install and verify

Use Node.js 22. From this directory:

```sh
npm --prefix functions ci
npm --prefix functions run check
npm --prefix functions test
```

Install Firebase CLI and a Java runtime for emulator commands. Then run:

```sh
cp functions/.secret.local.example functions/.secret.local
npm --prefix functions run test:integration
npm --prefix functions run serve
```

Before using the Functions emulator, copy `functions/.secret.local.example` to
`functions/.secret.local`. Its fake store credentials are only for local tests;
the generated `.secret.local` is ignored by Git.

The integration command runs the rules, badges, account-data, and team suites.
The emulator project is `demo-snap-and-go`; no production deployment is involved.
Start the app from `../frontend/` with the dev flavor and
`--dart-define=USE_FIREBASE_EMULATORS=true`.

## Deploy

Run these commands from this directory, explicitly choosing the environment:

```sh
firebase deploy --only "functions,firestore,storage" --project dev
```

After device verification and production console setup:

```sh
firebase deploy --only "functions,firestore,storage" --project prod
```

Signing keys and store uploads belong to the frontend release process. Firebase
secrets remain in Secret Manager; local overrides and emulator state are ignored.
Preserve API and schema compatibility with installed app versions when deploying.

See [Functions operations](functions/README.md),
[App Check rollout](../docs/app_check_rollout.md),
[account authentication](../docs/account_authentication.md), and
[Firebase environments](../docs/firebase_environments.md).

Production uses a keyless `snap-go-runtime` service account, zero warm instances,
and at most five instances per function. Callable App Check remains enforced.
The Android configuration excludes unused Apple secret bindings; enable and
configure Apple billing explicitly when preparing an iOS release.

See [deployed production setup](../docs/production_firebase_setup.md) for verified resources and remaining Play release gates.
