# The EvoShard website

A one-page static site in `site/` (no build step): `index.html`, `style.css`, `main.js`, self-hosted
fonts in `site/fonts/`, media in `site/media/`. Open `site/index.html` in a browser, or serve the
folder from any static host (GitHub Pages, itch.io, Netlify). `site/.gdignore` keeps Godot from
importing it.

## Rules it follows (from the research below)
1. **What the game is, where to get it, who made it: answered in the first screen.** Logo, a one-line
   pitch, one primary call to action, and a status line (genre, in development, platforms).
2. **Gameplay above the fold.** The hero is a muted loop of real gameplay (`autoplay muted loop
   playsinline`, a poster that shows first, stopped under `prefers-reduced-motion`). The full
   trailer with sound sits right under it, behind a click.
3. **One main call to action, labelled by where it goes.** It is "Watch the trailer" until there is a
   store page; setting `LINKS.steam` in `main.js` turns every main button into "Wishlist on Steam".
   Never link a store, list a platform or give a date that is not real.
4. **One page, not ten.** Trailer, the loop, features, screenshots, press kit, footer.
5. **A press kit on the page:** fact sheet, short and long descriptions, screenshots at 1920x1080
   (the HUD hidden; nameplates and damage numbers stay, as in play), the trailer as a file, the logo as SVG and transparent PNG. Developer name and
   press contact are empty in `LINKS` until the owner fills them in; their rows stay hidden until then.
6. **Share previews:** `og:image` 1200x630 and `twitter:card` `summary_large_image`.
7. **Only current footage.** Every picture and clip is captured from the current build (Vulkan).
   Never reuse old `docs/screenshots` or an old trailer: recapture when the look changes.

Look: the title screen's palette (`TitleUI`: INK `#070d16`, AQUA `#73e6ff`, DEEP `#1f6b9e`), the
low warm sun as the one warm note, never red (red means danger in the game). The emblem is the title
screen's falling shard (`TitleUI._build_emblem`) redrawn in SVG; headings in Archivo Expanded 800,
body in Open Sans (both SIL Open Font License, self-hosted).

## Updating the media
- Footage: `tools/trailer.gd` shots recorded at 1920x1080 with Movie Maker (the same autopilot and
  camera moves as the trailer). Record them with `tools/sh/trailer.sh` (or `tools/site/record.sh` in a container), then `tools/site/media.sh`.
- Share picture (`og.jpg`): `tools/store_art.py share_1200x630`. Last full refresh: step 582, with the step 581 Cindrel.
- Logo files: `python3 tools/site/logo.py` (needs `pip install fonttools brotli`).

## Research (December 2026)
Web search only: every page fetch was refused by this environment's network allowlist
(gamedeveloper.com, xsolla.com, impress.games, web.dev and the official sites of Hades II,
Sea of Stars, Hollow Knight: Silksong and Tunic), so the points below come from search summaries
of those pages, not from pages read in full.

| Subject | What the sources agree on | Sources (summarised, not opened) |
|---|---|---|
| Landing page | Answer what it is, where to play/follow, who made it, fast; trailer or gameplay above the fold; one main CTA above the fold; keep to one page | gamedeveloper.com "Indie game marketing guide part 1"; xsolla.com "Elements of a video game landing page"; itechguides.com indie game website guide |
| CTA wording | Label buttons by destination ("Wishlist on Steam"); only actions that exist; placement of wishlist debated | itechguides.com; itch.io forum threads |
| Press kit | Fact sheet (title, developer, genre, platforms, date/window, short description); hi-res screenshots without UI or debug text; downloadable trailer file; logos for light/dark; one stable page; contact | impress.games; presskit.gg; gamedeveloper.com "5 must-haves of a perfect press kit" |
| Hero video | `autoplay muted loop playsinline`, a poster, small file with no audio track, no lazy loading above the fold, respect reduced motion | web.dev "Video performance"; developer.chrome.com lazy-load guide; mux.com |
| Share image | 1200x630, `summary_large_image` | Open Graph guides (dev.to, krumzi.com) |
| Wishlists | Wishlists drive launch (Steam emails wishlisters); no data found comparing a site newsletter with wishlists | gamediscover.co; howtomarketagame.com |

Not found: how the named games' own sites are built (all four sites were unreachable here).
