# Consolidated app 1.1.0 (build 2)

The current testing update is **1.1.1 (build 3)**. It adds onboarding state
search by full name or postal abbreviation, with the full scrollable list
available when the search is empty.

This version combines the current `codex/separate-frontend-backend` app with
the settings, drill timing, review, and team-licensing changes from
`codex/team-licensing-submit`. The frontend remains in `frontend/` and Firebase
remains in `backend/`; both are parts of this one application.

Included behavior:

- Snap & Go branding, splash artwork, workout watermark, and video-stop fixes.
- Focused Setup categories and the latest individual membership page, including
  monthly, annual, eligible trial, and founding-offer choices.
- A team-package link from both Setup > Coach Mode and the membership page.
- Annual team packages for 15, 30, 50, and 100 wrestlers at $199, $349, $499,
  and $799. Team codes, licensed capacity, and creator-only member removal.
- Easy pauses of 2–5 seconds, Medium 2–4, Hard 1.5–3, and Dan Gable 1.5.
  Pauses start after each callout audio completes. Dan Gable needs Coach Mode.
- Framed processing video and readable empty-review copy.
- Existing badge, progress, localization, onboarding, and account features.

Android development uses the established Android-only billing configuration.
Apple purchase requests fail closed until Apple billing is configured. Store
products and credentials must exist before paid checkout can activate a
license. No test build or displayed price grants paid access by itself.

Build the connected Samsung's development package from `frontend/`:

```sh
flutter build apk --profile --flavor dev --target-platform android-arm64
python ../scripts/verify_android_release_artifact.py build/app/outputs/flutter-apk/app-dev-profile.apk --flavor dev --mode profile
```

The APK is `frontend/build/app/outputs/flutter-apk/app-dev-profile.apk`.
Install with `adb install -r` only after checking the signing identity. Never
uninstall an existing app automatically to handle a signature mismatch.

This local testing version does not publish a Play Store or App Store release.
See `publishing.md`, `membership_pricing.md`, and `team_licensing.md` for the
remaining publishing and store-catalog setup.
