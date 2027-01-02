# 18 · Bosses: what makes them worth fighting

Step 44 rebuilds the Spire Leviathan from the ground up, in how it fights and in how it looks.
This page collects the research behind it as rules for every boss, then gives the Leviathan's
new spec. GDD 08 (Behaviour) and 09 (the Spire's numbers) point here.

## What the research says

**The homage's own bosses.** In the mid-2000s creature action RPG this game nods to, the bosses
people remember are the ones with a readable trick, not the biggest HP bar. Guides for its
mammoth boss tell you to run when it charges, because it crashes into the wall and is stuck
there: *that* is when you hit it. Its scorpion boss is about one move to respect (the lightning)
and long-range play. Its first jungle boss works because two friends with pistols can split its
attention. The same game is also remembered (and reviewed) as punishing and grindy: bosses that
take ten tries because they are HP sponges with few openings. The lesson is to keep the trick
and drop the sponge.

**Action-game design writing** (Game Developer, PC Gamer, GamesRadar, designers' blogs on Hollow
Knight, Black Myth: Wukong, Death's Gambit, Saros, Monster Hunter):
1. **Telegraph, then punish.** A boss is a rhythm: a readable wind-up, the attack, and a
   window to hit back. The window is the reward for reading the tell. Without one, the only
   skill is dodging, and the fight is a wait.
2. **The boss makes its own openings.** The best windows come out of the boss's own big moves
   (the mammoth stuck in the wall, a slam that leaves an arm in the ground), so learning the
   pattern and finding the weak spot become one skill.
3. **Aggression is rewarded.** A stagger (break) gauge that fills as you hit and knocks the boss
   down when full gives a player who stays close a big payoff (Wukong's "several clear stagger
   chances" for early bosses).
4. **Parts that break change the fight.** Monster Hunter's part breaks are both a reward (extra
   loot) and a tactic: break the part and the move that came from it gets weaker or stops.
5. **Phases change the question, not just the speed.** Two or three phases, each adding a
   mechanic or changing the arena, so the fight tests what you learned in a new way.
6. **The arena is part of the fight.** Hazards, a floor that changes, space that shrinks.
   A boss built around one room is more memorable than one that could stand anywhere.
7. **Adds are seasoning.** "Shoot the boss, clear the army, repeat" drags. Summons only if they
   change what you do; never as padding.
8. **Fair means you know why you got hit.** Every hit traces back to a tell you could have read.
9. **Co-op wants split attention.** A boss that turns to one player gives the other a free side.
10. **Spectacle sells it.** A big entrance, a roar at each phase, an arena that reacts.

## Rules for every EvoShard boss
- **A loop, not a timer.** Each boss has a rhythm of *tell → attack → opening*. At least one of
  its own moves leaves it open (stuck, stranded, dazed) for 2.5–5 s, and that is where most of
  the damage is meant to come from.
- **A break gauge.** Damage fills it (doubled during an opening); full, the boss is **toppled**
  for about 5 s and takes ×1.5 damage. The gauge needs a bit more each time. Shown under the HP bar.
- **A breakable part**, hittable mainly during openings. Breaking it weakens a named move and
  pays out extra loot.
- **Three phases**, each adding a mechanic and changing the arena, announced by a roar.
- **The dungeon's hazards come back** in the arena, combined: the boss is the final exam of the
  dungeon's theme (GDD 14, "teach then combine").
- **Elite gate (reusable, step 291):** `Enemy.begin_elite_gate(kinds, count)` shields the boss (Immune, blue shell) until `BossAdds` are all dead; `gate_text()` feeds the boss bar ("Destroy the elites: n/N"); `gate_open` fires when it drops. First user: the Custodian; Specimen Zero and Patient Nine (step 664, which added `p_variant` and `spots`) reuse it.
- **No padding adds.** A boss may summon adds only when they gate something (a shield, a gate, a phase)
  or carry a mechanic, or are the fight's deliberate pressure (the Thornwarden's elites, scaling +1 per
  difficulty step; the Royals' guards, step 360; Patient Nine's two gates are the owner's wish, step 664). All go through the shared `BossAdds` helper (`scripts/enemies/boss_adds.gd`): elites
  entering via `SpawnStyle`, tracked, `all_dead` signal. Never filler that only soaks time.
- **Every hit is telegraphed** in red (a held tell pose plus a circle, cone or line); openings
  read in blue text ("Stranded!", "Toppled!").
- **Hard** shortens the gaps, not the warnings, and adds one attack ([Hard's extra attack](#hards-extra-attack-step-388)).
- **Boss move kit** (step 299, plan row R4-04; Region 4's Royals and the Zenith Sovereign): a move that another boss
  may borrow is a `BossMove`, not code inside the boss: tell → attack → the opening it proposes, one hit shape that is
  both drawn and tested, sounds from the contact frame. The borrower's tell is never shortened and it keeps the
  move's element. Specimen Zero and earlier bosses keep their inline moves.
  Step 386: `silent` moves never drive the host's pose (the Astrarch's trickle), `tell_left()` tells a host when to turn to the first
  line of its blow, and roars, landings and bursts share `WaveRing.pulse`. The Solarch faces where it will land and lands on bent legs;
  a new Lunarch phase is a cry with a push (never off an isle); the Sovereign always travels home after a topple, before the floor can break.
- **The room is part of the fight:** [the boss arena standard](#the-boss-arena-standard-step-663) below.

### The boss arena standard (step 663)
Owner, playtest 6: "The Boss rooms should always have built in hazards that require strategic good positioning and movement to attack during damage
phases." It replaces the old rule that a quiet room is the reward for an opening. **On trial:** Klaxon and Vesper came first, Specimen Zero follows since step 665. The owner
accepted the first two without playing them, so how live rooms feel is still unjudged ([PLAN-playtest-6](../PLAN-playtest-6.md), item S).
1. **Awake from phase 1.** A room hazard runs within 10 s of the start, without the boss casting it.
2. **Openings stay live.** Every opening of 2.5 s or more sees at least one room event reach the boss's side. It moves you round the boss, not away from it.
3. **Topples are the reward.** Half pace (`Tuning.BOSS_TOPPLE_PACE`, `Knellborn.room_pace`), never fully off.
4. **Always a place to hit from.** At least a third of the boss's edge is safe at any moment, one step away.
5. **Every phase changes the floor,** not only the speed.
6. **Only this place.** The hazard comes from its dungeon, and you can turn at least one against the boss.
7. **Fair.** Full warning on every mode, and at most two red shapes on you at once.

Rules 1, 2 and 4 are measured by `tests/arena_standard.gd` (`test_arena_standard.gd`), which also lists the bosses not rebuilt yet (`NOT_YET`): a rebuilt one gets a line in
its `dangers()` and leaves the list. The three that pass were judged by reading, not measured. The second half of rule 6 (turning a hazard on the boss) is **not** built for
Klaxon or Vesper, so the trial asks one question only. The Solarch's court and the Royals' star-strikes still stop in a topple, against rule 3; they stay so until the owner has judged.

| Boss | Room hazard now | During damage windows | Verdict | Row |
|---|---|---|---|---|
| Patient Nine | Wall lasers from the start: one line, then two, crossing, three; vents from half health | A line across it each time it is stuck or toppled; half pace in a topple | Rebuilt, not judged in play | done (664) |
| Astrarch | Stars on its walls fire lines across the floor: one from the start, two from phase 2 | The lines, at its side; half pace in a topple | Built, not played yet | done (666) |
| Custodian | A coolant curtain with one dry gap from the start, two shock plates by turns; four from half health | The curtain comes to it and crosses it; half pace in a topple | Rebuilt, not played yet | done (680) |
| Thornwarden | Briars run wall to wall from the start; from half health they leave hedges | A briar through him each time he is stuck or kneels; half pace while he kneels | Rebuilt, not played yet | done (680) |
| Klaxon | Charged plates: 6 from the start, 12 from phase 2 | The plates, at full pace; half in a topple | On trial | done (663) |
| Vesper | A comet from the start, two in the dark, four in phase 3 | The inner circle's comets come and run round it; half pace in a topple | On trial | done (663) |
| Specimen Zero | The containment line from the start; coolant, then lasers and belts | The line comes through him about every 3 s; half pace in a topple | Rebuilt, not played yet | done (665) |
| Lode Warden | Ore carts and dragged iron from the start, more in phase 2, the roof in phase 3 | Iron through where you stand, and a cart if it hangs across a rail; half pace in a topple | Rebuilt, not played yet | done (667) |
| Tolmarrow | Six bells toll by themselves: one from the start, two in sequence from phase 2, faster in phase 3 | The nearest bell tolls as it falls; half pace in a topple | Rebuilt, not played yet | done (668) |
| Sluiceguard | An edge geyser's water marches in to you, three bursts about every 10 s | The next march comes at once when he is parried | Rebuilt, not played yet | done (679) |
| Bellwether | Sour ground crawls after it: one patch from the start, two from phase 2 | One wells up at its side and creeps round to you; half pace in a topple | Rebuilt, not played yet | done (679) |
| Wickgulper | Two of the cave's hazards from the start, four in phase 2 | The cave strikes beside it, again and again; longer rests in a topple | Rebuilt, not played yet | done (679) |
| Lunarch | The sea washes over the isle on its own clock; bridges fade from phase 2 | A low wave across it; longer rests in a topple | Rebuilt, not played yet | done (679) |
| Zenith Sovereign | Her rings by turns sweep a low beam round her; isles in phase 3 | A beam in every lock; longer rests in a topple | Rebuilt, not played yet | done (679) |
| Matriarch, Leviathan, Solarch | Pools and tide; storm and water; flares and mirrors | Live | Pass | - |

### The last five rooms (step 679, playtest 6 row B7)
The smallest change that meets rules 1-4 and 7 for each; as with Klaxon and Vesper, none of them can be turned on the boss (rule 6's second half).
`RoomClock` (`scripts/enemies/room_clock.gd`) keeps the time: an opening brings the next event forward, a topple stretches only the rests, and nothing
begins while two red marks are on you. What bursts beside a boss never throws you (`throws`): the first try did, and doubled the Sluiceguard's fight.
- **Sluiceguard** (`SluiceSurge`, `Tuning.SLUICE_SURGE_*`): three small geysers march from an edge vent to where you stand beside him. Gentle on purpose: half a geyser's damage, the vents'
  whole second of warning, one march at a time however many guards there are, and none begins while anything red is on you.
- **Bellwether** (`Bellwether.CREEP*`): 2 m/s round the ram, so a walk outpaces it. It marks its spot for a second, slows, then poisons after half a second in it. None while
  it tolls or roars.
- **Wickgulper** (`GulperLair.strike`, `Tuning.WG_CAVE*`): the strike is the one of the cave's pair that falls or bursts by itself (geyser, crystal, rocks, basalt pipes);
  mire and spores would only lie there. A shake of the head (0.8 s) is too short for one.
- **Lunarch** (`Lunarch._tick_sea`, `Tuning.LU_SEA_*`): a `MoonHazard` tide from 6 m beside the moth, on its isle. A tide and not a well, because a well throws you
  whatever isle you stand on. It waits for the moth's own rings, the mirrors and a flight.
- **Zenith Sovereign** (`_tick_hands`, `Tuning.ZS_HAND_*`): the Sun, Moon and Star by turns lay a beam as long as their ring is wide, starting beside you and
  turning past you the way that ring turns. Low: jump it (step 687: quick and narrow enough that a real jump beside her clears it; its damage is the owner's choice, "I want it to be hard"). None begins over a Conjunction or an echo; a broken gem takes its ring out of the turn; in phase 3 it stays on the
  dais, so whoever is at the mirror is left alone.

## The boss is the danger in its own room (step 703)
The critic ([review](../reviews/2027-01-01-difficulty.md)): up to region 3 a boss's called Elites hit two to five times harder than the boss, so the lesson was "kill the hopper". The Elites stay (owner's wish), softer, and the boss hits harder.
- `Tuning.BOSS_ADD_DMG`: called Elites' share of their damage, and of Normal's blow cap (`Enemy.blow_cap_share`): ×0.5 for the Thornwarden, Patient Nine and the Custodian, ×0.65 for Specimen Zero.
- `Tuning.BOSS_OWN_DMG`: the boss's own blows: Thornwarden ×3.6 Normal, ×3.2 Hard (×2 before step 710), ×2 Very Hard and Nightmare (×1.3 and ×1 before step 715), and `Tuning.BOSS_HP` ×1.7 / ×1.5 HP on the first two, Patient Nine and Custodian ×1.5, Sluiceguard ×1.8 on Normal (step 704; his Elite is back beside him since step 715). Zero's are in `SZ_DMG_MULT`.
- A new boss that calls Elites: check in `balance_run.gd`'s `by` that it and its room deal more than they do. Numbers: GDD 09 "The critic's first three".

## Hard's extra attack (step 388)

Owner's ask: "in hard mode the bosses should get another attack you have to deal with and they should attack at a faster interval and this
should all scale up as you increase the difficulty". Two things, for all eleven bosses, growing with the mode and never on Normal:

| | Normal | Hard | Very Hard | Nightmare |
|---|---|---|---|---|
| Quiet between moves (`Tuning.BOSS_GAP`) | ×1 | ×0.75 | ×0.6 | ×0.5 |
| Extra attack: own moves between two of it (`HARD_MOVE_EVERY`) | – | 3 | 2 | 1 |
| Extra attack: strikes in a row (`HARD_MOVE_STRIKES`) | – | 1 | 2 | 3 |

- The gaps were ×0.85 / 0.72 / 0.6, and the four mini-bosses had none; theirs is the rate their cooldowns run down. The mode never
  pushes a gap under `BOSS_GAP_MIN` (0.4 s).
- **It takes a turn of its own** in the rotation (`Enemy.hard_move_time`, `HardMove`), the second move of the fight first, so it never lands
  on top of another move; the Royals' star-strikes wait for it. A topple, a roar or a stun ends it at once.
- **Its warnings are the same length on every mode.** One strike's blow (`HARD_MOVE_BLOW`, in each boss's own scale) is 9–26% of a built
  player's HP on Hard and at most 45% on Nightmare (`tools/boss_hits.gd -- boss=hard`).
- One kit move (`HardStrike`) with four shapes; each boss has the one whose answer its own moves ask for least:

| Shape | Answer | Bosses |
|---|---|---|
| Rings: low waves run out from it | jump each one | Sluiceguard *Undertow*, Spire Leviathan *Riptide*, Solarch *Sunquake* |
| Chase: blasts where you stand (two more than the strikes) | keep moving | Thornwarden *Grasping roots*, Specimen Zero *Core flares* |
| Lanes: three at once, one through you, each volley turned | step between two | Patient Nine *Live wires*, Lunarch *Moonbeams*, Zenith Sovereign *Zenith cross* |
| Wedge: all the floor round it but one blue slice | stand in the blue | Gloam Matriarch *Rot breath*, Custodian *Purge*, Astrarch *Eclipse* |

The Sovereign counts one of its long cycles as two moves. See the four with `tools/sh/render.sh hard_move_gallery out.png`.

## The Spire Leviathan (step 44)

*A drowned storm-serpent: an eel-dragon that lives in the flooded wells under the Spire's crown
chamber and drinks its lightning through a crown of aether crystals.*

### Look
- **Head:** a long, flat eel-dragon skull with a heavy underbite, rows of needle fangs, deep-set
  scowling eyes, swept-back cheek spines and two pairs of membraned gill fans; long chin barbels.
  Dark sea-green back, pale bone belly, aether-blue photophores along the jaw.
- **Crown (breakable):** five aether crystals growing from the skull. Lit, it glows; broken, it
  is gone (shards burst off) and the stumps stay dark.
- **Body:** one smooth, sinuous body that rises out of a well and arcs to the head (a tube
  rebuilt every frame along a curve, with scale rows, a dark dorsal stripe, a pale belly and a
  line of photophores), with ribbed sail fins along the spine. The body visibly enters the water;
  foam rings where it breaks the surface.
- **Arena (the Drowning Well):** the old box obelisk becomes a storm pylon, a cluster of aether
  crystals on a stone plinth that pulses when the storm comes. Four flooded wells with stone
  rims sit around it, one per quarter. In the last phase the water rises along the walls.

### The loop
1. **Submerged** (untargetable): foam and ripples boil at the well it will rise from (the tell
   for *where*).
2. **Breach:** a red circle around that well, then it bursts out (damage, spray).
3. **Surfaced:** the head hangs over the well's rim, turning to follow you, and throws a short
   string of moves (two in the Tide, three in the Storm).
4. **Lunge (the signature):** it rears back (held tell, a 3 m wide red line toward you), then
   throws its whole head along the line and crashes onto the floor.
5. **Stranded (the opening):** its jaw is on the stones for about 3 s (4 s in the Drowning).
   The crown is in reach and every hit fills the break gauge twice as fast.
6. It drags itself back into its well and dives; repeat from another well.

### Moves
| Move | When | Tell | Hits |
|---|---|---|---|
| Breach | every rise | 0.9 s circle round the well | STR×1.95, Water |
| Snap | you within 6 m of the head | 0.7 s jaw open, 4 m cone | STR×2.65, Water, **blockable** |
| Tide sweep | middle range | 1.3 s, 150° cone, 11.5 m | STR×2.95, Water |
| Brine volley | you far away | 1.1 s, 3 circles at and beside you | STR×2.2 each, Water; each leaves a mire puddle (9 s, slows) |
| Lunge | ends every string | 1.3 s held rear, line up to 14 m | STR×3.55, Water; then Stranded |
| Chain lightning | Storm+, crown whole | 3 circles in a row on you, 1.0 s each | STR×2.4, Thunder |
| The storm (grid) | Storm+, every 16 s easing to 8 s at 0 HP | 3.2 s easing to 2.3 s: the 5×5 grid, safe tiles in blue, one always within 9 m of each player | STR×4.0, Thunder |
| Double lunge | Drowning | as Lunge, twice, the second from where the first ended | then a long strand |

### Step 51: harder, with a brood
- **Bigger zones:** breach circle 3.3 → 4.6 m, snap cone 4.5 m/70° → 6.5 m/90°, tide sweep
  9 m/120° → 11.5 m/150°, volley circles 2.0 → 2.8 m (five from the Storm on, landing in a ripple),
  chain lightning 1.8 → 2.6 m (four strikes in the Drowning), lunge line 3.0 → 4.4 m wide.
  Rears and gaps are quicker (`ATTACK_GAP` 1.7/1.5/1.25; strings of 2/3/3).
- **Geyser chase (Storm+):** seven vents burst one after another along a line that runs at you
  and bends toward where you step to (STR×1.7).
- **Tide cross (Drowning):** two long lines cross over the pylon, one through you, the second a
  beat later; the four corners are safe (STR×2.3).
- **The brood (`SpoutPup`):** every 20% of its health gone (80/60/40/20%) a Spout Pup rises from a
  well the boss is not using and lobs two blasts at where you stand (red circle, 1.15 s, 2.4 m,
  STR×1.15), every ~3.4 s (×0.92 / 0.86 / 0.8 on Hard / Very Hard / Nightmare; the circle's 1.15 s never changes, step 604), until killed. Never more than one per well; the boss avoids a held
  well when it can, and the pups sink when it dies. Bot: Spire run takes 315% of max HP at the boss.

- **Wall pipes:** eight iron pipes sit in the walls (two a wall; lanes run beside the wells, between
  pylon and wells, and along the walls). Every 9 / 7.5 / 6 s one glows red-hot and, after a 1.7 / 1.5 /
  1.35 s line telegraph (3.4 m wide, wall to wall), blasts a beam of water across the arena (STR×2.8,
  shoves you along the beam). The beam hurts for its first 0.5 s on screen, once a player, so walking
  into it counts (step 211; before, only its first frame did). In the Drowning two fire at once, one from each axis.
- **Water tornado:** after the *first* topple (from Very Hard up after *every* topple, never two at once: step 621) it summons one as it retreats. It lasts 20 s and drifts
  after the nearest player at 2.5 m/s (a walk is 6); its red ring (2.6 m) hurts every 0.8 s
  (STR×1.15) and drags you toward its eye. It fades if the boss dies.

- **Death sequence (about 6 s):** it is not removed at once (the loot and portal still come at the
  killing blow). It rears and thrashes in its well, shuddering, aether arcing off the head, splashes
  round the well and the pylon flaring; the crown shatters if it still stands; a last low roar; then
  the head crashes onto the stones (shock ring and splash), it lies still, drags itself down into the
  well (the storm goes out and the flood drains) and a final plume marks where it went.
  `SpireLeviathan._tick_death`; screenshot shots `death` and `deathcrash`.
Step 47 raised every blow but the storm ×1.3 (`SpireLeviathan.BLOWS`; GDD 09 Balance pass, step 47).
Step 211 (playtest: "its attacks barely hurt") raised them again about ×1.25 (the tide cross ×1.15, as both
arms can land), the pipe beam ×1.55 and the tornado ×1.65; the storm keeps its damage but comes sooner
and warns for less as the boss weakens (`storm_progress`, `STORM_CD`, `STORM_WARN`, `pick_safe_tiles`). `tools/boss_hits.gd` prints each as a share of the player's max HP.

### Phases
- **Tide (100–65%):** wells, snap, sweep, volley, lunge. Learn the loop.
- **Storm (65–30%):** a roar (pushes you back), the crown lights and the pylon wakes. Chain
  lightning joins the strings and the grid falls every 18 s, but **the grid only has 4 safe
  tiles while the crown stands**. Break the crown and the grid leaves 8 safe tiles and chain
  lightning stops.
- **Drowning (below 30%):** a roar, and the water rises along all four walls (a 3 m band of
  mire: you wade at half speed), pushing the fight into the middle. Shorter dives, shorter gaps,
  and the lunge becomes a double lunge with a 4 s strand at the end.

### Break gauge and crown
- **Break gauge:** fills with damage taken (×2 while Stranded). Full at 10% of max HP, then
  ×1.25 more each time. Full = **Toppled** for 5 s: it collapses where it is, takes ×1.5 damage
  and can't attack. Attacks already telegraphed still land (you were warned).
- **Crown:** dark and safe in the Tide; the Storm's roar lights it (step 604), and from then on hits while Stranded or Toppled
  damage it (12% of max HP). Broken: a burst of
  shards, "The crown shatters!", the crown mesh goes, the storm grid gets 8 safe tiles, chain
  lightning stops, and the kill drops one more loot roll, and a Prime Heart even after the first kill (GDD 07).

### After the combat review (step 604)
The first `studio-review` found that most builds broke the crown in the Tide and could skip a phase in one topple.
- **The hold:** the later bosses' rule (`RoyalPressure`, no guards or circles). A phase can't end before two moves, and the last one owed
  must be the **lunge**. Held, it hurries: the shortest dive, no storm or Riptide, one move, then straight to the lunge, whose first
  crash ends the hold. After a topple the gauge stays empty for two moves.
  A topple that reaches the hold ends in 0.8 s (`HELD_RISE`), so nobody waits beside a boss that takes no damage.
- **One move at a time:** the next waits for the last one's first blow + 0.15 s (`blow_times`, `BLOW_SETTLE`), whatever the mode's gap.
  Trailing pieces (geyser vents, outer gobs) may still overlap it; Hard's Riptide waits for those too.
- **Measured** (`balance_run.gd --spire --normal-only --stage`, two runs each, old → new): the bot's fight 30 → 44 s on Hard, 47 → 69 s on Nightmare;
  it is held for about 29% of that, dives included. Boss-room damage 370 → 519% of max HP on Hard, 1212 → 1318% on Nightmare. Few runs: a direction, not a target.
- **Tide sweep:** 1.1 → 1.3 s, and the head's swing lands with it: at a plain run you can leave it from right at its mouth.

### Distorted twists (step 166, plan row B13b; GDD 22)
A Distorted run may twist the Leviathan (`SpireLeviathan.twist`, set by `Distortion.empower`). Both keep the
tells and the openings: only the order of the fight changes.
- **Roused boss** (`phase2`): it starts in the Storm. The crown is lit, the pylon storm and chain bolts run
  from the first breach, the geyser chase and the 6 s pipe cadence apply, and the room says so ("The crown
  lights and the pylon wakes"). The Drowning's rising water still waits for 30% HP. It does not roar at the start.
- **Borrowed fury** (`borrow`): in phases 1 and 2 it adds the Drowning's **tide cross** (two lines over the
  pylon, one through you; the four corners are safe) to its moves. Same tell as in phase 3.
- **The Gloam Matriarch** takes the same two (`GloamMatriarch.twist`). **Roused boss:** she starts in the Bloom
  (the mere risen, the islands in bloom, spore blooms from the first seconds, the room's Bloom message); the Rot Tide
  still waits for 30% HP. **Borrowed fury:** her Lily and Bloom rotations add the Rot Tide's root lines (same
  stomp tell, same 0.8 s closing rings).

### Co-op
It turns to the nearest player, but every lunge goes at the player it didn't lunge at last, so
two players take turns being the bait while the other gets free hits from the side.

### Numbers
HP is unchanged (base 3400, +240/level). Attack gaps 1.7 / 1.5 / 1.25 s by phase (`ATTACK_GAP`); dives 2.0 /
1.7 / 1.3 s. Hard: ×0.75 gaps (step 388) and ×2.5 damage, Very Hard ×2.5, Nightmare ×2.1 (`Tuning.LEVIATHAN_MODE_DMG`, step 702, GDD 09; ×3.5 and ×4.5 before); warnings unchanged. No Stormwing adds any more (rule 7): the
Drowning's rising water is what changes the fight.

- **Playtest 1 tuning:** the Spire Leviathan has +20% base HP and +10% Defense on every mode (`Tuning.LEVIATHAN_HP_MULT`, `LEVIATHAN_DEF_MULT`); the break gauge and crown scale with its HP. From Hard up it has ×2 HP and the Gloam Matriarch ×1.75 (`Tuning.EARLY_BOSS_HP`, step 385, GDD 09). Chip drops are 15% more likely (`Tuning.CHIP_DROP_MULT`, GDD 07).

## The Gloam Matriarch (steps 156-157, plan rows 137-138; shots, step 711)

*A colossal toad queen in Blightroot Hollow's flooded arena (`M`), a venom sac swollen on her back. About 5 m tall (step 162:
×3.0 the toad rig, radius 2.7): a thorn crown, a fanged maw, a moss mantle hung with roots (art README §5).*
`GloamMatriarch` (`scripts/enemies/gloam_matriarch.gd`) is the Leviathan's skeleton: a `Stage` machine in
`_physics_process`, `modify_incoming`/`receive` for the opening, gauge and sac, a `hold` flag, `drop_point()`,
`clear_arena()` on a knock-out. She never walks.

### Arena
35 × 35 m. Four root pillars at (±8, ±8) round the middle (`RootPillar`, `pillar_points`; they stop her tongue and shots, and
she can pull each down on herself once: step 391 below). Eight
lily islands (`spore_points`) in two rings. The **mere** is a band of mire along the walls: 2.5 m in the Lily, 5.5 m
in the Bloom ("the mere rises").

### The loop
- **Croak and swell** (held tell, 1.2 s) while a red shadow (r 4.4) fills where you stand; it fills as she lands.
- **Leap** (0.8 s): her own stage, an arc from her spot to the shadow (as the Leviathan's lunge: she is in the air the
  whole way, never teleported). Out of reach and out of the `enemies` group in the air. The landing keeps 4 m off
  the walls and clear of the pillars.
- **Belly-flop:** unblockable in the shadow; anyone under her is pushed clear; a pool of **gloom** (r 3.2) spreads (step 577 below).
- **Sunk** to the hips for 3 s (`Tuning.MATRIARCH_SUNK`; 3.5 s in the Rot Tide): **the opening** (×1.5
  damage, break gauge ×2, the sac in reach from every side). "SUNK · STRIKE NOW" under her bar.
- **Tongue lash** (second string, 5 m or more away): a red lane (16 m × 1.6, cut short by the first pillar or wall,
  1.0 s), then whoever is in it is hit and dragged in. A miss **lodges** the tongue for 2 s (`MATRIARCH_LODGED`): a
  short opening, the same multipliers. If the lane meets a pillar, she wraps it (step 391 below).
- **Bog Flood** (step 202, from a playtest note: "the boss room needs more going on; jump on lilypads to stay out
  of the damage"; Bloom and Rot Tide): her own move turns the floor into the puzzle. She croaks (the usual tell
  and red shadow) and **leaps to the middle**; six **lily pads** ring it (`FLOOD_RING` 6.6 m, 3.1 m wide, one
  jump up) and rise while she is still in the air, so they stand ready before anything hurts. She belly-flops
  (the usual circle), roars, a **red circle fills the whole arena** (`FLOOD_WARN` 1.5 s), and then the floor is
  live rot (`TOXIC`, the Hollow's own pool: poison, a share of max HP cut by Dark resistance; no extra
  damage rules). Standing on a pad or in the air above one is safe (`safe_above`). The flood runs
  `FLOOD_BEATS` 2 beats (step 711: was 3, most of it waiting) of 3.5 s; each beat **the set of up pads shifts** (three of six; the sets turn round the ring
  each flood, so the pattern is never the same twice) and the **new pads rise 1.2 s before the old ones go**; a pad
  about to sink shakes first (a cue besides colour). Every old pad has a new pad beside it, so the puzzle is a
  hop or two, never a long jump (unit-tested: gap at most `JUMP_GAP_MAX`, clear of the pillars, the flop
  circle and the tide valves). Spore blooms pause for the flood; she holds still and never attacks during
  it, and her break gauge waits (a full gauge topples her at the next hit after the flood). When it drains she
  is **stranded** (`Tuning.MATRIARCH_BEACHED` 4 s: x1.5 damage, gauge x2, sac in reach: "Stranded!"): the
  opening this move makes, so surviving the pads pays. Hard and up shorten her gaps only, never the flood's times.
- Rotation (step 711): Lily `leap, rings, tongue, leap, bite, fans`; Bloom `flood, spiral, hunt, rain, tongue, leap, rings, bite, rain, hunt,
  fans, leap`; Rot Tide `spiral, roots, flood, rain, leap, hunt, tongue, spiral, roots, bite, leap, rain` (the rain thins to two rows once the sac is
  burst). Too close for the tongue, she bites; too far for the bite, the tongue. Gaps 0.5 / 0.5 / 0.45 s by phase (were 1.0 / 0.85 / 0.7), with a
  light pattern in them; Hard and up scale them by the Leviathan's gap scale (`SpireLeviathan.mode_gap`); the warnings never change.

### The rework (step 391; owner: "more difficult and interesting … triple AAA feel")
She used to fall in half Specimen Zero's time, and a strong build skipped whole phases. Now every phase is played, and each new
move asks for something different and pays when you answer it.
- **The hold:** she shares the Royals' (`RoyalPressure`, no guards): no phase ends before two of its moves are done ("Unbroken"),
  and she can't be toppled twice in a row.
- **Mudwave:** after a flop or an eruption the mud heaps at the circle's edge (`WAVE_SWELL` 0.65 s; 0.45 before step 711), then a wave 0.6 m high runs out at
  7.5 m/s to 11 / 13 / 15 m by phase. Jump it. Whoever the blow already hit is spared its first wave. The Rot Tide's last flop sends two.
- **The pillar haul (her signature opening):** stand so that a pillar is in the tongue's lane and step out. The tongue wraps it,
  she hauls 1.7 s (a red lane from the pillar to her), and it comes down on her: **Crushed** 5 s at **×2** damage, the sac in reach.
  Each pillar falls once a fight; a retry stands them up. So: four big openings, and what you spend in the Lily you lack in the Rot Tide.
- **Bite:** a red cone (6.8 m, 110°, 0.85 s) when you hug her front, and after a caught tongue. It can be guarded. A miss sticks her fangs 1.6 s.
- **The Hunt** (Bloom on): she dives; out of reach, a wake stalks you at 5.0 m/s (5.8 in the Rot Tide; you run at 6) for up to 3.4 s, then
  stops: a red circle fills 1.2 s, and she erupts (r 4.4, unblockable, a mudwave) and is sunk. Two eruptions in a row in the Rot Tide.
  Whoever she surfaces or lands on is shoved out and passes through her until clear (step 456; solid at once, she pressed them through the floor).
- **Frenzy:** 1 / 2 / 3 leaps in a row by phase (was 2 in the Rot Tide only), each with its full croak; only the last sinks her.
- **Feast:** 9 s after a brood call she turns on the frogs still alive ("She hungers!", 1.8 s, a ring under each), then eats one
  every 0.4 s: +2.5% of max HP each, never past the top of the phase she is in. The frogs carry a mechanic now: kill them first.
- **On screen:** a real tongue (`ToadTongue`), mud and venom splashes (`WaterSplash.MUD` / `VENOM`), an
  opening roar, and a 5 s death (she thrashes, the sac gives, she crashes over, the mud takes her) with the camera held on the room
  (`death_scene_left`). XP, loot and portal still come at the killing blow. Look at it: `tools/sh/render.sh screenshot_matriarch out.png reel`.

### The gloom (step 577; owner: "too much waiting; make her gloom matter")
Her pools are one thing now: **gloom** (`GloomPool`, one node and one shader sheet, so a new pool builds nothing). Standing in it is the Hollow's
toxic pool as before (half speed, a 0.5 s warning, poison).
- **It creeps and joins up.** A pool widens 0.1 m a second and puts out a strand to the nearest pool in reach (0.5 m/s, 1 m wide, a jump clears it).
  Left alone, a pool dries up after 30 s (a flop's) or 18 s (a spore's). A heavy blow (finisher, charged, blunt or crushing) beats a small one back.
- **There is always a dry way across.** Pools, strands and the tide's edge never close a ring, and two pieces that are not joined keep 1.7 m between
  them (unit-tested on random fights with a flood fill). At most 2 / 8 / 7 pools by phase; none under a tide valve.
- **Fire runs through all of it that is joined.** A fire spell, a fire weapon, anything burning that stands in it, or an **ember bloom's** coal
  lights a pool: a Flashfire's own red circle (0.8 s), then it goes up, and the fire runs on along the strands at 9 m/s.
- **Lure her into it.** Caught in a blaze (sunk is best) she loses 1.25% of max HP for every pool in the web, 7.5% at most, once a blaze, with the
  opening's multiplier and the break gauge on top: a web of four under a sunk Matriarch topples her. Her frogs and Leechlings lose half their HP. A player in
  it is hit once (1.2×STR, cut by Fire resistance, capped as a Flashfire is).
- **Ember blooms:** two fen flowers with a live coal, a blue ring at the foot, at (8.6, −4) and (−8.6, 4). Any blow, round, spell or blast knocks the coal
  away from you into the gloom ahead (10.5 m) or 7 m on; another grows in 9 s. So every form and weapon can clear a web (unit-tested), and one who never does can wait it out.
- **Each phase uses it its own way.** *Lily* teaches: two pools at most, one tip on screen. *Bloom* spreads it: spore bursts seed it and the hunt's wake
  smears it, and the Bog Flood drowns it all, so burn it before the floor goes. *Rot Tide:* a strand that reaches the tide is fed by it and never dries, but
  fire runs back along it and burns that side's tide off for 10 s. Turning a valve drains that side for good and dries the gloom near it.
- **Less waiting.** The gaps are a third shorter and she gets up in 0.65 s (was 0.8). (The glob and low wave she threw as she got up, and the rain's falling
  drops, became shots in step 711.) Measured with
  `tools/matriarch_lab.gd pace` (dead air: no threat and no opening): Normal 53 / 35 / 28% → 29 / 19 / 21% by phase, Hard 49 / 34 / 27% → 32 / 23 / 19%; the longest quiet 9.4 → 5.7 s.
- **She is a harder fight than before, and that is accepted** (owner, 28 Dec 2026). Fight length is unchanged (`royal_run.gd`, Normal at 100 / 200 / 400 dps:
  169 / 94 / 80 → 170 / 87 / 70 s). `matriarch_lab.gd hurt` plays a careful player: one who stands on the lip of the creeping gloom takes about twice as much
  in the Bloom and the Rot Tide, most of it poison.
- **No freezes:** `GloamWarmup` draws each of her effects once when the dungeon is new, and a big blow's pieces and bursts come over several frames (`docs/perf/README.md`).

### The venom weave (step 711; owner: "much harder … light bullet hell attacks and very little downtime")
Slow shots are threaded through everything she does. They replace the falling rain, the glob and the low wave she threw as she got up.
- **A shot** (`GloamShots`, one node, at most 120 in the air) buds first: it swells where it will leave from while red arrows on the floor run the way it will go (0.65-0.9 s, the
  same on every mode). Then it flies straight and level at 4-5 m/s; you run at 6. White heart, red shell, dark rim and a ring on the floor under it. Pillars that stand and the
  arena's walls stop it. Jump it, guard it or parry it. One hit, then 0.6 s in which none can hit you, and each further hit of one pattern does three quarters of the last.
- **Each pattern asks for something else.** *Fans* at you, five then four by turns: step half a pace, then stand. *Rings* with three gaps, the next ring's half a gap on: walk to one. The first
  ring's gaps are never where you stand. *Spiral* (Bloom on): arms that turn: walk round with them; in the Rot Tide it has three and turns back half way. *Rain* (Bloom on): rows
  driving in from the wall behind her with three lanes each, the next row's about 4 m to one side; nothing else of hers is threaded through it, and with the sac burst only two rows come (the bot
  always bursts it first, so the old rain never fell once). *Seep* (Bloom on): her own pools spit at you, so a burned floor is a quiet one.
- **They grow:** fans 2 / 3 / 4 and rings 2 / 3 / 3 by phase, two arms then three, rain 3 then 4 rows, gaps 3 then 2 shots wide.
- **Very little downtime:** a light fan or ring comes every 1.5 s or so between moves, as she croaks, calls and eats, and a ring leaks out of her while she is open (half pace in a topple or under a
  pillar). The big patterns leave her **winded** (1.6-2 s, an opening like a stuck tongue).
- **Kept:** the pillar haul, the Bog Flood, the gloom, the sac and the break gauge. **Cut:** the glob, its small wave, the rain's drops, one of the flood's three beats.
- **Measured** on the same main, the same seeds and the same bot hands (taught to see mudwaves, gloom and shots), 8 fights on Normal, 4 on the others; damage is % of max HP a fight:

| Mode (hands) | Damage | Falls | Fight | Hardest plain blow |
|---|---|---|---|---|
| Normal (average) | 169 to 303 | 0 to 0 | 85 to 120 s | 31 to 38 (a crit 47) |
| Hard (skilled) | 104 to 197 | 0 to 0 | 86 to 135 s | 24 to 26 |
| Very Hard (skilled) | 117 to 425 | 0 to 0.25 | 95 to 210 s | 19 to 28 |
| Nightmare (skilled) | 174 to 467 | 0 to 0.5 | 120 to 213 s | 30 to 32 |

  Every fight was won. Dead air (`matriarch_lab.gd pace`) by phase: Normal 30 / 19 / 18 to 9 / 6 / 9%, Hard 31 / 21 / 18 to 11 / 7 / 9% (the aim was 10; Hard's Lily misses by one). HP unchanged; her blows on Normal x1.3 to x1.6, above Normal
  x1.0 to x1.2 (`MATRIARCH_DMG_MULT`). On Nightmare over half of the damage is poison from the floor (tide, flood, gloom, spore clouds); the shots carry none.
  One whole pattern on a player who stands still is at most 2.7 shots' worth, about 47% of a bar on Normal (a shot is 17% unguarded).

### Break gauge and venom sac
- **Break gauge:** 15% of max HP (10% before step 711), ×1.25 each time; ×2 while sunk or lodged (none while crushed). Full: **Toppled** 5 s (×1.5, no attacks).
- **Venom sac:** 12% of max HP (`MATRIARCH_SAC_SHARE`), damaged by hits from her back 120° at any time, or from
  anywhere while she is open. Burst: the sac mesh goes (`Hips__sac`), "The venom sac bursts!", **only a thin rain** (two rows), and
  her flop pools shrink to r 2.0, the brood stops (live clutches are smashed, the living brood withers), and
  the kill pays one more `chest` roll, and a Prime Heart even after the first kill (GDD 07).

### The brood (step 157; "no padding adds")
The brood is the price of a whole sac, as the Spout Pups are the Leviathan's: a clutch is owed for every 20% of
her max HP lost while the sac is whole (`MATRIARCH_BROOD_STEP`, 4 at most). She drops it **as she heaves out of
a sink** (or gets up from a topple), never in the middle of the opening: an `EggCluster` 4 m behind her that pulses
2 s (smash it first and nothing hatches), then 2 Leechlings (`MATRIARCH_BROOD_COUNT`; no more than 4 alive, an owed
clutch waits). They take attack slots like any Leechling and **pay nothing** (no XP, shards or loot: TestArena skips
drops for `reward_mult` 0). Her death or a knock-out retry frees them.

### Phases (1 / 0.65 / 0.3)
1. **Lily:** leap, flop, tongue. Learn the loop.
2. **Bloom** (65%): a roar (pushes you back), the mere rises, **spore blooms** open on four lily islands at a time
   (red circle 1.6 s, then a spore cloud; the sets alternate every 11 s), and the spiral, the **rain** and the
   seep join (step 711, "The venom weave").
3. **Rot Tide** (30%, step 157): a roar, and the **rot tide** rises on all four sides: a `TOXIC` band 8 m deep
   along each wall (`TIDE_DEPTH`; it swallows the outer lily islands, the middle with the pillars and the inner
   islands stays dry). Wading in, it bubbles up first (the warning), then poisons while you stand in it.
   **Four valves**, one mid-side on the dry floor just inside the tide's edge (`valve_point`, reached without
   wading): turning one (`VALVE_TURN_SECONDS`, standing still) drains that side's tide (tag `gm_tide_<side>`) back
   to the Bloom's mire: slow, but harmless. That is the dungeon's valve puzzle in the fight: spend an opening on a
   valve or on damage; a drained side is where you punish her safely. "TIDE DRAINED n/4" under her bar. The valves
   reset with the fight (no save id). **Root lines** (`roots`): she rears and slams both forefeet (`gm_stomp`); on
   the contact frame a line of 7 root snares runs from her toward you, 2.2 m apart, one every 0.12 s, each with its
   own 0.8 s closing ring. **Frenzy:** a flop heaves straight back up (0.45 s) and she croaks again
   with the full tell; only the third flop sinks her (3.5 s). Spore blooms keep coming, so the tide (toxic pools),
   the spores and the roots, all three of the Hollow's hazards, and its valve puzzle are in the arena at once.

### Numbers
Base 3900 HP (+250/level) ×1.6 (`MATRIARCH_HP_MULT`, step 391), STR 36, her own blows ×1.3 on Normal (`MATRIARCH_DMG_MULT`, step 704); flop 2.7×STR, eruption 2.6×, bite 2.3×, pillar 2.0×, lash 1.5×,
rain and mudwave 1.3×, blob and blaze 1.2×. No new blow is above the flop. The kill opens a
return portal in the arena.

### Rewards, records, goals (step 157, as the Leviathan)
- **Drops:** her `boss` table, bumped to Epic or better on the Hollow's first clear; a **Prime Heart**
  (`Tuning.PRIME_MATERIAL`); a later kill pays it only for a burst sac, which also adds one `chest` roll.
- **Counters:** `gloam_matriarch` (the kill), `sac_burst`. **Records:** the Hollow's clear time and mode
  (`records_id` blightroot_hollow, as every dungeon); ranks in `Records.TIMES` (S 10:00, A 14:00, B 19:00, C 26:00,
  provisional until row 139).
- **Goals** (hidden until met): Queen of the Mere (kill), Drained Dry (burst the sac), Through the Hollow (clear),
  The Hollow, Harder (Hard), Quick Rot (clear in 15:00).
- **Evolution requirements:** no form past Advanced exists yet, so nothing new asks for her. The requirement kinds
  are ready for the Apex forms: `ITEM gloam_core` now reads the bag's boss materials too (it read only
  `items_held`), and `KILLS gloam_matriarch`, `DUNGEON_MODE` / `DUNGEON_TIME blightroot_hollow` read the counters and
  records above (unit-tested).

### Brood call and poison blob (step 289, playtest 3 E2)

Two more moves for the Matriarch, neither in the rotation (the call only from her idle, so never while she is sunk):
- **Brood call** every `MATRIARCH_CALL_CD` (18 s, first at 7 s): a held croak (`CALL_TELL` 1.4 s, the swell), then `BossAdds`
  brings `MATRIARCH_BROOD[mode]` (3 / 4 / 5 / 6) **Brood Frogs** out of the ground 8 m round her; never more than
  `MATRIARCH_FROG_MAX` (6) alive. A Brood Frog is a small skirmisher with one telegraphed hop-bite (low damage; each bite that
  lands applies Chill, the game's Slow, for 2 s), pays nothing, and dies with her. Their model is a shrunken Gloomtoad
  (TODO: a Blender froglet of its own).
- **Poison blob:** a red circle (2 m) for the 0.6 s wind-up and the 1.2 s flight, a physical hit where it lands and a pool of gloom. Since step 577 she
  throws it as she heaves up instead of stopping for it.

## Specimen Zero (step 247, plan row R3-16; step 258, R3-17 finishes it)
The Crucible's boss in arena M (7 × 6 cells, 35 × 30 m, entered from the north off shrine 3): the lab's first success,
a grafted creature locked in a containment harness mech (`SpecimenZero`, `scripts/enemies/specimen_zero.gd`; concept in
[PLAN-region3](../PLAN-region3.md) "Bosses", D12 "a clear step up"). Numbers live in `Tuning` (`SZ_*`) and the class.

### Look
A heavy mech biped (×2.2 its rig, about 5.4 m): hydraulic legs, a cage of alloy ribs round a swollen creature torso
with glowing splice seams, a core in its chest behind a collar ring (`Hips__core`), vent housings on the flanks, the
emitter array on its shoulders (two banks of three barrels, `Hips__array`, hidden when it breaks), the creature's
head pushed out through a steel collar, a grafted claw for a right arm and a harness ram for the left (31k tris).

### The loop
- **Flare (tell, 0.9 s):** the core flares, the beam's start lies red on the floor, and a **blue ring** marks where the
  tall beam will have its gap.
- **Sweep:** a clock-hand beam from the shoulders to the wall, two full turns (3.0 s each, a 0.5 s beat between;
  even hugging it the low beam crosses at 4 m/s, the lab lasers' jumpable speed):
  **low** first (0.5 m: jump it; it is measured from what you stand on, so a rail is no safe spot), then **tall**
  (2.4 m) with a 2.8 m radial gap (stand in the blue ring). Drawn as every laser is (`ArmBeam`, look A of step 648): arrows on the
  floor show the beam 0.7 s ahead.
- **Damage:** every blow is a share of its strength ×`Tuning.SZ_DMG_MULT` (2.35 / 2.1 / 1.7 / 1.2 by mode since step 703, as high as the Solarch's and Astrarch's 1.3x Zero allows; 1.8 / 1.6 / 1.3 / 1.2 from step 651; 1.2 on all of them before, owner, step 260): at least 20% harder
  than the Matriarch's, besides the harsher arena.
- **Vent (the opening its own move makes):** the harness overheats for `SZ_VENT` 3 / 3 / 2.5 s: ×1.5 damage, break
  gauge ×2, the array in reach from every side.
- **Lunge (second string):** a red lane and the slam's circle for 0.8 s, then it charges down the lane (0.45 s, its
  own stage, never a teleport; the charge hits whoever is still in the lane) and slams, leaving a shock puddle. It
  runs at least 7 m, so up close it charges through you: hugging it is no safe spot. A lunge that hits nobody
  **pins** its arm in the floor for 1.6 s (a short opening).
- **In a string (step 665):** the Breach and Meltdown open with it; 2 / 2 / 3 lunges in a row by phase (`SZ_LUNGES`), each with its whole tell and its own puddle; only the last can pin.
- **Sparks (step 665):** every slam spits 3 / 3 / 4 red circles (1 s tell, 2 m, 1.8×STR), the first where you stand, the rest at the same distance
  round the slam; each leaves a small puddle for 6 s. So the side you hit a pinned arm from is one you walk to.
- Gaps between moves 1.4 / 1.4 / 1.1 s (the Matriarch's 1.5 / 1.25 / 1.0 by phase since step 391); Hard shortens gaps, never tells.

### The room (step 665; "The boss arena standard")
- **Containment line** (`ContainmentLine`, `SZ_LINE_*`): one low beam from wall to wall that swings 7 m to either side of it at 4 / 4.5 / 5 m/s by phase from the first second,
  so it comes through him about every 3 s, openings included: hit from one side, hop it, hit from the other. Lit anew it warns 1.2 s, 4.5 m to
  the side away from you. In phase 1 it always runs north-south; later it turns a quarter each time it is lit.
- **One beam at a time:** it rests under its own beam, and while it lunges (a lane and sparks are two red shapes already). In Meltdown the scan and the patterns have the floor between
  its moves, the line every opening of 2.4 s or more.
- The boss drives line, coolant and belts (`_tick_room`), so all of them run at half pace in a topple.
- **The first prism** (north-east) and the receiver stand from phase 1, one blow apart. A dashed blue line on the floor shows where a beam would leave
  each prism; one that leads to the receiver is drawn whole and bright, and the receiver lights. The flood comes back into him as a blue beam.

| Move | Tell | Shape | Answer | Opening |
|---|---|---|---|---|
| Sweep, low | 0.9 s flare | a turning low beam | jump | after both turns: vent 3 / 3 / 2.5 s |
| Sweep, tall | the blue ring, from the flare on | a turning wall with a gap | stand in the ring | the same |
| Lunge, in a string | 0.8 s each | lane and circle | step off the lane | a missed last one pins, 1.6 s |
| Sparks | 1.0 s | 3 or 4 circles | step out, then round the puddles | none; they fall into the pin |

### Break gauge and the emitter array
- **Break gauge:** 10% of max HP, ×1.25 each time; full, it topples for 5 s.
- **Emitter array:** 12% of max HP (`SZ_ARRAY_SHARE`), hit from behind (a 140° arc) or while open. Broken: no full
  sweeps (a short low arc toward you, 110°, 14 m, then the same vent), the Breach's puzzle runs on the south
  wall's emitter, no more repair drones come (live ones leave), and the kill pays one more `chest` roll, and a Prime Heart even after the first kill (GDD 07).

### Repair drones (step 258)
While the array is whole, **two Repair Drones** fly in from the arena's corners at each 20% of max HP lost (four calls
at most; `Tuning.SZ_DRONE_*`). They fly to its shoulders (1.2 s, a flight, never a cut) and **tether** to the harness (a
red line) for 5 s; if either of a pair holds its tether, the harness reseals: the break gauge drains by half (once a
pair). They are its puppets: their own Mender brain is off, so they never heal it (D12), and they pay nothing. A job,
not padding: they come most when the vent is open, so the player chooses between the opening and the drones.

### Phases (1 / 0.65 / 0.3)
1. **Containment:** sweep, vent, lunge.
2. **Breach** (a roar): lines of coolant vents crack open along both axes, cutting the floor into quarters
   (`FloorHazard` COOLANT, 16 vents of 1.8 m: each warns, then erupts, neighbours never together, so a channel is crossed between
   bursts; they never reach above 0.4 m), two rail platforms ride across the channels (north and east) as the safe
   crossing, and **three more prisms** rise in the quarters (`PrismRelay.Prism`, a blow turns one a quarter turn). When the sweep passes
   a prism, the beam bends along the prism's arrow (`PrismRelay.trace`, blue: it hurts no one); a beam that reaches
   the **coolant receiver** on the east wall floods the harness and the sweep ends in a **long vent** (5 s, the biggest
   opening). After each flood the prisms jolt to new facings. With the array broken the emitter on the south wall
   fires through the two east prisms every 8 s instead (warned 0.9 s; in phase 1 straight into the first prism).
3. **Meltdown** (step 258, a roar): it tears free of the harness and turns **feral**: its gaps shrink (0.9 s), the
   lunge's dash is quicker (×0.8; the red lane's tell is unchanged), and **every blow sets you burning**. Every hazard
   of the Crucible at once: the Breach's coolant vents stay; the **reactor lasers** (`LaserHazard` SCAN, low, wall to
   wall) cross the floor, but rest while its own beam is up (flare and sweep), so one beam reaches you at a time;
   **conveyor belts** (6 × 6 m since step 665) in the four quarters drag toward the north-south coolant channel. The prisms still work, and
   its vent still opens after each sweep (2.5 s).

### Elite gates, tankier body (step 292, playtest 3 E5)
HP ×2.5 and defense ×1.6 (`Tuning.SZ_HP_MULT`, `SZ_DEF_MULT`); the break gauge and the emitter array keep the old HP's
shares, so topples and the array break come as often as before. Two **one-shot** gates (healing back above a line never
re-gates; they ride on the phases, they are not phases), both through `Enemy.begin_elite_gate` (blue shell, hits read
"Immune", the boss bar says "Destroy the elites: n/N"):
- **75% (`SZ_GATE1` = 3 / 4 / 5 / 6 Elites by mode):** it keeps fighting, but nothing hurts it and it **heals 1% of max HP a
  second up to 90%** (green motes, the bar rising). The last Elite's death ends shell and heal together.
- **25% (`SZ_GATE2` = 6 / 8 / 10 / 12):** if one blow crossed Meltdown's 30% too, Meltdown's floor comes first. It slumps
  **stunned** (no attack of its own, no heal) in its shell while the Elites burrow in on a wider ring. The arena's lasers
  take over: **cross, rotating pair and closing box** (`LaserHazard.CROSS / PAIR / BOX`, over the whole arena, one pattern
  at a time, one pass each, then the next; the Meltdown scan rests). Each opens with the rails' warning and the floor line
  (B5), but the quiet gap between passes is shorter (×0.5) and the beams quicker (×1.3), the boss's exception to GDD 14's
  "SWEEP_REST between beams" (the warning itself never shortens; it still rests while its own beam is up). The box closes
  to a 3 m square: run in or jump the low bars. When the last Elite dies it stays **dazed and open for 5 s** (×1.5, no
  break gauge), then fights its last phase with the patterns still running, slower (×1.0, gap ×0.8).

### Numbers
The Matriarch's stat row, unchanged (D12: a step up in what it asks, not in HP or damage; a unit test holds it);
sweep 2.4×STR, slam 2.7× (her flop's), the lunge's lane 2.0×, arc 2.0×. D12 asks about a third of max HP a hit:
`tools/boss_hits.gd -- boss=zero` (step 258, with step 260's ×1.2) measures it at the top of the band: on Normal
(Lv 52 vs 55) the sweep costs 19% of max HP, the slam 22%, the lane 16%; on Hard (Lv 67 vs 70) 28% / 31% / 23%, plus
Burn in Meltdown. Normal is still under D12's third: raising it more is the owner's call (R3-19 measures it against
the Matriarch). The stand-and-hit
bot (`check.sh --region aetherworks --at stand`: mortal, never dodges, never turns a prism) must lose.
Known gap: the Breach's floor is vent lines, not raised platforms over a coolant pool, so the rails are a safe
crossing rather than the only one (R3-17 can sink the quarters' edges if the fight needs it). The kill counts `specimen_zero` (and
`array_broken`) and opens the return portal.

### Patient Nine's pen (step 664, playtest 6 row B1)
Owner: "at 75% health he should summon 2 elites and then at 25% hp he should summon a super elite ... there should be lazers that shoot out of the walls at intervals."
- **Wall lasers** (`PenLasers`, `PenLaser`; numbers `Tuning.PN_LINE_*`): emitters ride a rail along the top of the walls, stop level with you and fire a tall line wall to
  wall. 1.0 s of warning on every mode, 0.8 s live, damage as any laser gate. First volley after 3 s. One line of a volley goes through where you stood; the others keep 5 m
  off it. Lines a volley: 1 → 2 side by side (from the first gate) → 2 crossing (from half health) → 3 (from the second gate). The rest between them is 3.2 → 2.2 s,
  × 1 / 0.85 / 0.75 / 0.65 by mode. No new volley during Hard's *Live wires*.
- **Openings:** each time it is stuck or toppled one line comes across it, on your side: hit, step, hit. Warnings still running give way to it. A topple halves the
  room's pace, vents too (`Tuning.BOSS_TOPPLE_PACE`).
- **Against it:** when it starts to drink, stand within 2.5 m (`PN_GULP_LANE`) of the row or column of its tank and the line goes through that tank: no heal, and 30% of its break
  gauge (`PN_BACKFIRE`).
- **Elite gates** (`PN_GATE*`): at 75% 2 / 3 / 3 / 4 Elite Gristlehops (HP × 0.8), at 25% 1 / 1 / 2 / 2 Super Elites (HP × 0.6, no helpers), out of the pipes over the
  tank mouths farthest from you. It is shielded meanwhile and keeps fighting, pipes and all, but doesn't drink, and a missed burst doesn't hold it. The volley is one stage
  lighter. When the last falls, its next move is the pipe run. No single blow passes a gate that hasn't begun (`hp_floor`).
- **Retry:** its death or a knock-out puts lasers and vents to sleep and removes the Elites; the six tanks are whole again when the doors shut (before, they stayed smashed).
- Bot (Normal, expected gear, immortal): 62-72 s over five runs, 16-25 s of it behind the shield. Hard 95-105 s, 28-33 s. Nightmare on region 3's gear 286 s, 127 s: far under-geared, a check that it works, not of balance.

### Region 3's three fights at a glance (R3-20, after R3-19: no retune)
| | Patient Nine | Custodian | Specimen Zero |
|---|---|---|---|
| Kind | mini-boss | mini-boss | boss |
| HP (base +per level) | 1,150 +100 | 1,350 +115 | 3,900 +250 |
| Opening its move creates | stuck half out of a tank after a missed pipe run | open back after its Lockdown vent | break gauge, then the emitter array |
| Phases | 2 (graft surge below half); Elite gates at 75% and 25% (step 664) | 2 (below half: Static rain and an elite gate, 3-6 Elites by mode) | 3 (1 / 0.65 / 0.3), Meltdown last; elite gates at 75% (heals) and 25% (stunned), HP ×2.5 |
| Bot fight | ~67 s (step 664) | ~77 s | ~61 s (R3-19, player Lv 52; the Matriarch 70-90 s) |
| Drop | Override Key | its unique | Prime Heart, Epic or better first clear |

### Rewards, records, goals (step 258, as the Matriarch)
- **Drops:** its `boss` table, bumped to Epic or better on the Crucible's first clear; a **Prime Heart**
  (`Tuning.PRIME_MATERIAL`); a later kill pays it only for a broken array, which also adds one `chest` roll.
  Its two unique relics roll as every boss's (step 206's rule; the Custodian has its own).
- **Counters:** `specimen_zero`, `array_broken`. **Records:** the Crucible's clear (`records_id` crucible); ranks in
  `Records.TIMES` (S 12:00, A 17:00, B 23:00, C 31:00, provisional until R3-19).
- **Goals** (hidden until met): Specimen Zero (kill), Dead Emitters (break the array), Through the Crucible (clear),
  The Crucible, Harder (Hard), Clean Room (clear in 17:00). Ascendancy feats: Specimen Zero, The Crucible, Harder.
- **Evolution requirements:** as the Matriarch's, ready for the Apex forms: `ITEM zero_core` (the bag's materials),
  `KILLS specimen_zero`, `DUNGEON_MODE` / `DUNGEON_TIME crucible` (unit-tested).
Bot: `check.sh --region aetherworks --at boss` starts at the lift's landing at the Crucible's top level and fights it,
turning the north-east prism east in the Breach (`_zero_phase`).


## The Royals' pressure (step 360, owner's playtest)
A Lv 66 full build killed each Royal in about 15 s: topples chained (3 in 13 s), so it made one move at most and the Astrarch never
left phase 1. All three now own a `RoyalPressure` (`scripts/enemies/royal_pressure.gd`, numbers `Tuning.RP_*`):
- **HP x1.5** (`SOL_HP_MULT` 4.5, `LUNARCH_HP_MULT` 4.875, `AS_HP_MULT` 4.95), about 2x Zero's; break gauges and parts keep their old size.
- **The hold:** HP can't pass a phase's end (nor 5% in the last) until the Royal has finished 2 moves in that phase, and one blow never
  crosses two thresholds. Held, it wears the blue shell, blows say "Unbroken", and the gaps between its moves shrink to x0.3.
- **No chained topples:** after one, the gauge stays empty until 2 moves are done.
- **Guards** (owner's call; the exception to "no padding adds"): 3 regular enemies (4 from Very Hard) drop in round the player after 5 s, then every
  20 s and 3 s after a phase turns, 4 / 5 / 6 / 6 alive at most by mode. No XP or loot; they go when the Royal falls.
- **Star-strikes:** a red circle (2.6 m, 1.1 s) under the player where they stand, 1 / 2 / 3 in a row by phase, every 6 / 5 / 4 s. None in
  a topple or a roar, during Glare (you must hold the shade) or Mirror Phase.
- **The Zenith Sovereign** (step 364) has the hold and the topple rule only (no repeating guards, no circles, HP unchanged); a "move" there is a whole
  cycle (own move, borrowed move, lock), and its open gem still takes blows while it is held. `sovereign_run.gd -- dps=3500 hit=0.8`: 57 s before,
  106 s after; the bot's 330 dps stays near 6 min.
- **The Sovereign's warband** (step 366, owner's call): once, 6 s into phase 1, two **Elites** (Dawn Lion, Tidemoth) drop in 7 m either side of
  the player and a **Zenith Marshal** (region 4's Warcaller) behind the Sovereign; it leads them as a squad. HP x0.7, no XP or loot. They stay
  until killed, until the floor breaks (phase 3) or until it falls. `Tuning.ZS_WARBAND_*`, `ZenithSovereign._tick_warband`.
- `tools/royal_run.gd` plays the fights at a given damage per second (no guards): `-- dps=330,1000,3500`.

## The Solarch (step 329, plan row R4-16; the Sun Royal)
The Dawn Sanctum's boss, in the sun-court (R4-15: a 20 m disc, four shade pillars on the diagonals, four turnable
mirrors on the axes; `Solarch`, `scripts/enemies/solarch.gd`; plan in [PLAN-region4](../PLAN-region4.md) "The Royals").
A great winged lion with a corona mane (`solarch` model, step 654, "the Sunburst": its own sculpt on the Dawn Lion's skeleton, ×2.4:
cream head, dark-bronze hindquarters, the mane a sun of gold rays and each wing half a sunrise, so it still looks royal with the mane broken; every
mane part is named `*mane*`). Its moves are **kit moves** (`BossMove`, R4-04) so the Zenith Sovereign can borrow them.

### The loop
- **Corona Beam** (`CoronaBeam`, Fire): the mane flares for 0.9 s (the beam's first and last lines lie red on the floor,
  reflections drawn), then a beam at the mouth sweeps 130° in 2.4 s. It is traced every tick with the Sunlens' own
  `SunLens.trace` off the court's mirrors (up to `Tuning.LENS_BOUNCES`), stops at walls and **pillars**, and hits along the
  traced polyline: where the mirrors point decides where it is safe. Borrowed with `mirrors = []` it is a plain beam.
- **Opening its own move creates:** after the beam the mane dims and it **pants** for 2.5 s (×1.5 damage, break gauge ×2,
  the mane in reach from every side). A beam always opens it, hit or miss.
- **Sunfall Pounce** (`SunfallPounce`, Fire): a red circle on where you stand for 0.8 s, the leap (a lerp with an arc,
  never a cut), the landing hurts the circle once and leaves a **molten ring** for 4 s (`MoltenRing`, a small tick).
- **Glare** (`Glare`, its own, not borrowable): the court glows red for 2.5 s with each live pillar's shade drawn blue;
  then everyone in the court outside every shade rect is burnt once. Broken mane: the burn halves.
- Rotation by phase (`Solarch.ROTATION`), gaps 0.78 / 0.715 / 0.585 s by phase
  (`Tuning.SOL_GAP`; ×0.65 at step 365, were 1.2 / 1.1 / 0.9; Hard shortens gaps more, and nothing shortens a tell).

### Break gauge and the corona mane
- **Break gauge:** 10% of the base HP, ×1.25 each time; full (never mid-move), it topples for 5 s.
- **The mane:** 12% of the base HP (`SOL_MANE_SHARE`), hit from behind (a 140° arc) or while open. Broken: the beam no longer
  reflects, Glare's burn halves, and the kill pays one more `chest` roll and counts `mane_broken`.

### Phases (1 / 0.65 / 0.3; a roar after the move in hand)
1. **Dawn:** beam, pounce, Glare; two flares.
2. **Zenith:** the mirrors turn on their own (one a notch every `SOL_TURN_EVERY` 7 s, in turn, only while no beam is lit);
   four flares and one sun-eye.
3. **Noon:** the pillars crack and fall one by one (the one nearest you first: a red circle for 1.4 s, then the crash and
   its shade is gone; `DawnSanctum.fall_pillar`); **the last pillar never falls**, so Glare always has one cool place.
   Six flares and both sun-eyes. Its only adds are the Royals' guards (step 360, above).

### The court fights too (step 365, playtest 4)
The sanctum's own hazards (GDD 14 "Sun / light") run from the first phase, more of them each phase (`Tuning.SOL_FLARES`
2 / 4 / 6, `SOL_EYES` 0 / 1 / 2; `DawnSanctum.wake_court`), so the sunbeam, the flares and its own Glare combine:
- **Flares:** a red ring closes for 1.0 s, then a 2.5 m burst (10% of max HP and Burn). They are staggered.
- **Sun-eyes** on the rim: a dashed red line for 0.7 s, then a beam (12% and Burn) aimed at a court mirror, so the mirrors
  that turn in phase 2 decide where it goes on.
- **Fair by rule:** no flare reaches a pillar's shade; the sun-eyes rest during a Glare; everything rests during a roar and a
  topple. A hazard that wakes always gives its whole warning first (`SunHazard.wake`).

### Numbers (≥ 1.3× Specimen Zero, owner; blows ×1.8 again at step 365)
`Tuning.SOL_*`: HP ×4.5 (step 360) over Specimen Zero's row (3,900 + 250/level), defense ×1.25, every blow ×`SOL_DMG_MULT` 3.06 (1.7 × 1.8,
playtest 4: "much much much harder"; Specimen Zero's is 1.2, so 2.55×). A Fire blow hits `SOL_FIRE_BONUS` 25% harder on a player with no Fire resistance (`Solarch.move_deal`).
`tools/boss_hits.gd -- boss=solarch` (the Skyreach entry fixture): on Normal (Lv 60 vs 63) the beam costs about 46% of max
HP, the pounce 52%, Glare 39%, a star-strike 27% (before step 365: 26 / 29 / 22 / 15; Specimen Zero: 19 / 22 / 16); on Hard
78% / 88% / 65% / 46% (44 / 49 / 36 / 25). The court's flares and sun-eyes are shares of max HP and did not change.

### Rewards
**The Sunlens** (`DawnSanctum.grant_sunlens`, which replaces R4-15's debug grant: it still exists as an alias for the Moon
and Star bots), **the Sun seal** (`quests_done[seal_flag]` of the `sun` dungeon: the citadel's door counts three), an Epic
or better on the sanctum's first clear, and its two uniques (**Corona Shard**, **Sunward Mantle**, step 206's rule).
Counters `solarch`, `mane_broken`. Bot: `check.sh --region skyreach --at sun` walks the whole sanctum and fights it (the
route bot is immortal; the Glare shade is not part of its route).
## The Astrarch (step 331, plan row R4-20)
The Starfall Sanctum's Royal (`Astrarch`, `scripts/enemies/astrarch.gd`; plan [PLAN-region4](../PLAN-region4.md) "The Royals"): a
stag whose body is a constellation, in the sanctum's star-map arena M (9 x 8 cells, 45 x 40 m; six star nodes on a
13 m ring). Thunder. HP x`AS_HP_MULT` 4.95 (step 360; about twice Specimen Zero's), every blow x`AS_DMG_MULT` 1.6
(against Zero: "How hard it hits" below); `tools/boss_hits.gd -- boss=astrarch` prints both. All numbers: `Tuning.AS_*` / `RK_*`.
- **Moves are kit moves** (GDD 18 "Boss move kit"), so the Zenith Sovereign borrows them without the Astrarch: `StarfallMove`
  (red rings close 1.2 s, never shortened; stars land; each crater is a `StarCrater`: a Starhook anchor for 6 s and a
  burning star the pull can take for the first 3 s), `ConstellationLines` (lines between the nodes go live `at_once` at a
  time: 3 intact, 2 once the crown is broken; the first group is low, then tall, alternating; each group is warned 0.8 s, lives 1 s,
  the next one's warning overlaps it; a group's lines freeze where the nodes were when it was warned) and `CometCharge`
  (its own use: `to_wall`, so the lane runs on to the wall, and `pin_needs_wall`: only a miss that ends at the wall pins).
  Their inputs are fields (a node-point Callable, counts, `on_star_pulled`), not host methods; the trickle runs as a second
  `StarfallMove` with `kneel` 0 and no opening of its own.
- **Openings its own moves create:** the kneel after Starfall (2 s) and the pinned antlers after a missed Comet Charge (1.6 s):
  x1.5 damage, break gauge x2. A topple (gauge full: 10% of the base HP, 25% more each time) lasts 5 s, never mid-move.
- **Breakable part: the antler crown** (12% of the base HP). Struck while it is pinned or toppled, or by a **burning star the
  Starhook pulled from a crater** (the pull wins over the zip while the star is hot; it flies to the crown: half the crown and
  3% of max HP). Broken: lines go live two at a time.
- **Phases (1 / 0.65 / 0.3):** 1 Starfall; 2 The Turning (the nodes circle the rim, 0.16 rad/s: `nodes_moved` turns the sanctum's
  discs and glyph lines); 3 Meteor Shower (a trickle of two stars every 4 s, even while it kneels).
- **The room** (step 666, `AstrarchSky`, [picture](../art/astrarch-room.jpg); owner: "boring and not enough going on"): 16 stars stand along the hall's walls and fire lines at each other
  across the whole floor, on their own clock: first after 2.5 s, 1.0 s of warning on every mode, live 1 s, frozen where the stars stood when warned. A line goes
  past the stag where you'd stand to hit it, so you step round it; if you keep off, every other one goes past you. An opening pulls the next line forward (live 1 s into a
  kneel); a topple doubles the quiet between them, never the warning. Each phase draws a harder figure, left on the floor as thin pale lines: **the spear** (one line, always low:
  jump it), **the fork** (two out of one star; from here every second stroke is tall, and the stars circle the hall), **the cross** (two that meet where you stand).
  - **Yours to use:** a lit star (grown, gold, turning) can be pulled with the Starhook: its lines go dark, it falls on the stag (1% HP, a quarter of the crown, a tenth of the
    break gauge) and stays out for 10 s. Unlit ones can't be pulled, so the hook still finds craters.
  - **Two red shapes on you at most:** the room, the circles, the trickle and the stag's next move all look at what is already over or near you (`reds_on`; one volley's
    rings count once). Measured over 4 minutes a case with everything on: a third touched a still player for under 0.1% of the time and one running round it for under 1%.
  - It waits for the stag's own Lines, a roar and the Hard extra attack. It belongs to the boss, so the Fault Warden has it too.
  - **To tune the pace:** `Tuning.AS_RIM_REST` (quiet between strokes by phase), `AS_RIM_OPEN_REST` (in an opening), `BOSS_TOPPLE_PACE`, `AS_RIM_BLOW`.
- **How hard it hits** (step 666, measured with the Skyreach entry build, nothing changed): its biggest blow, the Comet Charge, against Zero's slam at the same level:
  Normal 16% of max HP against 16% (0.99x), Hard 27% against 24% (1.11x), Very Hard 38% against 27% (1.37x), Nightmare 48% against 32% (1.48x). Starfall 14% / 24% / 34% / 43%, a line
  10% / 16% / 23% / 29%, a line of the room 8% / 14% / 19% / 24%. So below Very Hard it misses the old "1.3x Zero", and on Normal it is soft. Zero was being changed by step 665 at the time.
- **Drop:** the Star seal (`quests_done[seal_starfall]`), a Prime Heart (GDD 07; a chest roll for a
  broken crown), Epic or better on the first clear, its uniques Comet Tail and Star Chart. Counters `astrarch`, `astrarch_crown`.
- **Bot:** `check.sh --region skyreach --at star` fights it after the route (the bot pulls burning stars it passes); the boss
  room is an ordinary `_ambush("M", &"boss")`.
## The Lunarch (step 330, plan row R4-18; the Moon Royal of the Moonwell Sanctum)
A vast moon moth (the Tidemoth's frame, x3.2, with a carved silver crescent moon gripped by each wing and a glowing moon-disk on its back) over the sanctum's five
isles. `Lunarch` (`scripts/enemies/lunarch.gd`) is the host of the Royal move kit (`BossMove`): **Gravity Well**
(`gravity_well.gd`) and **Tide Ring** (`tide_ring.gd`) are kit moves, so the Zenith Sovereign can borrow them; Mirror Phase is its own.
- **Look** (steps 658, 662): the two crescents frame the disk from the game camera and stay when the disk breaks: thick at the belly, a ridge and two dark grooves, held by fingers grown from the wing's own bones. The hit area stays the body's (3.4 m): they reach about 0.5 m past it in flight, 0.4 m held folded in the opening (0.97 m for a moment as the wings come down). The mirror copies wear them too.
- **Gravity Well:** a violet ring with a red core under you for 1.0 s, a 2 s pull you can out-walk (3 m/s), a 0.5 s push that hurts in the core only.
- **Tide Ring:** a ring fills outward from the moth for 0.9 s, then a low wave runs out; it hurts feet under 0.6 m in its band (jump it; in low gravity a jump floats clear). Two at once in phase 3 (the second 1.1 s behind the first).
- **Mirror Phase** (phases 2-3): two moon copies (`MoonCopy`, an `Enemy` puppet that pays nothing) fly in; each draws a red lane and dashes down it; they take no damage (a spark). The real moth casts a shadow on the floor; the copies have none; with the Sunlens in the bag the copies are drawn as ghosts at once.
- **Opening its own move creates:** after a Tide Ring the wings fold and it sinks to the isle for 2.5 s (x1.5 damage, break gauge x2). A full gauge topples it for 5 s.
- **Breakable part: the moon-disk** (12% of base HP). Its star anchor over the back is live only while the moth is open: hook up and strike from there (a blow from 2 m up or more reaches the disk). Broken: no more Mirror Phase, and one more `chest` roll.
- **Phases (1 / 0.65 / 0.3):** Waxing; Gibbous (the four arena bridges stay solid 60% as long, and it flies between isles by a lerp, never a cut); Full Moon (low gravity over every isle, two Tide Rings).
- **No move pushes or drags a player off an isle:** the kit asks the host (`move_shove`), and the Lunarch stops a shove at each isle's warn line (`Lunarch.WARN_INSET`), and does nothing on a bridge.
- **Stats:** the Specimen Zero row with HP x `Tuning.LUNARCH_HP_MULT` (4.875 since step 360; Zero 2.5) and strength x1.3; Water blows, every one x `Tuning.LUNARCH_DMG_MULT` 1.2 (step 343: it offsets Zero's own x1.2, so a tide ring costs 29% of the arriving Lv 55 player's HP, 1.3x Zero's slam; GDD 09 "Region 4 balance pass"). Kit numbers: `Tuning.RK_WELL_*`, `RK_TIDE_*`.
- **Drops:** its `boss` table (Epic or better on the first clear), a **Moon Seal** (`Tuning.MOON_SEAL`, and the `seal_moonwell` flag the citadel reads), one more roll for a broken disk; two unique relics (Tide Glass, Moon Mantle) roll as every boss's. Counters `lunarch`, `disk_broken`.
- **Check:** unit test `test_step330.gd`; bot `check.sh --region skyreach --at moon` (the bot fights it on the centre isle; it cannot hook the disk, so the disk is covered by the unit test).

## The Zenith Sovereign, part A (step 334, plan row R4-22; the master of the Orrery Citadel)
**Hooked up (step 339):** the Sovereign stands alone on the dais as a placed NORMAL ambush (`OrreryCitadel.sovereign_room`; its only adds are the phase 1 warband, step 366; the room seals
on entry); `TestArena._track_enemy` hands it `set_arena(arena_center(), ARENA_RADIUS)`. Its ring radii are `OrreryCitadel.RING_RADII` (scaled by radius / `ARENA_RADIUS`
for a test arena), glowing rims run along both edges of each inlaid floor band (`RING_WIDTH`), and the Orbit sweep ends at the Star ring (`ZS_ORBIT_R1` 22). Tide
Ring (15 m) covers the Sun and Moon bands from the dais; the Star ring and the rim belong to Starfall and the Lines. Retry loop: attune the waystone, die, come back
beside the shrine with the orrery door open. Bot: `--region skyreach --at orrery` (the bot cannot hook, so gem damage it cannot reach by melee is unit-tested). Shot: `docs/art/orrery_arena.png`
(`tools/sh/render.sh screenshot_orrery out.png`).
`ZenithSovereign` (`scripts/enemies/zenith_sovereign.gd`), phase 1 of the wall: **3x Specimen Zero's HP** (`Tuning.ZS_HP_MULT`
7.5 on the shared row; `boss_hits -- boss=sovereign` prints x3.00), blows x`ZS_DMG_MULT` 1.6 (about 30% of a Normal player's HP for
a borrowed beam or pounce, against the Royals' 26-29%). The arena is the citadel's top (`OrreryCitadel.ARENA_CENTER` / `ARENA_RADIUS`,
R4-21; the boss takes them through `set_arena`, and without it anchors on where it spawns, radius 30).
- **Size (step 638):** drawn at `MODEL_SCALE` 3.6 (about 13 m to the top ring) with a wide armillary tipped back behind her head, so the game
  camera reads her as the orrery's centre. Body radius 1.65 m, hit radius 2 m, and her Comet Charge lane is as wide as she is (`COMET_WIDTH`
  3.9 m). While a player stands behind her from the camera she is drawn see-through (`ZenithSovereign.hides`).
- **The rings:** gold Sun, silver Moon, white Star turn at `ZS_RING_SPEED` (0.22, -0.34, 0.5 rad/s). Each carries an emblem of
  its own shape (diamond, hoop, spike), a north line marks the meridian, and the ring nearest it glows softly all the time. No
  dice anywhere in the choice (`_aligned_rings(phase)` returns one ring; R4-23 returns two).
- **The cycle:** an own move (Zenith Lance, Orbit, Crown Pull in turn) -> the chosen ring eases onto the meridian for `ZS_ALIGN`
  1.4 s with a long light column and its own chime (pitch per ring) -> a signature kit move of that ring's Royal (a ring alternates
  its two: Sun Corona Beam / Sunfall Pounce, Moon Gravity Well / Tide Ring, Star Starfall / Constellation Lines; called, never
  copied) -> the **lock**: the ring is tethered to the core for `ZS_LOCK` 3 s, core x1.7 damage (1.5 until step 342), break gauge x2. A pounce leaves it
  off the dais; after the lock it walks back (a lerp).
- **Own moves:** Zenith Lance (a pillar on you, then two on where you will be), Orbit (five low spheres circling it, the radius
  sweeping out; stand in a gap or jump), Crown Pull (the floor turns a quarter, carrying players, lingering hazards and **the rings**,
  so the next borrowed move is not the one you read).
- **The crown of three gems:** each gem is `ZS_GEM_SHARE` 3% of its HP and takes blows **only in its own ring's lock** (one gem a phase since step 342: part B; never
  on a topple). A Starhook-pulled star takes half the Star gem in the Star lock (`ZS_STAR_GEM`); the Sunlens and ring-anchor routes
  come with the citadel's fixtures. Broken: that Royal's two moves leave the rotation and its ring goes dark and still. All three
  broken: its own moves alone, each leaving the bare crown open for 3 s (no gem to hit), and the break gauge (5% of its HP, x1.25
  each time, a 5 s topple) still topples it.
- **Part B (R4-23, step 342):** phases 2-3, the echoes and the soft enrage: the next section.
- **Check:** `test_step334.gd`; `boss_hits -- boss=sovereign`; `anim_sheet enemies zenith_sovereign`. The citadel's bot start (`--at orrery`)
  joins when R4-21 is on `main`.

## The Zenith Sovereign, part B (step 342, plan row R4-23; phases 2-3, the Royal echoes, the soft enrage)
Built on part A's hooks (`_aligned_rings`, `_on_phase_start`); numbers `Tuning.ZS_CONJ_*`, `ZS_ECHO_*`, `ZS_ENRAGE_*`, `ZS_SHATTER_WARN`,
`ZS_FALL_SHARE`, `ZS_SHIELD_SUN`.
- **Conjunction (phase 2, 0.65 to 0.3):** `_aligned_rings(2)` returns the two live rings nearest the meridian, the nearest first
  (the **lead**). Both ease onto the meridian together (two chimes, two glows), then the pair's combination runs, a fixed table
  (`ZenithSovereign.CONJUNCTIONS`, keyed by the pair, whichever leads; no dice):
  - **Sun + Moon:** a Gravity Well under you, then a Corona Beam aimed once the pull is live (`RK_WELL_TELL` later): the drag leads into the sweep.
  - **Moon + Star:** Starfall over a Tide Ring, together: jump the wave, leave the closing rings.
  - **Sun + Star:** Constellation Lines, then a Comet Charge through them once the first group is warned (`RK_LINES_WARN`). Both
    are the Astrarch's: the Sun's part is the pairing (the plan's three combinations kept as written). The comet is the only
    Royal move the Sovereign borrows in a Conjunction alone; it stops at the arena's rim (or an isle's) through `move_clamp`.
  At most one move of a pair carries the body (`BossMoveSet`). **Every blow of a combined cast is x `ZS_CONJ_MULT` 0.55** (0.6 until step 343), so two
  landing together never one-shot (`boss_hits -- boss=sovereign` prints the pair sums: worst 36% of a Normal player's HP at the measured arrival level, `lv=55`, 55% on Hard, 92% on Nightmare with no resist chip; step 343 staged it at the band as the game raises it, so the first 38% / 64% were a Lv 48 player against a Lv 51 boss, and cut 0.6 to 0.55 because the Nightmare pair reached 101%).
- **One gem a phase (step 342 changes part A's gem rule):** when a gem breaks, the other two **seal** until the next phase
  (blows on them only spark, "sealed until the next phase"). Phase 1 silences at most one Royal, so phase 2 always opens on a
  pair to combine; phase 3 has a Royal left to silence. (Before this the bot and the scripted fight broke all three in phase 1 and
  no one ever saw a Conjunction.) `gems_sealed()`.
- **Which ring locks after a combined cast:** the **lead** (the one nearest the meridian, the same rule the player reads in phase
  1), for `ZS_CONJ_LOCK` 5 s instead of `ZS_LOCK` 3 (the harder read pays a longer opening); the joined ring is let go at the lock. Gems still take blows only in their own ring's lock, so the lead's gem is the open
  one (the tether's colour says which). A Starhook-pulled star in a Moon-led Moon + Star cast does nothing to the Star gem (that
  is not the Star lock): read the lead. With one live ring phase 2 borrows singly; with none, the bare crown as in part A.
- **The Royal echoes (50% and 20% of its HP, once each, between moves):** a `RoyalEcho` (`scripts/enemies/royal_echo.gd`), an
  afterimage of the Royal of the live ring nearest the meridian (all gems broken: the ring broken last), with that Royal's
  own model, pale and see-through, stands on that ring's emblem (clamped to the floor or an isle). It channels for `ZS_ECHO_TELL`
  4 s (the Royal's tell clip, a red ring, its chime, never shortened), then does its Royal's signature once (Sun: Corona Beam,
  Moon: Gravity Well, Star: Starfall; kit moves, no opening) and vanishes. It has `ZS_ECHO_HP` 0.3% of the Sovereign's HP
  (about 2 s at Specimen Zero's pace): **kill it first and the move never comes.** It pays nothing, the room does not track
  it, and killed it only fades (no corpse, no drop token, no kill counted, none of a Royal's death branches). The Sovereign **waits on its echo** (its attack timer stands still while one lives), so the echo is the job, never a
  second attacker. The echo's blow is the Sovereign's (`move_deal`); its clamp and shove are the Sovereign's (isle rules apply).
- **Phase 3, the orrery breaks (0.3 to 0):** the roar holds for `ZS_SHATTER_WARN` 3 s while the ground that will hold is marked
  **aether blue** (blue = safe: a pulsing rim round every isle, never a red danger decal on safe ground) and the floor that will
  fall cracks aloud every `CRACK_EVERY` 0.6 s with a small shake (sound and shape, not colour alone); then everything but the isles falls to the cloud sea (`shattered_now`; `OrreryCitadel.shatter()` drops room O's floor
  strips, raises the isles, four moonlight bridges, eight rim star anchors and the Sun isle's mirror; layout in GDD 09 "The
  Orrery Citadel"). **The shatter never drops anyone:** a player over a gap at that moment is set on the nearest isle.
  From then on its host methods follow the isles (the Lunarch's rules): `move_clamp` keeps a point on an isle; `move_shove`
  carries a player only while the spot stays inside `WARN_INSET` 1 m of the isle they stand on, and does nothing on a bridge.
  A fall (walking off) lands you on the last isle point you stood on for `ZS_FALL_SHARE` 8% of max HP, never the killing blow
  (the bridges catch their own falls first, as in the Moonwell).
  - **The quick rotation:** a borrowed move every cycle, its own move (Zenith Lance or Orbit) only every other one; Crown Pull
    is retired (no floor to turn). Gems still remove a Royal's moves.
  - **The last shield:** as the floor falls a gold shell (`OrreryShield`) rises round the crown; blows only spark on it. It is a
    Sunlens target that counts only light which bounced off a mirror first (`min_bounces`, a check in `SunLens.trace`;
    straight light glances off with a spark and a line, and while it is up the mirror has a halo, chevrons to the crown and a
    ring to stand on, and the boss bar says what to do, step 646): stand on
    the Sun isle at `LENS_SPOT` and beam west into its mirror, which throws the light north onto the crown. `ZS_SHIELD_SUN` 1.2 s
    of it breaks the shield for good and **topples** it (5 s to come back over the bridge or by hook). The Sovereign's own Corona
    Beam never bounces (`mirrors = []`).
  - **The soft enrage (plan D9):** from phase 3, +`ZS_ENRAGE_STEP` 10% every `ZS_ENRAGE_EVERY` 30 s on the rings' speed, the gap
    between moves and a move's attack and recovery (the kit never shortens a tell by `speed`), up to `ZS_ENRAGE_CAP` x1.4 on
    Normal (x1.6 Hard, x1.8 Very Hard, x2.0 Nightmare). Never the ALIGN glow or the lock. The clock stands still in a topple,
    the roar and behind the shield (the enrage checks damage, not the crossing). None on the Royals.
- **The wall's length:** `tools/sovereign_run.gd` at Specimen Zero's pace (195 HP/s, 55% uptime): **11.8 min** when the player
  breaks a gem whenever one is open (one a phase), **12.3 min** with `gems=keep` (never aims at a gem: every cycle of phase 2
  is a Conjunction). To hold that with the sealed gems and the longer phases, the open core is x`ZS_OPEN_MULT` **1.7** (was 1.5); the shield is opened 25 s after it rises (`shield=`), the echoes are killed
  (`echo=ignore` lets them cast). About 3x Zero's 3-4 minutes, and its blows are above every Royal's. The bot (step 343, three
  runs at Lv 54 against its Lv 65): 487-501 s, only about 1.8x Zero's 279 s (Zero's Elite gates add bot time, the x1.7 locks take it
  away) but 2.7-4x the Royals' 118-179 s; skilled-player damage 803-1240% (Zero 443%).
- **Bot:** `--region skyreach --at orrery` beats it through all three phases (Conjunction, both echoes, the isles, the shield). It cannot hook, so in phase 3 it crosses by the
  bridges in their solid windows (the Moonwell's span rule), fires the shield's beam the way the Dawn Sanctum's lens puzzle is
  scripted (`OrreryCitadel.fire_shield_lens`: the trace a Sunlens at `LENS_SPOT` aimed `LENS_AIM` makes), and returns to the dais.
  Hook crossings and the reflected-light rule are unit-tested.
- **Check:** `test_step342.gd` (13 cases) and `test_step334.gd`; `boss_hits -- boss=sovereign` (pair sums);
  `tools/sovereign_run.gd [gems=keep] [shield=25] [echo=ignore]`; `render.sh screenshot_orrery out.png phase3`
  (`docs/art/orrery_phase3.png`). No new poses: echoes use the Royals' clips, the Sovereign its part A clips.

## The Lode Warden (step 435; the Lantern Deep's boss, depth 12)
Its design, phases and numbers are in [GDD 20](20-the-deep.md#the-lode-warden-look-and-fight-approved-by-the-owner-22-dec-2026-fight-and-hall-built-step-435).
In one line: a magnet on its back that iron lamp-posts catch, so **every big opening costs you a light**; the breakable part is its five
back lamps, each a safe circle once freed. Template rules kept: three phases (65 / 30%), break gauge, no adds, the Royals' hold on HP.

## The Wickgulper (step 474; the endless Deep's colossus, every tenth depth)
A mini-boss: two phases (50%), break gauge, a breakable lure, no adds. Its design and numbers are in [GDD 20](20-the-deep.md#the-wickgulper-step-474-the-colossus-caves).
In one line: it eats the light you stand in and chokes on it, so **leave the light it goes for, then hit it beside the glow in its belly**.

## The Knellborn (step 427, [PLAN-knellborn](../PLAN-knellborn.md)): the bosses of the second floors
Four pieces of one great bell fell under the four dungeons, and something grew round each. They share one kit (`Knellborn`, `Knell`, `BellWound`, `PatternMove`), so each new
one is a body, a signature and an arena. Level: their floor's +3. Base row Specimen Zero's: HP x`KB_HP_MULT` 7, blows x`KB_DMG_MULT` 1.75. The hold and topple rules are the Royals'
(`RoyalPressure`, `hold_moves` 4), with no guards and no adds.
- **The Knell**, at the end of every rotation and at each phase change: it plants itself in a bell-shell and tolls three times. **Move:** each toll sends a low ring; jump it. **Build:** the shell holds
  5% of its HP and takes 12% more a different status on it (up to four). Break it before the third toll and it topples. **Heal:** if you don't, the third toll takes 35 / 45 / 55% of your max HP by
  phase; the HP bar shows the line to be above from the first toll on. Above it you always live.
- **Bell-wounds:** a heavy blow comes back for 40% after 6 s unless you heal that much first (hatched on the HP bar). It never kills.
- **They ring back:** each one borrows the signature of every *other* Knellborn you have beaten, from phase 2.
- **Twists** (`Knellborn.twist`, step 452; Distorted runs and Faults): *Roused* starts it in phase 2, without that turn's Knell. *Borrowed fury* has it ring back from phase 1, with the next of the four's
  voice if you have beaten none.
- **A charge goes past you:** it hits whoever stands in its lane once and runs on; it never carries you along or pins you to the wall, and if it stops on top of you, you slide out from under it (`Knellborn._pass_players`, step 434).
- **The bell piece** breaks in its openings: later shells are 30% thinner, and the kill pays one more roll and shard.

![Tolmarrow's Knell: the shell, the first ring, the line to stay above and a wound on the HP bar](../art/knell_tolmarrow.png)

### Tolmarrow, the Drowned Bell (the Sunken Belfry)
A colossal hermit crab in a green bronze bell. Water. It walks to you between moves.
- **Bell roll** (signature): three lanes, wall to wall, each marked before it goes; the last leaves it overturned (opening). **Claw slam:** a cone in front; the claw sticks (opening).
- **Bell blow** (step 668, `BellBlow`): it scuttles to the nearest of the hall's six bells and strikes it: a ring over the whole floor, from phase 2 another from the bell across the hall. The claw is numb after (opening, 2.6 s), beside a bell you can strike.
- **The hall's bells** (step 668, `HallBell`, built by the boss, so a Fault has them too): one tolls every 6 s (5.2, then 4.5) round the walls, its red circle 0.9 s before its ring; the ring stops 12.5 m out, so jump it or walk out of it.
  Red and in tongues, where the Knell's rings are gold and whole. A roll that ends at a bell rings it. They hold their peace in a Knell and a roar. **Strike one with the crab beside it** (the word STRIKE hangs under it) and its break gauge fills by 22%, once in 12 s a bell.
  A ring costs 8% of max HP (x the mode). All of it is named constants at the top of `tolmarrow.gd`; the topple's pace is `Tuning.BOSS_TOPPLE_PACE`.
- Pictures: [the bells, phase 2, his claw numb](../art/tolmarrow-bells.jpg); [the fall, 0.2 s a frame](../art/tolmarrow-overturn.jpg). Film and heights: `tools/tolmarrow_lab.gd`.
- **Overturned** it lies on its side on rim and shoulder, comes down hard and rocks. Until step 668 it was drawn 2.8 m up through the whole fight and, "overturned", stood upright 8 m up ("stuck on the ceiling"): a boss that turns its model turns `body_mesh`, never `model`, whose own code writes its rotation and whose offset puts its feet on the floor.
- **Rings** out from it to jump, **brine rain** on where you stand. Shared with the Leviathan: the geyser chase, the tide cross, the storm's safe tiles. Hard's extra attack applies.
- **Phase 2:** the water rises at the walls and rings come in pairs. **Phase 3:** its rolls leave deep water, and the storm grid comes down while it tolls.
- **Numbers** (`tools/boss_hits.gd -- boss=knellborn`; a build at the start of its mode, expected kit): Hard / Very Hard / Nightmare: ring 27 / 27 / 33% of max HP, roll 48 / 49 / 60%, slam 51 / 52 / 64%,
  storm 57 / 58 / 71%. Length (`tools/royal_run.gd`, Lv 63 Hard): 154 s at 1500 damage a second, 106 s at 3000, 96 s at 6000; the bot's run took 117 s.

### Bellwether, the Rot Shepherd (the Wether Barrow, step 434)
A colossal ram that led its flock down and never let it leave: soot-dark wool gone to felt and root, pale horns and a bone face, ribs open on a cold light,
a shepherd's crook still in its back, its piece of the bell hung in a wooden yoke high on its shoulders, where the camera sees it from every side (step 653; it hung at the chest before). The yoke stays, empty, when the bell breaks. Dark. It walks to you between moves.

![Bellwether's Knell in the Wether Barrow](../art/knell_bellwether.png)

- **The Drive** (signature): three charges, each lane drawn where you are then; the last leaves its horns in the wall (opening). From phase 2 a red ghost ram (the pale blue lambs of the puzzles are friends; these hurt) runs a second lane beside each one, a beat
  later: dodge to the other side. As an echo: two charges, always with the ghost. **Horn hook:** a wide cone in front; the horns stay in the turf (opening).
- Shared with the Matriarch: **poison rain** (two falls), **root lines** (a fan, then the ground between), **the Rot Tide** from phase 2 (the half of the hall you stand in, then the other: cross the middle
  once the first has gone). Rain and tide poison.
- **The room** (step 679): a patch of rot crawls after it from the start, two from phase 2 ("The last five rooms").
- **Phase 2, the Rot:** the ground sours where it walks and charges (at most 9 pools, 9 s each): don't be led in circles. **Phase 3, the Lost Flock:** its dead cross the hall wall to wall with a gap two lanes wide, then
  again from the other side with the gap two lanes over; and once more while it tolls. They are lanes, not adds.
- **Echoes are real both ways** now: Tolmarrow drives on its feet, claw first; Bellwether runs Tolmarrow's roll with its head down.
- **Numbers** (the same tools and kits as Tolmarrow's): Hard / Very Hard / Nightmare: ring 23 / 24 / 29% of max HP, charge 42 / 43 / 52%, hook 45 / 46 / 56%, tide 40 / 41 / 50%, a ghost or the flock
  29 / 30 / 37%. Length (Lv 73 Hard): 172 s at 1500 damage a second, 109 s at 3000, 95 s at 6000.

### Klaxon, the Hammer-Tail (the Strike Floor, step 438)
An iron scorpion the works built to strike bells and never told to stop: rolled plate and rivets, siren horns at its brow, shears for hands, its piece of the bell bolted into its back and a sledge for a sting.
Thunder, with Specimen Zero's light and heat above it. It walks to you between moves.

![Klaxon's Hammerfall on the Strike Floor](../art/knell_klaxon.png)

- **Hammerfall** (signature, `Hammerfall`): the sledge comes down where you were as its red circle appeared, three times (four in phase 3), 1.25 s apart, and each blow runs a short low ring out: step off the mark, then
  jump. It glides in under its own tail to reach you, and through you rather than carrying you. The last blow sticks in the floor (the long opening). As an echo: two blows. Its rings carry no element, so a ring can't add to a Jolt.
- **Pincer snap:** a wide cone in front; the pincers jam (a short opening). Out of their reach it vents instead.
- From Specimen Zero, by its own works: **the low sweep** (two arms of light turn once about it; a red wedge shows which way: two jumps, and it Burns), **core vents** (circles marching out in five spokes, then the spokes between),
  **the rails** (every second lane of the hall, then the others; in phase 3 a third time, across).
- **The deck** (step 663) is a chequerboard of 6 m plates, wired from the start: six go live together, on and on, also while it is stuck or jammed (so hit it from a dark plate and step on), at half pace
  while it is toppled. **Phase 2, Live Floor:** six more take turns with them, 12 of 25; the other 13 never go live.
- **Phase 3, The Hammer Never Stops:** its bell beats time every `KB_METRONOME` (2.6) s under everything else, and on each beat the deck arcs where you stand, 0.95 s after its circle shows; silent while it is open (that is its own hammer, not the room). The rails light
  once while it tolls.
- **All six echoes are real:** Tolmarrow pounds with its great claw, Bellwether stamps with both forefeet; Klaxon runs the roll and the Drive flat out behind its pincers, and they stay in the wall.
- **Numbers** (the same tools and kits): Hard / Very Hard / Nightmare: ring 23 / 24 / 29% of max HP, hammer 42 / 43 / 52%, snap 45 / 46 / 56%, rails 36 / 36 / 44%, vents 28 / 28 / 35%, each arm of the sweep 26 / 27 / 33%, a beat
  23 / 24 / 29%. Length (Lv 80 Hard): 195 s at 1500 damage a second, 125 s at 3000, 110 s at 6000.

### Vesper, the Folded Bell (the Nadir, step 445)
A great night bat that hung its piece of the bell over itself to sleep under. Shut, its wings close round it and they are the rest of the bell: that is how it tolls. No element, starlit seams that read in the dark. The tops of its wings are pale, matte moon-silver panels in a night-blue frame (step 652), so it stands off its blue floor.
**Whatever it rings sounds again, in the same place, a beat later, a little wider,** each time with its own full warning; three times in phase 3.

![Resound with the lights out: a blast on you, the comets on the silver circle](../art/knell_vesper.png)

- **Resound** (signature, `Vesper.resound`): four blasts, each where you are as its red circle appears, 0.72 s apart; then the same four spots in the same order. A silver ring stays on every mark that will sound again.
  Walk on one way and it all falls behind you; stepping back is the mistake. Its voice is spent after (the long opening, 4.2 s). As an echo: two passes. It is a move of its own name: `"echo"` in a rotation means a borrowed one.
- **Wing cut:** a wide cone, then the same cone again; both wings hang (a short opening). Out of their reach it draws you in with a well instead.
- From the Zenith Sovereign: **starfall** and the **gravity well**, both ringing twice, and **orbit**. They carry no element here, and the stars leave no craters: their blue would lie under the next pass's red.
- **The comets** (step 663): a low one runs the chart's silver circle from the start: jump it. When it is open for 2.5 s or more the circle's comets come and run round *Vesper*, 3.6 m out, where you stand
  to hit it (a pale ring shows the path; 1.1 s before they can hurt). They come from behind you: walk on round it, step out, or jump. At half pace while it is toppled; then back to the chart.
- **Phase 2, Lights Out:** the hall goes dark (`Vesper.dark`, the group `darkens`, read by `TestArena`), your lantern lights, and a second comet joins the first.
- **Phase 3, The Third Echo:** everything it rings sounds three times, the outer circle has its comets too, and between two tolls of a Knell a mark falls where you stand and sounds again.
- **All twelve echoes are real:** Tolmarrow beats its own bell with the claw, Bellwether tosses the bell on its shoulders, Klaxon strikes its bell with the sledge; Vesper stoops for the roll and the Drive with its wings shut and ends dazed
  on the wall, and drops feet first for Hammerfall.
- **The Whole Bell** (trigger relic): the fourth Knellborn you beat, in any order, gives it, once, and nothing else does (goal `whole_bell`). Every 12th attack that hits tolls: 1.8x STR within 6 m of the enemy, and Exposed.
- **Numbers** (the same tools and kits): Hard / Very Hard / Nightmare: ring 24 / 24 / 29% of max HP, a mark of Resound 26 / 25 / 31%, the same mark again 31 / 30 / 37%, both 56 / 55 / 68%, wing cut 42 / 41 / 50%, a star or well sounding
  again 27 / 27 / 33%, a comet 21 / 21 / 25%. Length (Lv 89 Hard): 211 s at 1500 damage a second, 138 s at 3000, 119 s at 6000.

