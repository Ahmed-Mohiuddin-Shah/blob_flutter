# BLOB for Android and iOS

The member app for BLOB: browse, make, remix, collect and print stickers, and send them to WhatsApp. Admin tools stay on the website.

## Run

1. Fill `.env` (`DEV_…` and `PROD_…` keys, see `docs/flutter/architecture.md`).
2. Until `blob_editor` 0.2.0 is on pub.dev, create `pubspec_overrides.yaml` as described there under *Editor*.
3. `flutter pub get`
4. `flutter run --flavor dev`

After changing models, assets or tables: `dart run build_runner build --delete-conflicting-outputs`. After changing `lib/l10n/*.arb`: `flutter gen-l10n`.

## Check

`flutter analyze` and `flutter test`.

## Read more

- `PRODUCT.md`, `DESIGN.md`: who it is for and how it looks
- `docs/flutter/requirements.md`: what it does
- `docs/flutter/architecture.md`: how it is built
- `docs/flutter/api-contract.md`: the HTTP API
