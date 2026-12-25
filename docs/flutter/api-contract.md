# BLOB Flutter — API contract

Base URL = site origin (`BASE_URL` / site origin). JSON unless noted multipart. IDs are **decimal strings**. Auth: `Authorization: Bearer <zitadel_access_token>` (optional where marked public). The first Bearer request from someone new creates their BLOB account (role `user`, or the role they already hold in Zitadel); there is no separate sign-up call.

Errors: `{ "error": string }` with HTTP 4xx/5xx. Cursor lists: `{ "items": [...], "nextCursor": string | null }`.

**Ids and slugs:** the web's `app-parity` branch lets sticker / blobber / sheet / pack **detail `GET`s** take an id or a slug. Until it is deployed, production takes numeric ids only (a slug gives 500 or 400), so the app falls back to finding slugs through list/`q`. Collections use **slug**. All sub-routes (`…/stickers`, `…/media/…`) take ids.

**Guests and stale tokens:** routes that work for guests answer **200 as a guest** when the token has expired. The app therefore refreshes tokens before they expire instead of waiting for a 401.

Composition / print host notes: [`docs/diff.md`](../diff.md), [`docs/print-layout-host.md`](../print-layout-host.md).

---

## App version

### `GET /api/app-version/check` (public)

Query:

| Param | Required | Notes |
|-------|----------|--------|
| `platform` | yes | `android` \| `ios` |
| `version` | yes | `MAJOR.MINOR.BUGFIX+BUILD` |

Bearer optional: signed-in → user’s app group; else → `public`.

Response:

```json
{
  "status": "ok" | "suggest_update" | "force_update",
  "clientVersion": "1.4.2+87",
  "minVersion": "1.0.0+1",
  "latestVersion": "1.4.2+90",
  "groupKey": "public",
  "groupName": "Public",
  "heading": null,
  "message": null,
  "storeUrl": "https://…",
  "githubUrl": null,
  "iconUrl": null,
  "backgroundUrl": null
}
```

### `GET /api/app-version/download` (public)

Query: `platform=android|ios`. Redirects/streams the current **public** cohort APK or IPA.

---

## Session / profile

### `GET /api/me` (auth)

```json
{
  "id": "1",
  "username": "ada",
  "displayName": "Ada",
  "email": "ada@example.com",
  "role": "member",
  "accountStatus": "active",
  "appGroup": { "key": "public", "name": "Public" }
}
```

Flutter stores `appGroup` as the **key** string.

### `PATCH /api/me` (auth)

Body: `{ "username": "ada" }` — local handle only (blobatar).

---

## Stickers

### `GET /api/stickers` (public; `mine=1` requires auth)

List card shape (live):

```json
{
  "id": "37",
  "title": "Rest is Productive",
  "slug": "rest-is-productive",
  "thumbUrl": "/api/stickers/37/media/thumbnail",
  "username": "mohiuddin",
  "category": "Miscellaneous",
  "type": "IMAGE",
  "href": "/stickers/rest-is-productive",
  "favourited": false
}
```

| Param | Notes |
|-------|--------|
| `q` | Search |
| `category` | Category slug |
| `cursor` | Opaque |
| `mine` | `1` = own stickers |
| `status` | With `mine=1`: moderation status filter |

### `GET /api/stickers/{id}` (public w/ access rules)

Detail includes `media` as an **array**. `app-parity` adds `favourited`, `canEdit` and `remixedFrom` (`{id, slug, title}`, or `null` when the viewer can't open the original); the app treats them as optional:

```json
{
  "id": "37",
  "title": "…",
  "slug": "rest-is-productive",
  "moderationStatus": "approved",
  "processingStatus": "ready",
  "media": [
    { "kind": "image", "status": "ready", "url": "/api/stickers/37/media/image" },
    { "kind": "thumbnail", "status": "ready", "url": "/api/stickers/37/media/thumbnail" },
    { "kind": "chat", "status": "ready", "url": "/api/stickers/37/media/chat" }
  ]
}
```

### `GET /api/stickers/{id}/media/{kind}`

Often **302** redirects to GLASS (`glass-*.mamajees.com`). Clients must follow redirects.

Kinds: `image` \| `chat` \| `thumbnail` \| `mask` \| `gif` \| `video` \| `og` \| …

### `GET /api/stickers/{id}/similar`

May return **403** for anonymous guests — Flutter soft-fails to an empty list.

### Making and changing stickers (member)

| Call | Notes |
|------|-------|
| `POST /api/assets` | Multipart `file`, `width`, `height`, `durationMs?`. Returns `{ok, id, mime, kind}`. Image 2 MiB, GIF 3 MiB, MP4 12 MiB and 20 s |
| `GET /api/assets/{id}` | Original bytes |
| `POST /api/stickers` | Multipart `document` (JSON), PNGs `chat`, `thumbnail`, `full`, `mask?`, the fields below, and for a remix `remixedFromStickerId` + `parentCompositionId`. Returns `{ok, id, slug}` |
| `GET /api/stickers/{id}/composition` | `{document, revision, compositionId}` of an own sticker |
| `POST /api/stickers/{id}/composition` | New version. 409 while it waits for review |
| `GET /api/stickers/{id}/remix-source` | `{document, compositionId, title}`; creates nothing. **`app-parity` only.** 404 until deployed, and then remix says it can't open the sticker |
| `PATCH /api/stickers/{id}` | JSON with the fields below. Sends the sticker back to review |
| `POST /api/stickers/{id}/attribution-claims` | Credit claim |

Fields: `title`, `description`, `visibility`, `categoryId`, `tags` (comma-separated string), `attributionMode` (`self` \| `other` \| `none`), and for `other` `blobberId` or `blobberDisplayName`, `sourceUrl`.

Upload the files first, then put the returned ids into the document's `asset_id` / `mask_asset_id`. In a remix the parent's ids stay as they are; the server copies those files. Don't use `POST …/remix`: it creates a draft that can't be edited.

---

## Chat keyboard

### `GET /api/keyboard/stickers` (public; richer when auth)

```json
{
  "id": "12",
  "title": "Wave",
  "slug": "wave",
  "mimeType": "image/png",
  "chatUrl": "/api/stickers/12/media/chat",
  "favourited": false
}
```

---

## Categories / tags / search

### `GET /api/categories` / `GET /api/tags`

`{ "items": [...] }`

### `GET /api/search` (public; modes gated by role)

| Param | Notes |
|-------|--------|
| `q` | Query |
| `mode` | Default server-side is **`hybrid`** (403 for guests). Flutter sends **`mode=keywords`**. |
| `scope` | Optional: `stickers` \| `collections` \| `prints` \| `blobbers` |

Live response (Meili), **not** cursor `items`:

```json
{
  "engine": "…",
  "hits": [
    {
      "id": "33",
      "slug": "toptext-party-cat",
      "title": "TopText Party Cat",
      "previewUrl": "https://blob.mamajees.com/api/stickers/33/media/thumbnail",
      "index": "stickers"
    }
  ],
  "facetDistribution": {}
}
```

### `POST /api/search/agent` (member+) — optional; heavy

---

## Favourites

### `GET /api/favourites` / `PUT` / `DELETE` (auth)

Body: `{ "subjectType": "sticker"|"collection"|"sticker_sheet"|"sticker_pack", "subjectId": "…" }`

---

## Collections

### `GET/POST /api/collections`

List item uses **`name`** (not `title`), plus `previewThumbUrls[]`, `itemCount` / `stickerCount`.

### `GET/PATCH /api/collections/{slug}` — slug OK

### Item / pack helpers

`POST …/stickers`, `DELETE …/stickers/{stickerId}`, `POST …/pack` when available.

---

## Prints

There is **no** `/api/prints`. Use sheets + packs:

### Sheets: `GET/POST /api/sheets`, `GET/POST/DELETE /api/sheets/{id}`

List/detail use **`name`**, `previewUrl`, `status` (`pending` \| `ready` \| `failed`). `POST` on a failed one retries it. Creating with a non-public sticker answers `code: "ACK_NON_PUBLIC"` until `acknowledgeNonPublic` is `true`.

### Packs: `GET/POST /api/packs`, `GET/POST/DELETE …/packs/{id}`

Media: `…/media/{format}` with `format`: `png` \| `pdf`.

---

## Blobbers

### `GET /api/blobbers`

```json
{
  "id": "11",
  "displayName": "jukeboxsaints",
  "description": null,
  "avatarGlassObjectId": null,
  "href": "/blobbers/jukeboxsaints",
  "linked": false,
  "stickers": [{ "id": "54", "title": "…", "thumbUrl": "…", "href": "…" }]
}
```

### `GET /api/blobbers/{id}`

`/api/blobbers/id/{id}` is **not** an API route (HTML). Flutter app path `/blobbers/id/:id` is in-app only; API call is `/api/blobbers/{id}`.

### `GET/PATCH /api/blobbers/me`, `POST /api/blobbers/media` (auth)

Association create: `POST /api/blobber-association-requests`.

---

## Legal (app copy)

### `GET /api/legal/{about|terms|privacy}`

Shared shape. **About** `tagline` is a **string array** live (Flutter joins to one string):

```json
{
  "slug": "about",
  "title": "About",
  "tagline": ["a library", "of stickers"],
  "lead": "…",
  "sections": [{ "heading": "…", "paragraphs": ["…"] }]
}
```

---

## Health

### `GET /api/health`

---

## WhatsApp packs

There is no pack API: a pack is a collection, and the app builds and installs it.

### `GET /api/stickers/{id}/whatsapp/{part}?start=&length=` (same access as `media`)

| `part` | Returns |
|---|---|
| `animation` | 512×512 animated WebP, at most 500 KB and 10 s. A still becomes two equal frames, for packs that mix both |
| `sound` | Mono Opus, at most 256 KB and 10 s. 404 when the sticker has no sound |
| `strip` | A row of 12 frames, for the trim control |

`start` and `length` are seconds. Without them the clip starts at 0 and lasts up to 10 s. Errors: 400 for a length outside 0.5–10 s, 503 when too many conversions are waiting (try again).

In the app:

1. Take the collection's stickers. Sheets and packs inside it are left out. WhatsApp needs 3 to 30.
2. All stills: convert `media/image` on the phone. Anything that moves: use `animation` for every sticker, and `sound` where there is one.
3. Check every file, then send the pack to WhatsApp, where the person confirms it.

---

## Intended admin app-version APIs (web CMS)

| Method | Path | Role |
|--------|------|------|
| `GET/POST` | `/api/admin/app-version/groups` | superadmin |
| `GET/PATCH/DELETE` | `/api/admin/app-version/groups/{id}` | superadmin |
| `POST` | `/api/admin/app-version/groups/{id}/media` | superadmin |
| `POST` | `/api/admin/app-version/binaries` | superadmin |
| `GET/PUT` | `/api/admin/app-version/deep-links` | superadmin |
| `PATCH` | `/api/admin/app-version/members/{userId}` | superadmin |
