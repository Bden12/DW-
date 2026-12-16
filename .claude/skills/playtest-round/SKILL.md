---
name: playtest-round
description: Turn a batch of ShardFall playtest notes into shipped fixes and patch notes, the playtest-1 way - sort every note into a category, write one self-contained session prompt per item with hot files and phase order, list the user's decisions with defaults, track each item to its step and merge, then write player-facing patch notes from what actually shipped. Use when the user pastes playtest feedback, says "playtest 2", "here are notes from X", "write the patch notes", or asks what is left from a playtest.
---

# Playtest rounds

The model is playtest 1: `docs/PLAN-playtest-1.md` (the plan) and `PATCH-NOTES-playtest-1.md` (the notes).
Copy their shape; don't re-read them whole.

## 1. Plan (one session, Opus or the advisor only for real design forks)
1. `session-sync` first: note `main`'s latest step; new steps start above it.
2. Write `docs/PLAN-playtest-<n>.md`:
   - a header: who played, the date, the `origin/main` commit it was written against;
   - **How to run this:** phases (quick wins and bugs, combat, menus, bigger features), which phases may run in
     parallel, and a **hot files** list: files that several items edit, with only one running session per file
     (from playtest 1: `game_menus.gd`, `player_controller.gd`, `test_arena.gd`, `tuning.gd`, `enemy.gd`,
     `slice_content.gd`);
   - **Your decisions:** every choice the notes leave open, each with the default the prompt uses;
   - a **note → prompt index**, so every note is visibly covered (quote the note);
   - one section per item with an id (T, B, W, E, S, M, H, C, D, P, X + number) and a fenced prompt.
3. **Each prompt stands alone** for a fresh Sonnet session: start with "lean-session and session-sync", the
   branch name, "claim the next free step", the note quoted, where to start reading (2–4 files), what done looks
   like, the skill to use (`ui-feature`, `item-economy`, `difficulty-mode`, `enemy-kind`, ...), the check
   (`test-scope` level), and "finish with verify-and-ship; hand off if you stop".
   A vague note ("make it better") asks for a short proposal before building.
4. Add a **Status** column to the index (`open` / `Step N` / `dropped: why`) so the next person can see what's left.
5. Commit the plan to `main` (docs only: unit tests suffice) and give the user the phase-1 prompts.

## 2. While items run
- Each session marks its own row in the index as `Step N` when it merges (one-line edit, per `session-sync`).
- To find what's left: `git log origin/main --format=%s | grep -E "^(Step [0-9]+|[A-Z][0-9])"` and compare with
  the index. An item with no commit naming its id or step is still open.

## 3. Patch notes (after the round, or when the user asks)
1. Build the notes from what **merged**, not from the plan: walk `git log <plan commit>..origin/main` and the index.
2. `PATCH-NOTES-playtest-<n>.md` at the repo root, written for players:
   - sections: New features, Combat and weapons, Enemies and bosses, Field/siege/events, Items and menus,
     UI and accessibility, Fixes;
   - each line says what changed **with the real numbers** (read them from `Tuning`, not from the plan's
     wishes), with no step numbers and no file names;
   - open with "Every note from the playtest is addressed" only if the index has no `open` rows; otherwise list
     what's still to come.
3. Commit it to `main`. Then run `docs-sync`: the README and the roadmap should mention the round.

## Lessons (playtest 1, Dec 2026)
- The menu items (M1–M7) all edited `game_menus.gd`; running them strictly one after another avoided
  conflicts. Running bigger features in parallel worked when their hot files were apart.
- Tests that pinned old counts (Options rows, events per trip, bag size) broke in other sessions' merges. Say in
  the prompt which tests pin the number being changed.
- The patch notes file sat uncommitted in a local checkout for a while: commit it as soon as it's written.
