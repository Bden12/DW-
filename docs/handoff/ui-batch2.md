# Handoff: Steps 376 and 377 - U4 Options in the pause menu, U5 NEW marks
Branch: claude/ui-batch2-menus (pushed: yes)   Base: main @ ee02b339
Model/effort suggested: light, only the merge is left
## Done (verified)
- U4 and U5 built, docs and plan rows marked - unit 1764 tests, 0 failures; smoke 25 PASS, title 17 PASS, late 50 PASS
- check.sh still exits 1: unit share 3/4 segfaults as Godot shuts down, after all its tests pass; a clean origin/main did the same
## Not done / rough
- Neither step is on main: Claude Code's auto mode blocked the push; it needs the user's approval in the session that pushes
- HUD parts built once keep old colours / key names after an in-game change (hud.gd is batch 1's)
## Next
1. With approval: git fetch; merge origin/main if it moved and rerun check.sh --smoke; delete this note; push HEAD:main (never force).
## Start with
Skills: session-sync, verify-and-ship. Check needed: --smoke (and --late if main touched saves).
