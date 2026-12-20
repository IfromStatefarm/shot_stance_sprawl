# Publishing and project separation

## Project ownership

The publishing copy uses one repository so an app change and the corresponding
server change can be reviewed together. Flutter and Firebase have separate
working directories, dependencies, tests, outputs, and release commands.

| Previous repository path | New repository path |
| --- | --- |
| `lib/`, `assets/`, `test/`, `pubspec.yaml` | `frontend/lib/`, `frontend/assets/`, `frontend/test/`, `frontend/pubspec.yaml` |
| `android/`, `ios/`, desktop platform projects, `web/` | Same directories under `frontend/` |
| `firebase/environments/` | `frontend/firebase/environments/` (native client configuration) |
| `functions/` | `backend/functions/` |
| `firebase.json`, `.firebaserc`, Firestore/Storage rules and indexes | Same files under `backend/` |
| `docs/` | `docs/` (shared) |

Open `frontend/` as the Flutter project in Android Studio or VS Code. Run
Firebase CLI from `backend/`. Existing saved terminal tasks and IDE run
configurations must use these new working directories.

The refactor keeps the app ID `com.snapandgo.shadowwrestling`, dev/prod Firebase
project IDs, callable names, document schemas, and emulator ports. No service is
deployed and no store release is submitted by changing the directory layout.
The original checkout and its uncommitted source changes are preserved; the
copy includes those changes in a snapshot commit before the layout commit.

## Android release sequence

1. In `backend/functions/`, run `npm ci`, `npm run check`, `npm test`, and
   `npm run test:integration`. Deploy to the dev project from `backend/` and
   verify the connected app before selecting production.
2. Confirm production Authentication, Storage, Play Integrity/App Check,
   Google Play purchase verification access, and subscription notifications.
   Follow [App Check rollout](app_check_rollout.md) and [Functions operations](../backend/functions/README.md).
3. In `frontend/`, run `flutter pub get`, `flutter analyze`, and `flutter test`.
4. Build `flutter build appbundle --flavor prod --release` with the intended
   `--build-name` and an unused `--build-number`; verify the upload certificate.
   Keys remain in the existing external locations described in
   `android_release_signing.md`.
5. Upload `frontend/build/app/outputs/bundle/prodRelease/app-prod-release.aab`
   to Google Play internal testing. Verify clean-install age selection,
   workouts/audio, recording/export, Google sign-in, team sharing, push,
   subscription purchase/restore, and account export/deletion on real devices.
6. Verify public privacy, terms, and account-deletion URLs, store assets,
   content rating, target audience, reviewer access, and Data Safety entries.
   Follow `store_privacy_disclosures.md` and the account's Play Console release
   requirements before requesting production review.

Passing source tests does not verify store purchases, Play Integrity, native
camera/audio behavior, production credentials, or console declarations.
Windows can verify Flutter tests and Android builds; iOS archive validation
still requires macOS/Xcode.

## Compatibility and rollback

Deploy server changes compatible with existing clients before publishing an app
that needs them. Retain old callable entry points and supported document fields
until installed clients have migrated. A backend rollback and a store release
are separate operations. This layout does not require a Firebase data migration.
