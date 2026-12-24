# Membership pricing and Play configuration

Approved US launch prices, December 20, 2026:

| Choice | Price and billing terms | Copy |
| --- | --- | --- |
| Monthly membership | $6.99/month, auto-renewing | For casual and seasonal wrestlers. |
| Annual membership | 7 days free for eligible new members, then $39.99/year | Save 52% versus twelve $6.99 payments. About $3.33/month, billed annually. All premium features; year-round training. |
| Founding member offer | $29.99 for the first year, then $39.99/year, auto-renewing | Launch special. Renewal terms appear beside the price and before checkout. |

The trial applies to standard annual membership. The founding offer has no
separate trial. All three provide the same premium entitlement.

## Subscription screen

The dark subscription sheet uses the supplied Snap & Go Wrestling Coach photo
as its hero, with these benefits above the plans: unlimited shadow wrestling
workouts, every challenge and achievement, a customizable personal training
routine, and season-long progress tracking.

Annual membership is the primary choice with the savings badge, monthly
equivalent, eligible 7-day trial CTA, and annual renewal disclosure. Monthly
membership is a secondary button. “Continue with limited free access” dismisses
the sheet without starting checkout or granting premium access. An eligible
founding offer remains available in a secondary expandable section, with its
first-year and renewal terms. Restore, terms, privacy, and close controls remain
available. The photo is bundled locally; English, Spanish, and Russian copy and
large-text layouts are supported.

## Android store catalog

Keep the existing product ID `snap_go_pro_monthly`. Its legacy identifier is
internal; name the customer-facing subscription **Snap & Go Coach Mode**. A
Play subscription supports multiple billing periods through base plans, so
changing the entitlement ID or deploying new verification code is unnecessary.

| Base plan | Offer ID | Required pricing phases |
| --- | --- | --- |
| `monthly` | none | $6.99 USD, P1M, infinite recurring |
| `annual` | none | $39.99 USD, P1Y, infinite recurring |
| `annual` | `annual-trial` | $0 for P7D, one trial; then $39.99 USD/P1Y, infinite recurring |
| `annual` | `founding-member` | $29.99 USD/P1Y, one billing cycle; then $39.99 USD/P1Y, infinite recurring |

Configure trial eligibility for new subscribers with no prior subscription in
this app. Use the same new-subscriber eligibility for the founding offer during
launch, activate it only while the launch promotion is open, and deactivate it
for new purchases when the offer ends. Existing members renew on the annual
base plan after the introductory year. Offer availability and regional prices
must be configured in Play Console; app-side copy does not set store prices.

The client selects only recognized base-plan/offer IDs with matching billing
phases and sends that exact eligible offer token to checkout. An eligible trial
is preferred for standard annual membership; otherwise the annual base plan
shows its price without a trial claim. Missing/malformed founding offers remain
hidden, with no substitution of the regular annual or monthly plan. Pending
or active memberships cannot start another purchase through this selector.

The recurring annual price comes from the final pricing phase, not the free
trial's first price. Local store prices and eligibility are authoritative;
local savings are computed only for matching currencies. Where store products
are unavailable, reference prices are explicitly labeled USD and checkout is
disabled. Server verification and account binding remain unchanged for every
base plan, offer, restore, expiry, and notification.

## Release verification

The Play developer account/app has not yet been created. No live subscription
prices, offers, or paid transactions have been configured or tested. Once the
account/app exists, create and activate this catalog, set signing/Integrity and
server access, and test with Play license testers:

- Monthly charge/renewal and annual full-price purchase for trial-ineligible users.
- Eligible 7-day trial, cancellation before billing, and annual renewal disclosure.
- Founding introductory year and renewal to the normal annual base plan.
- Offer-ineligible/expired promotion, canceled checkout, pending payment,
  restore/account binding, refund/revocation, and entitlement refresh via RTDN.
- Verify all displayed local prices and recurring totals against the store sheet.

Annual and founding offers are implemented for Android. The existing Apple
product remains monthly; configure separate annual Apple products and matching
server allowlists/introductory-offer behavior before enabling these on iOS.
Repository terms are updated as a draft; public policy pages still need their
separate publishing/reconciliation step. Rebuild and verify the signed APK/AAB
after pricing-selector changes before distribution. Older test builds choose
the first product variant and must not be used to test the multi-plan catalog.

See [Google Play subscription concepts](https://developer.android.com/google/play/billing/subscriptions)
and [Flutter store offer selection](https://pub.dev/packages/in_app_purchase).

Local validation: static analysis is clean and the full Flutter suite passed
206 tests. Membership regression coverage includes exact offer-token selection,
annual recurring price versus trial price, first-year versus renewal pricing,
ineligible/malformed offers, currency-safe savings, age gating, the free-access exit, and narrow-screen
layout with 2x text in English, Spanish, and Russian. Store eligibility and paid
transactions still require the internal-test scenarios above.
