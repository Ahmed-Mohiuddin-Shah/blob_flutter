---
target: BLOB Flutter app against the web app
total_score: 26
max_score: 40
note: After the redesign, by an independent reviewer from source and rendered screens. Scored before the N1–N12 fixes below; not rescored since.
---

# BLOB Flutter: second design critique

**Verdict: 26/40, up from 13.** The app is recognisable without its logo. The gaps were in getting a sticker into a chat, losing work on Back, and tabs forgetting their place.

| # | Heuristic | Score | Reason |
|---|---|---|---|
| 1 | System status | 3 | Good skeletons and review states; search hearts can be wrong (N3) |
| 2 | Real-world match | 3 | Plain copy; the About text and Urdu categories break it |
| 3 | Control and freedom | 2 | Tabs forget their place; collection removal has no undo |
| 4 | Consistency | 3 | One strong system; discard protection varies by form |
| 5 | Error prevention | 2 | The editor is well guarded; five other flows lose input |
| 6 | Recognition | 3 | Labelled tabs and filters; WhatsApp is hidden |
| 7 | Efficiency | 2 | The route from sticker to chat is slow |
| 8 | Aesthetic, minimalist | 3 | Confident and tidy; some cropped titles lose their meaning |
| 9 | Error recovery | 3 | Specific messages with retry; "Not here" is a dead end |
| 10 | Help | 2 | Disabled buttons rarely say what is missing |

## Findings and what was done

| Finding | Priority | Status |
|---|---|---|
| N1 Sending a sticker to a chat is not the main action | P1 | Fixed: Send is the main button; WhatsApp packs start from stickers and collections |
| N2 Back discards typed or picked work | P1 | Fixed: `DiscardGuard` on every form and picker |
| N3 Search shows favourited stickers as not favourited | P2 | Fixed: no hearts in search results, because the API doesn't say |
| N4 Tabs lose scroll, filter and results | P2 | Fixed: each tab keeps its state; tags open on top |
| N5 The picker can wrongly say "No stickers" | P2 | Fixed: skips up to 20 filtered-out pages |
| N6 Removing from a collection has no undo | P2 | Fixed: Undo message |
| N7 Disabled buttons don't explain themselves | P2 | Fixed: "Still needed: …" |
| N8 Every heart reads as "Favourite" | P2 | Fixed: includes the item's name |
| N9 English server content in Urdu | P2 | Partly: categories translated; About and Terms are still English from the server |
| N10 Member text misordered in Urdu | P3 | Fixed: `NameText` |
| N11 Cropping hides the key word | P3 | Fixed: shorter titles |
| N12 Small rule breaks | P3 | Fixed in the app; the About wording is fixed on the web branch `app-parity` |

Of the first critique's findings, F1–F15 and F17–F22 are fixed in code. F16 (Urdu) is partly open through N9. Uploading, saving and sign-in still need a live test.
