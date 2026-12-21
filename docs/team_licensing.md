# Team licensing

Setup > Coach Mode now includes **View team packages**. Packages are annual,
auto-renewing store subscriptions. USD prices are $199 / 15 wrestlers,
$349 / 30, $499 / 50, and $799 / 100. The coach is included without consuming
a wrestler seat. The app shows the store's localized price at purchase time.

## Store configuration required before live checkout

Create and activate these annual subscription products in both Google Play
Console and App Store Connect, with the indicated USD annual prices:

| Product ID | Wrestler seats | USD/year |
| --- | ---: | ---: |
| `snap_go_team_15_annual` | 15 | 199 |
| `snap_go_team_30_annual` | 30 | 349 |
| `snap_go_team_50_annual` | 50 | 499 |
| `snap_go_team_100_annual` | 100 | 799 |

Use a subscription group for the team packages on Apple. Configure the annual
billing period, availability, localized descriptions, tax settings, and test
accounts in each store. Existing purchase verification credentials and store
notification endpoints are reused. No team access is granted from a client
boolean, a displayed price, or an unverified transaction. Missing store products
remain unavailable rather than starting a simulated purchase. Active paid
packages must be managed through the store before another package is purchased.

## Server behavior

Deploy the updated Functions and Firestore rules to the selected environment.
The functions `verifySubscriptionPurchase` and `getSubscriptionEntitlement`
support the annual products alongside the existing individual monthly product.
`teamLicenses/{ownerUid}` stores the server-verified owner license. A safe license
projection on the owned team supplies capacity and status for the UI. The team
code is redeemed by joining the team; no separate player purchase is required.

Joining a licensed team checks capacity transactionally, excluding the coach.
The member's entitlement requires current membership, a current roster entry,
an active team, an active unexpired team license, and the owner's authoritative
active unexpired license. Refund/revocation notifications update the license;
client membership and license listeners trigger access refreshes, and the client
also clears access at the verified expiry. A personal subscription continues
independently if team access ends.

If an existing roster exceeds the purchased capacity, the paid license is held
with `capacity_exceeded` on the team. Team access activates after the coach
reduces the roster to fit. No additional wrestlers are covered beyond capacity.

**Manage members** opens a separate page. An overflow menu offers removal with
confirmation. `removeTeamMember` authorizes only the current creator, removes
both membership records, revokes team access, and blocks code-based rejoining.
The collapsed **Removed members** list lets the creator allow rejoining through
`allowTeamMemberRejoin`. Coaches cannot remove themselves. Deleting a team
removes its roster and access code; it does not cancel a paid store subscription.

## Validation

- Flutter, from `frontend/`: `flutter test test/team_licensing_test.dart`
- Server units, from the repository root: `npm --prefix backend/functions test`
- Licensing transactions: `npm --prefix backend/functions run test:team-licenses`
- Existing team/photo/callable integration: `npm --prefix backend/functions run test:team`
- Firestore access controls: `npm --prefix backend/functions run test:rules`

Physical-device installation must use `adb install -r` after verifying signing
certificates match. Do not use an installer that silently uninstalls on a signing
mismatch. Store purchases require sandbox/test products and are separate from
navigation and layout checks.

The development build was installed on the connected Samsung SM-A536V with a
matching signing certificate. Setup > Coach Mode > View team packages was
checked on the phone, including all four price cards and scrolling through the
access explanation. Live checkout was unavailable because the store products
have not been configured. Membership, expiry, capacity, removal, and rejoin
behavior were validated against the Firebase emulators.
