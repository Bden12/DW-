# Handoff: Step 577 - the Gloam Matriarch (revision 1, B1)
Branch: claude/rev1-b1-matriarch-6e1883 (pushed: yes)   Base: claude/plan-revision-1 @ a92dff6e (merge origin/main first)
Model/effort suggested: big, because the boss's rules, pace and balance are still to be wired
## Done (measured on the RTX 3080, old fight)
- `tools/matriarch_lab.gd`: `frames` (render.sh; set APPDATA to an empty folder for a cold shader cache) and `pace` (headless).
- Freezes before, worst frame with a cold cache: entrance 138 ms, tongue 110, blob 52, brood call 50, pillar crush 50 (40 the second time too).
  All others 17-31 ms, the flood and the tide included, so the plan's suspects were wrong. The tongue, blob, call and entrance frames compiled pipelines or loaded models.
  The crush adds 65 nodes in one frame.
- Pace before, `pace secs=240`, seconds per threat / dead air / longest: Normal 4.4 / 53% / 9.4 s, 3.2 / 35% / 8.6, 2.4 / 28% / 7.8 (phases 1-3);
  Hard 4.1 / 49% / 8.6, 3.0 / 34% / 8.1, 2.3 / 27% / 7.5.
## Not done / rough
- Warm-cache frames before: NOT measured (that run loaded half-edited scripts, 124 script errors, and was stopped). Take them from a checkout of a92dff6e plus
  `tools/matriarch_lab.gd`. The cold numbers above are one clean run, not repeated.
- `gloom_pool.gd`, `ember_bloom.gd`, `gloom.gdshader`: written, never run or looked at. NOTHING in `gloam_matriarch.gd` uses them yet.
- Hooks: `ShotBreak.in_radius` and `first_on_path` call `GloomPool.blast` / `shot`; `FinisherFx.flames` split out of `ground_fire`. Unit tests not run.
- Freeze fixes, pace, phase uses, tests, bot, renders, GDD 18, Compendium: not started.
## Design worked out in this session (mine, not the owner's; change freely)
- One node and one sheet for all pools. Joined pools never make a ring and leave a 1.7 m door, so there is always a way across.
- Boss: lay a GloomPool at the centre, send flops, blobs, some rain drops, Bloom spores and the hunt's wake through `feed`; lives about 30 / 18 s; cap 3 / 8 / 7.
  `on_blaze`: about 1.25% of her max HP per pool in the web, 7.5% at most, once a blaze; a player once a blaze through `GroupTactics.blast_hit`.
- Flood: `frozen` and `drown()`. Rot Tide: strands to the tide's edge feed pools; fire that reaches it takes that side down about 10 s; a valve calls `drain_side`.
- Two ember blooms near (8.6, -4) and (-8.6, 4) from the centre; one tip in the Lily.
- Freezes: draw each effect and load her, frog and leechling models once, out of sight but in the camera's view, before the arena; spread the crush's bursts
  and `_add_piece` over frames.
- Pace: shorter `ATTACK_GAP` and `RISE_TIME`, a blob or a small wave as she heaves up. `test_specimen_zero.gd:97` wants Zero's gaps (1.4 / 1.1 / 0.9) below hers.
## Next
1. Merge origin/main, run `check.sh --only gloam_matriarch,shot`.  2. Wire the pools into the boss.  3. Freezes, pace, tests, renders, docs.
## Start with
Skills: lean-session, session-sync, enemy-kind, benchmark, verify-and-ship. The brief: `docs/PLAN-revision-1.md`, B1. Check needed: `check.sh --region gloamfen --at dungeon`.
