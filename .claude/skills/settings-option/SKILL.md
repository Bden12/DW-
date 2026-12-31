---
name: settings-option
description: Add or change an EvoShard player option (the Options page, title screen and pause menu): GameSettings default, OptionRows row, applying it live, the title bot's row count, a test, GDD 15/16. Use for any new toggle or choice (camera, HUD, accessibility, audio, display).
---

# Player options

Options are kept in `user://settings.cfg`, apart from the save, so starting over never resets them.

## Checklist
1. **Default:** add the key to `GameSettings.DEFAULTS` (`scripts/core/game_settings.gd`) with a comment naming
   its values. A choice gets a `*_NAMES` array (and a values array if it maps to numbers, like `CAMERA_METERS`).
   Read it with `GameSettings.get_value(key)`; never cache it at `_ready` if it can change while playing.
2. **Clamp:** `_clean()` keeps a bad value from an old or hand-edited file in range. Bools and floats (0..1) are
   handled, but **every int is clamped to 0..2**: a choice with more values goes in `CHOICE_COUNTS` (its size then
   also drives `step_choice`; step 485), or its top values silently snap back to 2.
3. **Apply live:** if changing it must do something now (a bus volume, the window, the palette), add the key to
   `apply_key()`. Otherwise the reader just reads it each time.
4. **Row:** add the entry to `OptionRows.options()` (`scripts/ui/option_rows.gd`); the title page and the pause
   menu's Options both build from it:
   `{"text", "tab": Tab.SOUND|GAMEPLAY|ACCESS, "kind": "choice"|"volume", "desc", "get": func(), "step": func(d)}` (its tab of the
   Options screen, `OptionsView`; a tab holds 9 rows before it scrolls). Use
   `GameSettings.step_choice(key, d)` for a plain choice. Keep related rows together.
5. **Title bot:** update the first tab's row count in `tests/smoke_title.gd` ("Options opens": `_view.count() == N`) if it
   changed, and the total in `tests/unit/test_step376.gd`.
6. **Test:** in a unit test, set the value, check the reader follows it, and check an out-of-range value is clamped.
   Save with `GameSettings.save_to(<temp path>)`, never the real `user://settings.cfg`.
7. **Docs:** GDD 15 (the Options list) and the GDD page of the feature. Then the unit tests, plus
   `tools/sh/check.sh --smoke` because the title bot changed (the `guard_bash` hook asks; say yes).
8. **Fit:** run the `menu-fit` checklist (the Options page still scrolls, "▼ N MORE" cue, counts).
9. Ship (`verify-and-ship`).

## Notes
- Graphics levels live in `GraphicsQuality.LEVELS`; High must stay the approved look. Something that costs a lot goes
  there, with a unit test in `test_graphics_options.gd`. See a level with `QUALITY=0 tools/sh/render.sh screenshot_field vista <png>`, count it with `bench.sh <scenario> quality=low`.
- Remembered UI choices that aren't on the Options page (e.g. `bag_sort`) also live in `GameSettings.DEFAULTS`,
  with no row.
- Colorblind has its own stepper (`step_colorblind`) because it repaints every palette user; copy that pattern
  for an option that has to refresh nodes already on screen.
- Bindings are stored by `PlayerInput` (`scripts/player/player_input.gd`, its own file); their rows and the capture
  rules are `OptionRows.controls` / `binds` / `capture_input`.
