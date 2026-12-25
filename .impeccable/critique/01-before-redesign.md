---
target: BLOB Flutter app against the web app
total_score: 13
max_score: 40
note: Before the redesign. From source and the live API, no screenshots.
---

# BLOB Flutter: design critique against the web app

**Verdict: 13/40, Poor.** The app has the brand's words (eyebrows, pink) but not its character. It's stock Material 3 with a pink seed, and most write actions fail, so I'd fix function and design together.

| # | Heuristic | Score | Key issue |
|---|---|---|---|
| 1 | System status | 1 | Failed favourites and packs say nothing (F4, F13) |
| 2 | Real-world match | 2 | Raw ids, "Prefs", "Out"/"In" (F9, F19) |
| 3 | Control and freedom | 2 | Favourites can't be undone; forced update is a dead end (F4, F15) |
| 4 | Consistency | 1 | Three icon sets, two title systems, black-on-black buttons (F6, F10, F18) |
| 5 | Error prevention | 1 | Compose can overwrite a sticker from a blank canvas (F1) |
| 6 | Recognition | 1 | Upload and Profile are buried in Settings (F7) |
| 7 | Efficiency | 1 | No categories, card actions or pull-to-refresh (F11) |
| 8 | Aesthetic, minimalist | 2 | Clean but generic; five equal buttons (F8) |
| 9 | Error recovery | 1 | Raw Dio messages, no retry (F13) |
| 10 | Help | 1 | No guidance on empty or signed-out screens (F14) |

**Specificity:** remove the word "blob" and this could be any catalogue app. The web's Zune titles, collages, organic shapes and sticker-first cards are missing.

**What works**
- The tab structure and landscape rail suit tablets.
- The Cubit and repo layering is sound, so this needs no rewrite.
- The colour tokens already match the web.

**Cognitive load: high, 4 of 8 checks fail** (focus, grouping, hierarchy, choices). Sticker detail offers 5 equal actions and Profile offers 7 equal text links.

**Emotional journey:** browsing is pleasant. Creating a sticker should be the peak, but it ends in a failure or a "Processing timeout".

## All findings (22)

| ID | P | Where | What | Fix |
|---|---|---|---|---|
| F1 | P0 | Editor | Exports contain `local_…` asset ids and the files are never uploaded. Compose never loads the existing document | Upload assets, remap ids, load the document |
| F2 | P0 | Collections, sheets, packs, claims, association, blobber profile | Requests omit required fields, so the server rejects them | Real forms matching the API |
| F3 | P0 | Session | Token refresh is a stub, so sessions break when the token expires | Implement the refresh grant |
| F4 | P1 | Favourite | Can only add, never remove; errors are ignored | Optimistic toggle with rollback |
| F5 | P1 | After saving | Waits for "approved", but new stickers are "pending review", so it times out | Track processing status, with sign-in |
| F6 | P1 | `BusyButton` | Black button on a black background in dark mode | Theme-aware button variants |
| F7 | P1 | Navigation | No visible Upload or Profile | Header avatar and Upload button |
| F8 | P1 | Sticker detail | Edit and Compose shown to everyone, all equal weight | One primary action; owner actions in a menu |
| F9 | P1 | Collection, print, blobber detail; favourites | Show a count, a raw id or a type name instead of content | Build the real screens |
| F10 | P1 | Collections, prints | Text rows, though the API returns previews | Collage and page-shaped cards |
| F11 | P1 | Stickers, search | No categories; search covers stickers only | Category pills, scopes, modes |
| F12 | P1 | Editor | An inert sticker strip takes a sixth of the height | Remove it |
| F13 | P1 | All lists | Several errors look like empty lists | Shared error state with retry |
| F14 | P2 | Loading, empty, signed out | Spinners and blank space | Skeletons and helpful empty states |
| F15 | P1 | Forced update | No button to reach the store | Add an Update button |
| F16 | P1 | Language | Only 5 strings are translated, so Urdu is mostly English | Localise all strings, check RTL |
| F17 | P2 | Small pink text | 3.95:1 on white, below the 4.5:1 minimum | Darker text-only accents |
| F18 | P2 | Titles, icons | Screen titles appear twice; Material icons mixed with Lucide | One Zune title; Lucide only |
| F19 | P2 | Copy | "Animated packs: TODO" is visible to users | Rewrite the copy |
| F20 | P2 | Type | Style-guide font isn't bundled | Bundle a font |
| F21 | P2 | WhatsApp | Allows 1 sticker (minimum is 3), fixed pack name | Validate 3–30, name field |
| F22 | P2 | My prints | Shows approved stickers, not prints | Show the user's prints |

## Issues in the web project

| ID | P | What |
|---|---|---|
| W1 | P1 | Search results link to `/packs/…` and `/sheets/…`, but the pages live under `/prints/…`, so they look broken |
| W2 | P1 | `POST /remix` creates a draft that the edit rules then refuse to open or save. The web page avoids it; the app can't |
| W3 | P1 | On phones, a member's card buttons stack about 148px high on a roughly 167px tile, covering the sticker and its type label |
| W4 | P1 | Slug detail requests return 500. Detail responses also omit `favourited` and edit rights |
| W5 | P2 | Orange error text is 3.7:1, and white on the gradient is 3.7–3.95:1. Orange also means both "brand" and "error" |
| W6 | P2 | 18 uses of 10px text |

**Personas:** *Casey* (one-handed phone user) can't find Upload. *Jordan* (first-timer) taps Edit on someone else's sticker and gets an error. *Sam* (low vision) loses button shapes in dark mode.

**Run notes:** the critique snapshot isn't saved, because plan mode blocks writes. It's the first run, so there's no trend.

