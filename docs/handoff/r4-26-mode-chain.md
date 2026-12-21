# Handoff: Step 341 - Mode chain (plan row R4-26)
Branch: claude/r4-26-mode-chain (pushed: yes)   Base: main @ 3a4dffbf (step 340 merged in)
Model/effort suggested: light, because only the merge and one bot run are left
## Done (verified)
- Saved modes_unlocked, unlock_after_master in the Sovereign's death branch, announce_mode_unlock, Distortion gate, texts - unit tests 1680, 0 failures
- --split before step 340's merge: smoke 25, spire 34, late 50, title 17 PASS, 0 FAIL; --late after it: 50 PASS, 0 FAIL
## Not done / rough
- Not merged to main: step 339 (claude/sovereign-hookup, the Sovereign in the citadel arena) isn't on main, so the Sovereign can't be fought and Hard would be unreachable for new players
## Decisions already made (don't reopen)
- Old saves grandfathered: a save without modes_unlocked is seeded once from the Spire rule; the list is always written after (advisor, once)
- Distortion needs the mode open AND that dungeon cleared on the mode before (dungeon_mode_cleared)
- A Nightmare kill opens nothing: Overload is not a mode yet (D7 text only)
## Next
1. Wait until step 339 is on origin/main (git log origin/main --grep "Step 339"), then git merge origin/main
2. Unit tests + tools/sh/check.sh --late, merge to main per verify-and-ship, delete this note in that commit
## Start with
Skills: lean-session, session-sync, verify-and-ship. Check needed: unit + --late.
