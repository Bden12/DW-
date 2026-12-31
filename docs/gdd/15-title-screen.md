# 15 · Title screen & main menu

Step 29. What you see when EvoShard starts (`scenes/title.tscn`, after the loading screen):
`TitleScreen` builds the world behind it, `TitleUI` the 2D layer, `TitleTheme` the music,
`GameSettings` the options. Check it with `tools/sh/render.sh screenshot_title <attract|menu|fresh|options|confirm|credits> out.png`
and the bot run `tests/smoke_title.gd` (part of `tools/sh/check.sh --smoke`).

![The main menu](../screenshots/s27-title-menu.png)

## What the research says
A short survey of design writing on title screens and main menus (sources below) agrees on a
few things, and each became a rule here:

| Finding | What EvoShard does |
|---|---|
| The menu sets the tone: a scene behind the options can sum up the game's world in one image. | The backdrop is the game itself, live: Saltmere Flats under the approved outdoor light, packs ambling about, aether motes drifting up, and your own creature (the save's form and weapon) on the river bank while the camera sways slowly round it. |
| Make playing the dominant action; put Continue first. | With a save, Continue is first and focused, with a card saying where you left off (creature, level, mode, gold, shards, best Spire time, "saved 3 hours ago"). Without one, New Game is first. |
| Get players in fast; no unskippable intros. | The attract screen takes any key, button or click, even while the logo is still coming in. Quitting from the game comes back straight to the menu. A new game opens on the falling star (step 455, [PLAN-first-ten.md](../PLAN-first-ten.md)): any button moves it on, and it can be skipped whole. |
| A menu must feel responsive: animate and give feedback for every action. | Focus lights the entry, slides it right and draws a shard marker and underline; pages slide in entry by entry; the card slides in with each focus; every move, pick and back has a sound. |
| Sound is a strong differentiator. | An original, synthesised theme and menu sounds that are the same glass as the shards. |
| Consistency helps people map the interface. | One list everywhere (main, Options, Credits, the warning); the same keys everywhere; the in-game menus got the same sounds. |

Sources: [GamesRadar: the hidden value of main menus](https://gamesradar.com/the-hidden-value-of-video-game-main-menus-and-the-design-secrets-that-compel-you-to-hit-play),
[Game Developer: setting the tone, main menus are the game](https://gamedeveloper.com/design/setting-the-tone-main-menus-are-the-game),
[Apple WWDC17: designing for games](https://developer.apple.com/videos/play/wwdc2017/811),
[Black Shell Media: constructing flowing and alluring main menus](https://medium.com/black-shell-media/constructing-flowing-and-alluring-main-menus-40d39a1a46f5),
[GameAnalytics: how to create immersive game intros](https://www.gameanalytics.com/blog/create-immersive-game-intros),
[Game Developer: memorable main menu sound design](https://gamedeveloper.com/audio/memorable-main-menu-sound-design),
[80.lv: a main menu that hides a 3D world](https://80.lv/articles/this-upcoming-game-s-main-menu-hides-an-entire-3d-world-within-it).
They are practitioners' advice, not studies.

## Flow
0. **Loading screen** (step 497): the main scene is `scenes/boot.tscn`. It draws the name, a bar and a label in the
   first frames, then compiles the game's scripts on a thread; the title then loads the sounds a few ms a frame and
   builds the valley in pieces behind the same screen, so the window keeps answering (before: one frozen frame of
   about 8 s headless, "Not responding" on Windows). `boot.gd` and `loading_screen.gd` must name no game class (one
   name compiles most of the game first; a test checks). Tools and tests use the title with `live = false`: ready at once.
1. **Fade in** from black over the live backdrop. The shard falls in, EVOSHARD rises into place,
   the tagline and rule follow, then **PRESS ANY BUTTON** breathes below.
2. **Any input**: a chord swells (`ui_start`), the prompt flares out, the logo glides to the top
   left, a shade rises behind the left column and the entries slide in one after another.
3. **Main menu**: Continue (with a save) · New Game · Challenge Runs · Options · Credits · Quit.
   - **New Game over a save** opens a warning page in red (danger): *Keep my save* (focused) or
     *Erase and start over*. Without a save it starts at once.
   - **A damaged save** (step 486): *Restore Backup* stands in Continue's place, with the backup's card (the save before the damaged one). Without a backup,
     New Game says so. The damaged file is kept beside the new one (`.broken`). **A save from a newer version** shows *Update Needed* and is left alone.
     How saving works: `SaveService` (written beside, checked, swapped in; the last one stays as `.bak`). If the game is started past the title on
     such a save, it plays without saving. Raise `SaveService.VERSION` with every public build.
   - **The save folder** (step 537) is fixed in `project.godot`, whatever the game is called: `%APPDATA%\Godot\app_userdata\EvoShard`. At launch, before
     anything is read, `OldSave` copies the save, its backup and the settings from the folder of the old name (ShardFall), once. It never changes the old
     folder and never writes over a save in the new one. If the copy fails, New Game says so and the next launch tries again.
   - **Challenge Runs** (step 545, [GDD 24](24-challenge-runs.md)): every challenge with your best time, a setup page (finish line, rules), the record book, and Continue Run when one is saved. Its save is its own.
   - **Options > Controls**: rebind keyboard, mouse and gamepad actions (press the new input; a taken input swaps; Esc cancels; Reset to defaults), stored by `PlayerInput` in `user://controls.cfg`. A **Gamepad layout** row switches between the PlayStation and Xbox profiles (`PlayerInput.pad_layout`; researched from Diablo, Kingdoms of Amalur and Elden Ring: face buttons attack/spell/disk/use, left side guards); picking one replaces the pad buttons, which stay rebindable.
   - **Options**: Master, Music and Effects volume (10% steps), Display (windowed/fullscreen),
     V-Sync, Screen shake (Full/Reduced/Off), Goal line (On/Off, step 383, GDD 16), Boss finishers (Every time/First kill only/Off, step 586, GDD 21), Tips (On/Off, step 481, GDD 21), Text size (Normal/Large/Larger, step 387, GDD 16; the logo keeps its size), and the loot filter (Auto-dismantle rarity / grade,
     Off by default; step 208, GDD 06; its rules by type and colour are in the pause menu only, step 588). ←/→ change; mouse: click the bar, or left/right
     click a choice. Saved to `user://settings.cfg` on the way out (not in the save, so starting
     over keeps them).
   - **Graphics (step 485):** Graphics quality (Low / Medium / **High**, the approved look and the default), Render scale
     (50-**100%**, world only: menus and the HUD stay sharp), Frame limit (**Off**, 30, 40, 60, 90, 120, 144) and Pause when
     away (**On**; GDD 16). What each level draws is `GraphicsQuality.LEVELS` (counts in `docs/perf/README.md`). A level
     never changes the light, the colours, the aether glow or a warning; it only takes cost off.
   - **One list, two places (step 376):** these rows and the Controls rows come from `OptionRows`
     (`scripts/ui/option_rows.gd`); the in-game menu's **Options** page is built from the same list
     (GDD 16), so a new option shows in both.
   - **Tabs and wide rows (step 691):** Options fills the screen in four tabs, **Sound & Display**, **Gameplay**,
     **Accessibility** and **Controls**, with the focused row's help beside the rows (GDD 16). Over the title view the
     logo makes way, the left side is shaded and a clickable **Back** sits bottom left (there is no Back row).
   - **Credits**: how it was made.
   - **Esc / B** on the main menu goes back to the attract screen. So does leaving its first page alone for 45 s (step 551).
4. **Continue / New Game** fade picture and music to black ("Loading...") and load the game, the
   loading screen covering the second or so the camp takes to build (its scene already loaded while
   the title was up). A fresh start erases the save first. **Quit** fades and closes.
5. In the game, the bag has **Quit to title**: it saves and returns to the menu (no attract).

## Title films (step 551)
Leave the logo alone for 20 s and the picture goes dark and a short film plays, as old cartridges did before their title. They take
turns, each ends in white, and the logo comes in again out of it. Everything is played by the game's own models, live.

![Showdown, The Long Run, What Waits Below](../screenshots/s551-title-films.jpg)

| Film | Length | What happens |
|---|---|---|
| **Showdown** (`TitleDuel`) | 19 s | A Cindrel and a Warcaller among standing stones, under a huge moon. It is thrown down, its ember takes the blade, they leap. |
| **The Long Run** (`TitleRun`) | 24 s | A star falls at first light and a Cindrel runs: Saltmere, Gloamfen as Pyrefang, the Aetherworks as Magmaul and Flarelock, the Skyreach Isles as Ashveil, then all five together. |
| **What Waits Below** (`TitleBelow`) | 24 s | A shard falls through the world past the four regions' masters, and each wakes behind it. A Cindrel picks it up, with all four standing round. |

- **One press ends a film** and does nothing else: the logo is back, and the next press opens the menu. A moving mouse or a stick starts
  the 20 s again but never stops a film.
- **Never taken away**: another menu page, the Compendium, or a control being rebound. No film starts while the window is not in front.
- `TitleUI.wait()` counts and `TitleFilmPlayer` plays (an `EvolutionSequence`: same viewport, bars and volumes, GDD 21 V1). A film is a
  `TitleFilm`, which is an `EvolutionStage` with places of its own (`place`, `go_to`) and an `anchor` the camera follows, so a body
  can really run through a place. `TitleUI.films` is off in tests and tools (`TitleScreen` turns it on after loading).
- **Nobody is slid** (step 593): a fighter's legs get the speed its place really moves at (`TitleDuel._pace`), and no held wind-up stands in a quiet shot (the game makes those tremble).
- Look at one with `tools/sh/title_film.sh <duel|run|below> out.mp4 sheet.png`. After moving a beat, bake its sound again with
  `python3 tools/audio/title_score.py <film>`; a test checks that both have the same length.
- To add one: a `TitleFilm` script, its name in `TitleFilmPlayer.FILMS` and `title_film()`, its music in `title_score.py`.

## Look
- Palette: deep ink panels, aether aqua for focus and the safe choice, red only for the erase.
- The logo: a slanted aether shard with lit and shadowed facets, a bright edge and three
  splinters, in a breathing halo; EVOSHARD in heavy spaced capitals, pale gold-white at the top
  to aqua at the foot, a shine sweeping across every ~11 s (a canvas shader), soft aqua glow.
- A vignette shader: soft corners always; in the menu a deep fall-off behind the left column so
  the text reads over any backdrop.
- Key hints follow the last device you touched: keycaps (↑ ↓, ENTER, ESC) or pad buttons
  (D-PAD, A, B). The version line sits bottom left.
- The backdrop keeps the approved lighting (`WorldLook`, CLAUDE.md); the only change is that the
  title draws the sky, because its low camera sees the horizon (the game's camera never does).
  Small props between the camera and the hero are hidden so the foreground stays clear; packs
  wander as scenery (no nameplates).

## Sound
- `ui_move`, `ui_confirm`, `ui_back`, `ui_start` (SfxSynth, 5 variants each), played flat
  through `Sfx.ui` so they work while the game is paused (the in-game menus use them too).
- The title theme (`TitleTheme`): a slow D-minor pad (Dm9 – Bbmaj7 – Fadd9 – Csus2, 6 s each),
  warm bass, crystal bells falling through a pentatonic and a breath of wind; a 24 s seamless
  loop on the `Music` bus, rendered on a worker thread in about 1.5 s and faded in.

## Not yet
- Save slots (one slot for now, GDD 13), key rebinding, a language option, controller glyphs per
  pad brand.
