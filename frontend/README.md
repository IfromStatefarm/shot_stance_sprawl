# Flutter frontend

Run Flutter commands from this directory. The complete app and its native
projects stay together so Android Gradle, CocoaPods, Flutter assets, and relative
native Firebase paths keep their existing layout.

```sh
flutter pub get
flutter analyze
flutter test
flutter run --flavor dev
```

For a production Play Store bundle:

```sh
flutter build appbundle --flavor prod --release --build-name=1.0.0 --build-number=1
```

Choose an unused build number for every upload. Output:
`build/app/outputs/bundle/prodRelease/app-prod-release.aab`.

Firebase configuration under `android/app/src/` and `firebase/environments/`
identifies the remote services; it is client build input, not backend source.
Never add service-account credentials or upload-key passwords to this directory.

The emulator settings in `lib/core/firebase_bootstrap.dart` match
[`../backend/firebase.json`](../backend/firebase.json). Start the emulators from
the backend and pass `--dart-define=USE_FIREBASE_EMULATORS=true` to a dev run.

See [Android signing](../docs/android_release_signing.md),
[iOS release](../docs/ios_release.md), and
[Firebase environments](../docs/firebase_environments.md).
