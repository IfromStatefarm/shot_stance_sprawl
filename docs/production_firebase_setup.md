# Production Firebase setup

Verified December 20, 2026 in `snap-and-go-prod` for Android package
`com.snapandgo.shadowwrestling`. This records the deployed foundation; Android
publication and positive store/device verification remain separate release gates.

## Deployed and checked

| Resource | Verified state |
| --- | --- |
| Billing | Enabled on the existing billing account. |
| Firestore | Native Standard `(default)` database in `us-central1`, deletion protection and point-in-time recovery enabled. All 10 composite indexes are READY. |
| Photo storage | Default bucket `snap-and-go-prod.firebasestorage.app` in `US-CENTRAL1`, uniform bucket access and public-access prevention enabled; no public IAM binding. |
| Rules | Firestore and Storage rules deployed; cloud source matches the repository. Anonymous reads are rejected with HTTP 403. |
| Authentication | Google and email/password enabled. Email enumeration protection remains enabled. |
| Functions | All 29 Android Functions ACTIVE on Node.js 22 in `us-central1`, using the dedicated runtime identity below. Zero minimum and five maximum instances per function. |
| Callable protection | `ENFORCE_APP_CHECK=true` on deployed functions. A public entitlement request without credentials is rejected with HTTP 401. |
| Subscription events | `play-subscription-notifications` topic and its event-driven handler deployed. Play Console configuration is still required. |
| Workout reminders | Cloud Scheduler job enabled every five minutes, UTC. Delivery to a real device remains to be verified. |
| Build artifact retention | Existing one-day Functions build-artifact cleanup policy preserved. |

## Runtime permissions

`snap-go-runtime@snap-and-go-prod.iam.gserviceaccount.com` has these project roles:

- `roles/datastore.user` for application data.
- `roles/firebaseauth.admin` for account deletion.
- `roles/cloudmessaging.editor` for push delivery.
- `roles/eventarc.eventReceiver` for event triggers.

It has `roles/storage.objectAdmin` only on the app photo bucket. No user-managed
service-account key exists. The previous default compute identity's Editor role
was preserved because other project services/builds may use it; app Functions
now run under the limited identity.

## Repeatable deployments

From `backend/`, after authenticating the production administrator:

```sh
npm --prefix functions ci
npm --prefix functions run check
npm --prefix functions test
firebase deploy --only "functions,firestore,storage" --project snap-and-go-prod --non-interactive
```

The production project dotenv file contains non-secret configuration, including
the explicit runtime account, app identifiers, Android-only billing selection,
and reminder flag. `index.js` loads the selected project's file before export
discovery because Firebase CLI injects user dotenv values after discovering
exports. Existing process environment values keep precedence. Avoid inherited
feature-flag overrides when deploying.

Android production omits Apple secret bindings and the Apple notification
endpoint. Apple purchase attempts fail closed. Before an iOS launch, enable
Apple billing and supply real App Store credentials and numeric app ID.

## Verification and remaining release gates

Backend syntax/configuration checks, 29 unit tests, and all 16 emulator
integration tests passed, covering owner access, server-only writes, account
export/deletion, badges, and team/photo lifecycle. The discovery regression
starts a fresh process with only the target project ID and verifies Android
exports, runtime/scaling selection, and absence of Apple secret bindings.

Production checks verified live resource metadata, runtime roles, deployed rule
contents, index readiness, and unauthenticated-access denial. These checks do
not establish successful authenticated production workflows, push receipt, or
store purchases.

1. Create/verify the Google Play developer account and app. Register the Play
   App Signing SHA-256 fingerprint in Firebase and link Play Integrity to this
   cloud project. Use a Play internal-test installation to verify real App
   Check tokens and connected sign-in/team/export/deletion flows.
2. Configure `snap_go_pro_monthly` with the monthly/annual base plans and trial/
   founding offers in [membership pricing](membership_pricing.md), license testers, and runtime
   account app access in Play Console. Grant Google's Play notification identity
   Publisher on the single notification topic and configure RTDN in Play.
   Then test purchase, restore, cancellation/refund, and entitlement updates.
3. Firestore/Storage App Check enforcement is not enabled yet. Keep callable
   enforcement on, review legitimate traffic, and enable the remaining product
   enforcement after successful attestation. Do not register production debug
   tokens or weaken the provider to accommodate sideloaded testing.
4. Verify real push delivery, reconcile public privacy/terms/deletion pages,
   and complete Play listing and app-content requirements.
5. Select a monthly billing-alert amount. No new budget was created while the
   amount was awaiting the owner's answer. Alerts do not cap spending; the
   five-instance limit is per function, not an overall project spending cap.

App Check rollout follows [Firebase's enforcement guidance](https://firebase.google.com/docs/app-check/enable-enforcement).
Play-only registration and attestation requirements are described in the
[Play Integrity provider guide](https://firebase.google.com/docs/app-check/android/play-integrity-provider).
