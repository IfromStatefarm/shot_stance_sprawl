# Achievement artwork

> Run app commands from `frontend/`. App file paths below are relative to
> `frontend/`; shared documentation remains in the repository-root `docs/`.

Artwork is bundled locally in `assets/images/badges/` and mapped to existing
achievement IDs in `lib/features/badges/data/badge_artwork_catalog.dart`.
The app's badge catalog remains the source of truth for names, tiers, targets,
and unlock rules. Artwork never changes saved achievement progress.

## Locked badge and fallback

The shared locked badge is `assets/images/badges/locked.png`, copied unchanged
from `Locked.Default.Badge.png` (1254 x 1254 PNG, 2,856,984 bytes).
It is used for locked badges (including secrets), while earned images load,
for achievements without artwork, and whenever image loading or decoding fails.
A dark shield and lock drawn by Flutter handle a missing or damaged fallback
image and appear while the fallback itself loads. The square artwork fits inside
the existing badge spaces without stretching or cropping. The asset directory is
already registered; replacing this file requires rebuilding the app.

Earned artwork is requested only after `Badge.isUnlocked` is true. Cards,
details, home badge chases, workout rewards, and the latest-earned recording
banner use the same `BadgeArtwork` widget. Progression cards continue to display
the highest unlocked level from the existing progression logic.

## Imported artwork

Source: `Shot.and.Snap.Badges.zip`. Imported 141 matching images, converted to
lossless WebP at the original 400 x 300 resolution with transparency preserved.
The earned artwork totals 12,978,998 bytes (about 12.4 MiB), plus the shared locked
PNG. Duplicate copies and
older alternatives are excluded. The source ZIP remains untouched.

`badge_artwork_manifest.json` records each achievement's app tier, selected source
filename, and bundled path. Filename tier differences are intentionally ignored:
Shot Hunter remains Silver; No Days Off remains Legend. For No Days Off, the
clean Gold-named source is used because the unsuffixed version has a visible
checkerboard background. The artwork itself is preserved as supplied.

These eight existing achievements have no matching image in the ZIP and use the
shared fallback even when unlocked:

- Gas Tank Builder (`high_knees_30m`)
- First Flame (`calories_first_flame`)
- Heat Check (`calories_heat_check`)
- 1K Calorie Club (`calories_one_k_club`)
- Mat Melter (`calories_mat_melter`)
- Burning Season (`calories_burning_season`)
- Inferno (`calories_inferno`)
- Gas Tank Session (`combo_gas_tank_session`)

To supply missing artwork, save a WebP named after its achievement ID in the asset
directory and add its path to `BadgeArtworkCatalog.assetsByBadgeId`. Update the
manifest and the missing-artwork expectation in `test/badge_artwork_test.dart`.
