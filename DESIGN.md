---
name: BLOB app
description: Zune at full volume, blobs in the hand
colors:
  pink: "#FF2E7A"
  coral: "#FF5F52"
  gold: "#FDAF26"
  on-gradient: "#250621"
  paper: "#FFFFFF"
  ink: "#000000"
  surface: "#F3F3F3"
  surface-high: "#E6E6E6"
  secondary: "#595959"
  pink-text: "#C81458"
  danger: "#B3261E"
  success: "#1E7A36"
  paper-dark: "#000000"
  ink-dark: "#FFFFFF"
  surface-dark: "#1A1A1A"
  surface-high-dark: "#2E2E2E"
  secondary-dark: "#B3B3B3"
  pink-text-dark: "#FF6FA3"
  danger-dark: "#FF8A80"
  success-dark: "#6FD68A"
rounded:
  card: "28px"
  field: "20px"
  media: "18px"
  pill: "999px"
spacing:
  xs: "4px"
  s: "8px"
  m: "16px"
  page: "20px"
  l: "24px"
  xl: "40px"
components:
  button-primary:
    backgroundColor: "{colors.pink}"
    textColor: "{colors.on-gradient}"
    rounded: "{rounded.pill}"
    height: "52px"
  button-solid:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.paper}"
    rounded: "{rounded.pill}"
    height: "52px"
  button-quiet:
    backgroundColor: "{colors.surface}"
    textColor: "{colors.ink}"
    rounded: "{rounded.pill}"
    height: "52px"
---

# BLOB app design

Tokens live in `lib/configs/app/theme/`. Shared widgets live in `lib/presentation/widgets/`.

## Overview

Two voices. **Zune**: enormous, light, lowercase titles that run off the edge of the screen. **Bloby**: soft organic shapes you want to press. Stickers are the only decoration; everything around them is ink on paper.

## Colors

- The logo's gradient, pink to coral to gold, marks the main action, the current tab, a favourite and loading. Nothing else.
- Labels on the gradient are the logo's dark plum (`on-gradient`). White fails contrast there.
- Small pink text uses `pink-text`. Brand pink is too light on white.
- Errors use `danger`. Orange is brand, never a warning.

## Typography

Selawik in Light, Regular, Semibold and Bold, with Noto Naskh Arabic for Urdu.

- Page titles: 104px Light, lowercase, cut by the screen edge (Urdu 68px). They shrink into the bar on scroll. Screen readers get the full title.
- Names people typed use `NameText`: it keeps their own reading direction and stops growing before a word would break.
- No eyebrows or kickers.

## Layout

20px page margin. Two columns on phones, four to six on tablets. Tabs at the bottom in portrait, on a side rail in landscape, on the side the user picks. The main action sits at the bottom, in reach of the thumb.

## Elevation & Depth

Flat. Prints get a paper edge because they are paper. No blur, no glows.

## Shapes

Organic blobs hold avatars, sticker wells, round buttons and the upload button. The shape comes from the item's id, so it never changes between visits. Buttons are pills; fields and cards are rounded.

## Components

- Buttons: primary (gradient, one per screen), solid, quiet, icon. While busy, the gradient sweeps through them and the label stays.
- On a sticker, Send is the primary button. Favourite, collection, remix and link are icons beside it.
- Forms: `SubmitBar` holds the button and says what is still needed. `DiscardGuard` asks before Back drops anything typed or picked.
- Removing something from a list offers Undo.
- Loading shows skeletons in the shape of the content. Empty and error states say what to do and offer it.
- Icons are Lucide, 20–24px.
- Pressing, morphing and opening take 160–260ms, ease-out. Reduced motion turns all motion off.
- WhatsApp packs are made from a collection. Profile calls the page Collections and says inside that each one is a WhatsApp sticker pack too. `ClipTrimmer` appears for clips; it is only required over 10 seconds.

## Logo

The full logo, never redrawn or recoloured, at 48px or more. Tiny spots (browser tabs, the Stickers tab, the themed Android icon) use only its smiling sticker.

## Liquid

When two blobs meet, split or change place, they stretch and merge like liquid. Only plain coloured blobs do this. Pictures and text stay sharp and sit on top.

- `LiquidMarker`: the current tab or filter pill stretches into the next one. It is always one connected drop, never several.
- `BlobSpinner`, `LiquidRefresh`, `LiquidProgress`: loading, pull to refresh, and finished pieces joining one blob.
- `LiquidBurst`: a favourite throws drops.
- `BlobRevealPage`: a create page opens out of the button that was tapped.
- `LavaBackdrop`: large slow drops behind a page's one showpiece. One per screen at most.
- `liquid.dart` is the only file that uses the `gooey` and `metaballs` packages. Without graphics support it draws plain shapes.

## Do's and Don'ts

- Do hide actions the user can't perform.
- Do ask before throwing work away.
- Don't add decorative gradients, glass, cards inside cards, or side stripes.
- Don't use Material icons or emoji as icons.
