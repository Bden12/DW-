---
name: menu-fit
description: Check EvoShard menus still fit 1600x900 and scroll after a UI change or new setting; update row counts, hints, docs. Use after adding rows, options, pages or long text, or for "menu is cut off".
---

# Menus fit and scroll (run after every UI or settings change)

GDD 16 "Menus fit the screen": pages are laid out on the 1600x900 canvas; list and detail areas scroll,
they never grow the panel; a list that scrolls says so. Use this as the closing pass of `ui-feature` and
`settings-option`, and on its own whenever a page gains rows or text.

## Two menu systems
| Menu | How it scrolls | Anchors |
|---|---|---|
| Options, Controls and binding pages, title and pause (step 691) | `OptionsView` clips to `_layout.rows` and keeps the focused row in view (`_apply_focus`, "▲ N ▼ N MORE") | `scripts/ui/options_view.gd` (`PAUSE`, `TITLE` layouts); shots `screenshot_title options` / `screenshot_camp options` (`TAB=`, `ROW=`, `BINDS=key`) |
| Title screen (main, Credits, Challenge Runs) | `_rows_box` clips at `ROWS_VIEW_H`; rows are moved by `_scroll_off` | `scripts/ui/title_ui.gd`: `ROW_H`, `ROWS_VIEW_H`, `_open_page` (`compact` 46 px / `tight` 32 px rows), `_scroll_to_focus`, `_update_more` (the "▲ N  ▼ N MORE" cue) |
| In-game lists (bag, shops, Forge, shrines, Compendium, Mode Stone) | `ScrollContainer` `_scroll` (list) and `_detail_scroll` (detail card) | `scripts/ui/menu_screen.gd`: `PANEL_RECT`, `_scroll_to_row` (one row of margin), `_page_rows`, wheel by `MenuScroll.WHEEL_PX` |
| Page views (a page drawn by its own Control, e.g. the tree map) | `push(..., view)`: the view replaces `_scroll`; it takes input first and reports `focused`/`chosen`; `tests/unit/test_tree_map.gd` checks fit, no overlaps and d-pad reach | `scripts/ui/menu_screen.gd` `_show_view`, `scripts/ui/tree_map.gd` |
| Shared hold-repeat, page jumps, tick rate | pure logic | `scripts/ui/menu_scroll.gd` (`MenuScroll`), `tests/unit/test_menu_scroll.gd` |
| Centring on odd window shapes | `UiStyle.canvas_offset` | `tests/unit/test_menu_fit.gd` |

## Checklist
1. **Count what you changed.** List every page the change adds rows, text or a new page to (an Options row
   lands on the title Options page; a gear stat lands in the `MenuScreen` detail card).
2. **Rows go inside the scrolling box**, never as a sibling that pushes the panel down. Title pages: an entry
   in the page's builder (`_options_page`, `_controls_page` ...). `MenuScreen`: an entry from the page Callable.
   Don't set a fixed height on the list or detail box; don't enlarge `PANEL_RECT` or `ROWS_VIEW_H` to make room.
3. **Long pages get the tighter rows.** A title page that runs past `ROWS_VIEW_H / ROW_H` (about 7) rows opens
   with `"compact": true`; past about 13 compact rows, consider `"tight"` or splitting it into a sub-page
   (as Controls → bind pages). Keep related rows together, so scrolling stays readable.
4. **Text wraps or trims, never spills.** Descriptions and detail text use `autowrap_mode =
   TextServer.AUTOWRAP_WORD_SMART` with a width; single-line names use `clip_text` +
   `OVERRUN_TRIM_ELLIPSIS`. Long detail text scrolls in `_detail_scroll` (Q/E, right stick).
5. **Focus reaches every row**: walk to the last row with the pad (down and hold-repeat) and with PageDown;
   the focused row is fully visible with the next one peeking; the wheel scrolls; Back returns to the row you
   came from. The "▼ N MORE" cue appears on a title page that overflows and clears at the bottom.
6. **Reflect the change everywhere that counts rows or names them:**
   - `tests/smoke_title.gd` "Options opens" (`_view.count() == N`) and any other page count there.
   - Button hints on the page (`_refresh_hints` / `MenuScreen` hints) if the page gained a new key.
   - `GameMenus.controls_text()` for a new key; `compendium_text.gd` for a new stat/option the Compendium explains.
   - GDD 15 (Options list) or GDD 16 (the menu's section), your own lines only.
7. **Test:** a unit test that builds the page and checks the row count or that the new row is present; for a
   title page also that `_update_more` reports rows below when it overflows. Then `tools/sh/check.sh`, plus
   `--smoke` when the title bot's counts changed (skill `test-scope`).
8. **Look at it once:** `tools/sh/render.sh screenshot_title options out.png` (title pages; also `binds`,
   `credits`) or `tools/sh/render.sh screenshot_camp bag out.png` (in-game lists; also `weapons`, `shop`),
   then `tools/sh/peek.py` on the list's bottom edge: no row cut in half outside the clip, cue shown,
   nothing overlapping the hints bar. Vulkan only.
9. Ship (`verify-and-ship`).

## Lessons
- **Check at Larger text too** (step 387): `TEXT_SIZE=2 tools/sh/render.sh text_size_fit` opens every menu page and
  reports overflow (`FIT_PAGES=lootfilter,options` for a few of them). Headless Godot reports label heights about three times too tall, so measure with `render.sh`.
- The title bot counts the Options rows; adding a row without updating that count fails `--smoke` (steps 102, 111).
- `follow_focus` alone leaves the last row flush with the edge; `_scroll_to_row` adds a row of margin. Keep
  using it rather than a new scroll call.
- BBCode tables: never give a `[cell]` left / right padding. Godot 4.4 leaves it out of the column widths, so
  the last column spills past the label and is cut off under the scroll bar, while `get_content_width()` still
  says it fits (step 353). Space columns with `CompendiumBB.GAP` and check tables in a Vulkan screenshot;
  `tools/compendium_fit.gd` catches only what the reported width shows. The same goes for `table_h_separation`: keep it 0
  on a label that shows tables, or a table runs 1-3 px past the page (step 533).
