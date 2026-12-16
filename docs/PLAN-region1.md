# Region 1 finish plan: Saltmere Flats + the Drowned Spire

**Status (15 Dec 2026): done.** Region 1's polish shipped in steps 47-70; this plan is kept as history. Current progress: `docs/ROADMAP.md`.

Planner and roadmap for taking region 1 from "mechanically complete slice" to "finished, shippable
first area". It condenses [ROADMAP.md](ROADMAP.md) Phases 1–3 (steps 3–12 there) into one tracker
with exit criteria. Step numbers continue from `main` (step 48 is the last done); claim the real
number with `session-sync` before starting. Update the status column as steps merge.

## Definition of done for region 1
Region 1 is finished when a new player can, in one sitting of about 90 minutes:
1. Start in a camp that looks like the aether-tech outpost, learn guard / parry / tech / evolution by doing.
2. Cross Saltmere with music and ambience, fights readable at a glance, a story reason to go on.
3. Defend the Spire gate (siege), clear the Spire (hazards, secrets, mini-boss), beat the Leviathan.
4. See an ending beat, a record of the run, and goals that pull them back (Hard, replays, secrets).

Release gate (every step must keep it green): unit tests, `check.sh --smoke`; `--full` for dungeon,
boss, forge, save or Hard changes; `hitbox_audit` 0 flagged; perf within `docs/perf` budgets.

## Status board

| # | Step | Roadmap ref | Depends on | Check needed | Model | Status |
|---|---|---|---|---|---|---|
| 47 | Leviathan balance | P1.1 | – | boss bot | light | ✅ done |
| 48 | Combat readability (R1–R5) | P1.2 | – | smoke | light | ✅ done |
| 49 | Frontier Camp built (C1–C4) | P1.3 | – | smoke + camp renders | **big** | ☐ ☑ |
| 50 | Music and ambience (M1–M4) | P1.4 | – | unit + listen | **big** | ☐ |
| 51 | Environment kit: gate, cliffs, Spire kit, life (E1–E4) | P1.5 | – | smoke + bench | **big** | ☐ |
| 52 | VFX moments (V1–V4) | P1.6 | – | smoke + sheets | medium | ☐ |
| 53 | Goals between runs, first pass (G1, G4) | P1.7 | 49 (camp plaque) | unit + smoke | light | ☐ |
| 54 | Siege core at the Spire gate | P2.8 | 51 (gate landmark) | full | **big** | ☐ |
| 55 | Wards (6 wards, 3 tiers) | P2.9 | 54 | full | medium | ☐ |
| 56 | Heart wave, rot caches, graft, replays | P2.10 | 54, 55 | full | **big** | ☐ |
| 57 | Premise + quest chain + closing beat + quest log | P3.11 | 54 (hooks) | smoke | medium | ☐ |
| 58 | Onboarding: practice ring, field prompts, evolution hint (O1–O3) | P3.12 | 49 | smoke | medium | ☐ |
| 59 | Region 1 polish pass: full playtest, balance pass, perf bench, bug list | – | all | full + balance + bench | light | ☐ |

## Milestones
- **M1 "Looks and sounds finished"** (steps 49–53): the first minutes and every fight feel complete.
  Steps 49, 50, 51 touch different files and can run in parallel sessions; 52 follows; 53 last.
- **M2 "Has a beginning"** (steps 54–56): the siege gives the Spire a front door and a reason.
  Strictly sequential; 54 is the riskiest (lanes in Saltmere's map), so give it a fresh session.
- **M3 "Has a story and a tutorial"** (steps 57–58): can run in parallel with M2 once 54's hooks exist
  (57) and the camp is built (58).
- **M4 "Ship region 1"** (step 59): playtest with fresh eyes, balance pass (`balance_run.gd --full`, 3
  at once), `bench.sh`, fix list, then tag the slice.

```
49 camp ─┬─────────► 53 goals ─┐
50 music ┤                      ├─► 59 ship
51 env ──┼─► 52 vfx             │
         └─► 54 siege ─► 55 ─► 56 ─► 57 story ─┤
49 camp ──────────────────────► 58 onboarding ──┘
```

## Per-step exit criteria
- **49 Camp:** no grey boxes or floating labels; stalls have keepers; holo signs; Portal is the centrepiece; art README §6 look kept.
- **50 Audio:** each area has an ambience bed plus one-shots; explore/combat/boss layers cross-fade with a minimum hold; stingers for ambush, clear, boss phase, level-up, evolution, chest; all synthesised, documented in `docs/audio`.
- **51 Environment:** Spire gate reads as a landmark from the field; no stepped boxy cliffs along the track; Spire wall/pillar/arch kit and one signature prop per room theme; ambient life; draw calls inside budget.
- **52 VFX:** level-up, evolution, chest, loot-to-player, spell impacts and statuses all have a moment; glow on aether only.
- **53 Goals:** 20–30 region goals (some hidden), claimed in camp; records plaque.
- **54–56 Siege:** wins unlock the Spire door (existing saves count as won); six wards with tier-3 forks; Rotbloom heart follows GDD 18; harder replays; bot completes it.
- **57 Story:** premise, short chain (reach gate → win siege → clear Spire → find shaft), closing beat after the Leviathan, quest log menu.
- **58 Onboarding:** dummy with a slow tell; prompts finish on doing (hit, charge, guard, parry, swap); first-time field prompts; first evolution explained.
- **59 Ship:** two clean full bot runs (Normal and Hard); balance report within GDD 09 targets; bench within budgets; no known crash or softlock.

## Risks and calls to make
- **Siege vs. existing saves:** keep "existing saves count as won" so nobody is locked out.
- **Perf:** step 51 adds the most geometry; use instancing, bench before and after.
- **Scope creep:** the bestiary, cosmetics, the Deep and region 2 stay out of this plan (ROADMAP Phases 4–6).
- **Open decisions for you:** (1) delete the ~30 stale branches (ROADMAP Phase 0); (2) is the siege required before the Spire, or optional with a bonus; (3) do you want music in a particular mood (default: sombre moor, tense dungeon).

## How to run each step
Fresh session, short prompt, e.g. "Step 50 from docs/PLAN-region1.md using the sfx skill", start with
`lean-session` and `session-sync`, merge to `main` once verified, tick the status column.
