# BLOB Flutter — architecture

Source of truth for app structure, packages, flavors, navigation, and persistence. Product rules: [`requirements.md`](requirements.md). HTTP: [`api-contract.md`](api-contract.md). UI: [`../style-guide.md`](../style-guide.md).

Structure mirrors the aqarat customer app pattern: layered `configs` / `data` / `logic` / `presentation`, Cubit-only state, static repos, FlutterGen assets, no GetIt.

## Locked stack

| Concern | Package / approach |
|---------|-------------------|
| State | `flutter_bloc` + `equatable` — **Cubit only**. Never use Flutter `setState` for app/feature state |
| Navigation | `go_router` + adaptive shell |
| HTTP | `dio` + static `abstract final class XxxRepo` |
| Prefs | `shared_preferences` |
| Tokens | `flutter_secure_storage` |
| Local SQL | **Drift** (`drift`, `drift_flutter`, `sqlite3_flutter_libs`) |
| Images | `cached_network_image` |
| Icons | Lucide SVGs from `https://lucide.dev/icons/{name}` → `assets/svgs/lucide/` → FlutterGen (**not** `lucide_icons`) |
| Auth | Zitadel PKCE via `flutter_appauth` |
| Editor | `blob_editor` **0.2.0** (needs the unpublished version, see Editor) |
| WhatsApp | `whatsapp_stickers_exporter` (Android + iOS; vendored at `packages/whatsapp_stickers_exporter` with AGP `namespace` patch) |
| Observability | `measure_flutter` + `logging` bridge |
| Env | `flutter_dotenv` — `{FLAVOR}_KEY` in one `.env` |
| Models | `json_annotation` / `json_serializable` |
| Flavors | **dev** + **prod** |

Also: `package_info_plus`, `path_provider`, `image`, `url_launcher`, `connectivity_plus`, `flutter_svg`, `build_runner`, `flutter_gen_runner`.

## Layers

```
lib/
  main.dart
  multiple_bloc_provider.dart
  configs/
    app/global/          # AppGlobals, EnvConfigs
    app/theme/           # BlobTokens (colour, gaps, corners, motion), AppTheme
    app/extensions/      # XSafeEmitMixin
    remote/api/          # ApiConfigs, TokenRefresher, feature repos
    routes/              # go_router, RouteNames, shell
    utils/               # XUtils, logger→Measure, secure_storage, device
  data/
    models/<feature>/
    local/               # Drift database + tables
    repositories/preferences/shared_prefs.dart
  logic/<feature>/       # *_cubit.dart + *_state.dart
  presentation/
    shell/               # adaptive nav shell
    <feature>/
    widgets/
  gen/                   # flutter_gen output (do not hand-edit)
  services/              # Measure, drafts, media limits, WhatsApp files
```

Feature folder names stay aligned across layers: `stickers`, `blobbers`, `prints`, `collections`, `search`, `auth`, `me`, `favourites`, `whatsapp_export`, `app_version`, `theme`, `settings`, `home`.

### Flow

UI → Cubit → Repo (HTTP) and/or SharedPrefs / Drift → emit Equatable state. Screen-scoped Cubits via `BlocProvider(create: …)`. App-wide Cubits live on `AppGlobals` and are wired in `MultipleBlocProviders`.

Repos are `abstract final class` with **static** methods returning Dart records `({T? data, ApiError? error})`. They call through `ApiCall`, which maps every failure to an `ApiError`. There is one Dio client, `ApiManager`; it sends the token whenever someone is signed in, also on public routes, so members see their own private and pending items.

Shared cubits in `logic/common/`: `PagedCubit` (cursor lists), `ItemCubit` (one loaded thing), `SubmitCubit` (one running request). `LibraryCubit` holds favourites and collection changes for the whole app.

## Adaptive navigation

Tabs: Stickers / Blobbers / Prints / Collections / Search.

| Orientation | Placement |
|-------------|-----------|
| Portrait (phone + tablet) | Bottom bar |
| Landscape (phone + tablet) | Side rail — **right** default; **left** when `sharedPrefs.navRailSide == left` |

`StatefulShellRoute.indexedStack` + `AdaptiveNavShell` reads `MediaQuery.orientation` and prefs. Persist `navRailSide` from Settings. Each tab keeps its scroll position, filter and results when you leave it.

Tags and categories opened from a page are pushed on top of it, at `/browse/search?q=` and `/browse/stickers?category=`, so Back returns to that page.

## Flavors

- One `main.dart`; `EnvConfigs` keys via Flutter `appFlavor` → `DEV_BASE_URL`, `PROD_ZITADEL_CLIENT_ID`, etc.
- Android `productFlavors { dev, prod }` with distinct applicationId / display name.
- iOS schemes `dev` / `prod`.
- Launch: `flutter run --flavor dev` / `--flavor prod`.
- **Self-hosted Measure:** per-flavor `MEASURE_API_URL` + platform API keys in `.env` (not measure.sh cloud).

## Auth

1. Cold start → version gate → splash → home (guest OK) or resume session.
2. `flutter_appauth` PKCE against Zitadel; audience = `ZITADEL_API_CLIENT_ID`. In Zitadel, the native app's **Auth Token Type** must be **JWT**; with a bearer token, login works but BLOB answers 401. The app logs the reason (`BLOB refused the sign-in: …`). **Create account** is the same flow with `prompt=create`, which opens Zitadel's sign-up form.
3. Redirect URI must match Zitadel exactly, e.g. `com.mamajees.blob.app:/oauthredirect`. Android: `RedirectUriReceiverActivity` owns the custom scheme (not `MainActivity`).
4. Access/refresh in secure storage; Dio attaches `Authorization: Bearer`.
5. Refresh 60 s before expiry and on 401, one request at a time. Only an `invalid_grant` answer ends the session; being offline never does.
6. `GET /api/me` → `MeCubit` for role, `account_status`, blobatar (never Zitadel picture).

## Deep links

HTTPS host from `*_DEEPLINK_HOST` / `*_BASE_URL` (Android App Links + Flutter deep linking). `DeepLinkMapper` maps web paths → app routes; admin/auth-cookie paths → home; unknown → home (`/stickers`). Pending links wait until splash finishes.

## Persistence split

| Store | Use |
|-------|-----|
| SharedPrefs | theme, nav rail side, onboarding, light JSON caches |
| Secure storage | tokens only |
| Drift | WhatsApp packs that were added, to send them again |
| App support folder | The one unsent sticker (`draft/`) and WhatsApp pack files (`whatsapp/`) |
| `cached_network_image` | remote thumbs (not Drift) |

## Editor

`EditorCubit` runs every way of making a picture: create, compose (new version) and remix. Steps: `loading → failed | pick → edit → finish → done`.

- `EditorSurface` is the only file that knows the `BlobEditor` widget. Tests replace it with `EditorSurface.testBuilder`.
- **If a design can't be loaded, the editor doesn't open.** Saving an empty one would replace the sticker.
- Files are uploaded first and their ids remapped. A retry skips files that arrived.
- A finished, unsent sticker is kept as a draft, per account.
- `MediaPrepare` shrinks pictures to the limit and refuses GIFs and videos that are too big.

The app uses `blob_editor` 0.2.0. Until that is on pub.dev, an untracked `pubspec_overrides.yaml` points at the package next to this repo:

```yaml
dependency_overrides:
  blob_editor:
    path: ../blob/blob_editor_flutter
```

## WhatsApp export

A pack is made from one collection. Prints inside it are ignored, and a pack holds 3 to 30 stickers.

- **All stills:** `image` is resized to 512² WebP on the phone, with the quality dropping until it is under 100 KB.
- **Anything that moves:** every sticker comes from the server (`whatsapp/animation`, and `whatsapp/sound` where there is sound), because WhatsApp doesn't allow still and animated stickers in one pack.
- **Trim:** `ClipTrimmer` picks up to 10 seconds. The first 10 are used if nobody trims.
- **Update:** each collection keeps one WhatsApp pack. New files get new names, and old ones are deleted only after WhatsApp accepts the update.
- **Plugin:** `packages/whatsapp_stickers_exporter`, extended with a sound file per sticker. iOS: `LSApplicationQueriesSchemes` includes `whatsapp`.

## Observability (self-hosted Measure)

BLOB uses a **self-hosted** [measure.sh](https://measure.sh) instance. Create an app in your dashboard and copy **API URL** + **API Key** (one key per platform).

| Layer | Config |
|-------|--------|
| `.env` | `DEV_MEASURE_API_URL`, `DEV_MEASURE_API_KEY_ANDROID` / `_IOS`, same for `PROD_`, plus `*_MEASURE_ENABLED` |
| Android | Gradle reads `.env` → manifest `sh.measure.android.API_URL` / `API_KEY`; `BlobApplication` calls `Measure.init` |
| iOS | `ios/Flutter/Dev.xcconfig` + `Prod.xcconfig` set `MEASURE_API_URL` / `MEASURE_API_KEY` (mirror `.env` iOS keys); `AppDelegate` → `ClientInfo(apiKey:apiUrl:)` |
| Flutter | `Measure.instance.init` + `MeasureWidget`; `logging` → `Measure.instance.log` |

After changing Measure keys in `.env`, sync iOS xcconfigs (Android picks up `.env` on the next Gradle build):

```text
# ios/Flutter/Dev.xcconfig  → DEV_MEASURE_API_URL + DEV_MEASURE_API_KEY_IOS
# ios/Flutter/Prod.xcconfig → PROD_MEASURE_API_URL + PROD_MEASURE_API_KEY_IOS
```

## Codegen

After `flutter pub get` and when assets/models/Drift schema change:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Produces FlutterGen (`lib/gen/`), `*.g.dart` models, and Drift generated code.

## Tests

`flutter test` runs everything. `screens_test.dart` and `pages_test.dart` open every screen in light, dark, Urdu, landscape and 200% text and fail on overflow. Add `--dart-define=SHOTS=/some/folder` to also write a picture of each.

## Hard rules

1. Cubit-only app state — no `setState` for features.
2. Same HTTP API as web — no parallel BFF.
3. Lucide SVGs only via FlutterGen.
4. Busy controls use pink→orange busy feedback.
5. Never embed GLASS API keys.
