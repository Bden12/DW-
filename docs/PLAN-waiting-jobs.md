# Plan: a waiting job for every enemy kind

Owner, 28 Dec 2026: "We should give enemies attacks and things they can do when they're not actively attacking the player", then
"design the extra jobs for each enemy kind now", then "build all of these now and I'm not against some of them hurting me".
**Built, all of it, in step 580** (GDD 17 H "Jobs of their own"). The tables below are still what each kind does; where the build differs is listed next.

## As built: what differs from the design
- **All 31 kinds at once**, not four and a stop.
- **Four end in a light blow** (rule 1 and decision 1 said none would): the Gristlehop nips and the Dawn Lion swats if you keep your back to them; the Voltoad's and the Comet Toad's friend comes down
  in a red circle beside you. Reedlash's thorns prick once a second. All light, red, and a blow you can guard or parry; the thorns you jump or clear.
- **Brace** faces you instead of turning side on, and is spoiled from behind.
- **Comet Toad:** its ring is red and hurts, so "wait at the ring" is gone. Hit the full cheeks, or step out.
- **Reedlash's bed** is cleared by a blow, but that alone doesn't catch the Reedlash out; hitting it while it shakes does.
- **Churn and Rescue:** the fin and the root are things you strike; that pulls the enemy up, caught out for 1.6 s.
- **A nurse gives up its own turn** while it rides its friend, the only job that does.
- **A short pose is finished** even if its slot comes (about a second), so jobs aren't cut off half shown. 3-5 s between two starts, not 4-6.
- **Bluffs all use the Dare's pose** (the design gave the toad and the flyers one of their own).
- **Sounds:** every job has one, but all are sounds the game already had, at other pitches. No new ones were made.

Step 566 gave a waiting crowd three shared jobs (GDD 17 H "Jobs for waiting enemies"): **block** your open side, **herd** you with a shot beside
you, raise a **fence**. They work, but every blocker does the same thing: it stands there. Skyreach's flyers and leeches hardly take part
(1.0 block a minute, against 18.3 in Saltmere). This plan gives each kind one job of its own, on top of those three.

## The one rule the player learns
**An enemy busy with its job is open. Catch it out and you get a free hit.**

Every job has a clear way to spoil it. Spoiling it always does the same thing, whatever the kind: the enemy is **caught out**, which means it
sprawls for 1.2 s, is Exposed for that time and goes to the back of the queue for an attack slot. Learn it on a Gristlehop and you know it for a
Voidstalker. It also gives a player who waits for parries a reason to step in: a crowd now offers openings between its attacks.

## Rules for every job
1. **No damage.** Three kinds of job touch you (a gust, a push, slow ground). None costs health. So step 562's rule stays whole (one contact at a time, each can
   be parried) and the balance stays where step 570 puts it.
2. **It never looks like an attack.** No red, no parry cue, and a pose no attack uses. White is a push, brown or green is slow ground, and the
   existing ward blue is help for a friend. Each job has its own sound.
3. **It reads before it works:** at least 0.8 s of pose first.
4. **It never costs the enemy its turn.** It keeps asking for a slot, as blockers do. When the slot comes, the job ends and the attack starts with its full tell.
5. **Two at once on one player at most, never two of the same.** 4-6 s between two starts, and 10-14 s before the same enemy does its job again.
6. **The way out holds.** Anything that takes up ground counts in step 566's free quarter, and gives way first.
7. **A push is booked like a hit** (`GroupTactics.book`), so it never moves you in the middle of a parry. It stops short of ledges (`RoyalGuards.safe_step`),
   live red shapes and hazards. Raising your guard plants your feet against any of them.
8. **Never** in a boss or mini-boss fight, a siege, a pack play, a squad's order, or with fewer than three enemies awake. Same limits as step 566.

## The jobs
Each evolved kind keeps its parent's job with one change, as its attacks do. "Caught out" is the reward above.

### Saltmere and shared kinds
| Kind | Job | What you see | What it does | How you spoil it |
|---|---|---|---|---|
| **Gristlehop** | **Dare** | Hops in to just out of its bite's reach, thumps the ground, yips, and hops back | Tempts you to turn away from whoever attacks next | Step in and hit it before it hops back (0.8 s) |
| **Rustcarapace** | **Brace** | Turns side on, tucks its legs and digs its shell in (up to 5 s) | A living wall: your shots stop at it, so friends behind it are covered. It turns no more while it braces | Hit it from behind, where its tucked legs show |
| **Mirebulb** | **Bud** | Plants a knee-high bud near a friend; it swells for 5 s | Ripe, it wraps the nearest friend in petals that soak up one blow | Pop the bud first (one blow or shot): the burst catches out every enemy within 2 m |
| **Stormwing** | **Gust** | Hovers, rears and beats its wings; white streaks run down a lane (1 s) | Pushes you 2.5 m along the lane, towards open ground | Step out of the lane, or guard into it: the wind throws the Stormwing back and it is caught out |
| **Hexlantern** | **Gather the ember** | When a friend falls, it drifts over and draws a thread of light from the spot (3 s) | Turns it into a ward on its most hurt friend (10% of that friend's health) | Hit it, or stand on the spot and the thread snaps |
| **Siltmaw** | **Churn** | Swims shallow with its fin showing, round you, for up to 4 s | Leaves a trail of soft mud (slows you to 75%, gone in 4 s) | Strike the fin, or land a jump on it: it flips onto its back |
| **Reedlash** | **Thorn bed** | Shakes a seed head over its shoulder; thorns sprout on its blind side | Slows you to 65% where you would go round behind it (6 s) | Cut the bed with one blow. Catch it while it shakes, from any side, and it is caught out |
| **Brinecrab Sentinel** | **Press** | Shuts its big claw and walks at you behind it (up to 3 s) | Leans you back at a slow walk, 2 m at most | Raise your guard and hold for half a second: it slips, claw wide open. Or walk round it |
| **Gullrake** | **Snatch** | One drops out of the flock, grabs a loose shard or coin from the ground and flaps about with it | A thief to chase. It only takes shards and gold, never items | Hit it and it drops what it took. Left alone, it lets go after 8 s, so nothing is ever lost |
| **Tidepot** | **Pour** | Tips its urn; water spreads in a round puddle (8 s) | Puts out Burn on any enemy standing in it | Hit it while it tips. Or use the water: Shock you put on an enemy in it counts one extra |

### Gloamfen
| Kind | Job | What you see | What it does | How you spoil it |
|---|---|---|---|---|
| **Gloomtoad** | **Mouthful** | Its tongue takes a small waiting friend; its cheeks bulge (1.2 s) | Spits the friend over your head to your far side, where it lands and shakes itself (0.6 s) | Hit the toad while its cheeks are full: both are caught out |
| **Leechling** | **Nurse** | Hops onto a hurt bigger friend and pulses | Gives it back 1% of its health a second, 8% at most, two leeches at most | Hit the friend: any blow that reaches it knocks the leech off, caught out |
| **Rootstalker** | **Rescue** | A root loops round a friend you have stunned or caught out (0.8 s) | Drags it 4 m away from you | Cut the root with one blow: the stalker is pulled up out of the ground, caught out |
| **Sporewing** | **Gust**, and it moves clouds | As the Stormwing, with spores in the wind | Also blows any poison cloud in the lane 3 m along | As the Stormwing; guarding it sends the cloud back the other way |
| **Hollowstump** | **Pour**, but sap | Tips out thick amber sap instead of water | Slows whoever crosses it to 70%, its own side too | Hit it while it tips. Fire burns the sap off at once, with a burst that catches out enemies in it |

### Aetherworks
| Kind | Job | What you see | What it does | How you spoil it |
|---|---|---|---|---|
| **Sentry** | **Spotlight** | Between shots, a pale beam sweeps the floor | If it stays on you for 1.5 s, friends walk 15% faster for 3 s | Step out, or put any enemy between you and it. A hit on its soft back shuts the light and catches it out |
| **Bulwark** | **Plant shield** | Drives its slab shield into the floor and steps back from it (5 s) | The shield stands as cover from shots for anyone behind it | The Bulwark has no shield meanwhile: hit it from any side. Three blows knock the slab over |
| **Voltoad** | **Mouthful**, charged | The friend comes out crackling | Its landing leaves a small spark patch for 3 s that adds one Shock if you stand in it | Hit the full cheeks: the charge goes off inside and stuns both a little longer (1.8 s) |
| **Splicerling** | **Nurse**, for machines | On a robot it welds instead of pulsing (3 s) | Puts back one broken plate; on anything else it heals as the Leechling does | As the Leechling. Interrupted, the weld blows: the robot loses another plate |
| **Cablestalker** | **Rescue**, with a jolt | A cable, not a root | Also ends the friend's stun half a second sooner | Cut the cable: the jolt runs back and the stalker is caught out |

### Skyreach
| Kind | Job | What you see | What it does | How you spoil it |
|---|---|---|---|---|
| **Skyrake** | **Snatch**, in relay | As the Gullrake, but it passes the shard to another Skyrake once | A longer chase between two of them | Hit the carrier. Hit it during the pass and both are caught out |
| **Starmote** | **Nurse**, as a halo | Circles a hurt friend as a bright ring | Heals as the Leechling does | Kill the mote on its friend: its flare goes off there, catches the friend out and never reaches you |
| **Aurorawing** | **Gust** as a slipstream | A lane of pale light with streaks running one way | Whoever runs with it moves 30% faster for 2 s: its friends, and **you too**. Running against it slows you | Use it, or guard into it as with the Stormwing |
| **Starshell Sentinel** | **Press**, glass first | As the Brinecrab, its shell shining | It still throws shots back while it presses | Guard into it as with the Brinecrab, or tear the shell off with the Starhook |
| **Prism Sentry** | **Spotlight**, bounced | The beam runs on through sun mirrors | The same, round corners | As the Sentry; turn a mirror and it lights the pack instead, whose next job is called off |
| **Comet Toad** | **Mouthful**, high | Spits the friend straight up; a pale ring shows where it comes down (1.5 s) | It lands on your far side from above | Hit the full cheeks, or wait at the ring: it lands flat and caught out if you stand within 1.5 m |
| **Voidstalker** | **Rescue** by trading places | A seam of moonlight joins the stalker and the stunned friend | They swap: the friend is out by the stalker's old spot, the stalker is next to you | Be ready: it always arrives open (0.8 s). Cut the seam first and nothing moves |
| **Cloudmaw** | **Churn**, in cloud | Its fin leaves puffs of cloud, not mud | Springy: a jump off one goes half as high again, for you as well | Strike the fin or land on it, as with the Siltmaw |

### Royal guards (Skyreach's sanctums)
| Kind | Job | What you see | What it does | How you spoil it |
|---|---|---|---|---|
| **Dawn Lion** | **Stare-down** | Sits, locks eyes with you and rumbles | Look away and it creeps closer; it never pounces from this | Face it for 1.2 s: it looks down first, caught out |
| **Tidemoth** | **Slack tide** | A wide pale ring turns slowly under it (5 s) | Every shot in the ring flies at half speed, **theirs too** | Fight from inside the ring, or hit the moth |
| **Starstag** | **Dim star** | Sets one faint star on the ground; it brightens for 5 s | Bright, it adds one node to the next constellation | Break it early (one blow): the light runs back up the antlers and catches it out |

### When a job has nothing to work on
Some jobs need something: a loose shard (Snatch), a hurt or stunned friend (Nurse, Rescue), one that has just fallen (the ember), a small one to carry (Mouthful).
Without it, the enemy **bluffs**: the Gristlehop's Dare in its own pose (a toad puffs its throat, a flyer swoops low past you), with the same free hit if you step in.
So no kind is ever left standing. Checked against the recipes: every fight has at least one kind with a job in its first or later waves, and all but three have two
or more different jobs. The three are both treasure traps (Siltmaws) and the Overflow pond (Voltoads with no small friend, so they bluff).

### Kinds that get none
- **Commanders** (Warcaller, Bogmarshal, Overseer, Zenith Marshal) and their helpers (Warden, Mender, both drones): giving orders, warding and mending already is their job.
- **Brood Frogs:** they only come in the Gloam Matriarch's fight, and boss fights have no jobs.
- **Bosses and mini-bosses.**

## How it changes a fight
| Fight | Today, between attacks | With this plan |
|---|---|---|
| Saltmere skirmish (3 Gristlehops, a Mirebulb) | Two stand in your way | One dares you while a bud swells behind it: take the hit, or pop the bud? |
| Saltmere guard (Brinecrab, 2 Gristlehops, a Stormwing) | One blocks, one circles | The crab leans on you while the Stormwing lines up a gust. Guarding answers both |
| Gloamfen warband | They ring you | You stun the toad, and a root starts to drag it off: cut it or lose the opening |
| Skyreach swarm (Skyrakes, Starmotes) | Almost nothing | A thief to chase, and a mote on its friend that is worth killing right there |

## Building it (the plan before step 580)
**Try four kinds first, then stop for the owner to play.** The four are the four feelings the rest are built from, all in Saltmere's common packs:
Gristlehop (tempts you), Rustcarapace (covers its friends), Stormwing (moves you), Gullrake (mischief). If one of those isn't fun, its evolved versions aren't either,
and nothing else has been spent.

| Row | What | Kinds | Needs | Size |
|---|---|---|---|---|
| **J1** | The frame, the "caught out" rule, four jobs, one first-time tip | Gristlehop, Rustcarapace, Stormwing, Gullrake | step 566 (on `main`) | large |
| | **The owner plays J1** | | | |
| **J2** | The rest of Saltmere | Mirebulb, Hexlantern, Siltmaw, Reedlash, Brinecrab Sentinel, Tidepot | the owner's verdict | large |
| **J3** | Gloamfen | Gloomtoad, Leechling, Rootstalker, Sporewing, Hollowstump | J2 | medium |
| **J4** | Aetherworks | Sentry, Bulwark, Voltoad, Splicerling, Cablestalker | J3 | medium |
| **J5** | Skyreach and the Royal guards | the eight Ascended kinds, Dawn Lion, Tidemoth, Starstag | J4 | large |

One session at a time: they all edit the enemy files. J1 should land **before revision 1's step 570** (the extra enemy and the balance pass), so that pass measures crowds with it.
Each session claims the next free step number and names its row.

### For whoever builds J1
- New `scripts/enemies/kind_job.gd`: a small base class with `can_start`, `start`, `tick`, `stop` (its slot came, or the way out closed) and `spoil` (caught out), and one small script a job.
  A profile key `job` names it with its numbers, so an evolved kind inherits its parent's through `base` and overrides one thing.
- `GroupTactics.tick_jobs` stays the one place that hands jobs out: add `_give_kind_job` after `_give_blocks`. A blocker may do its own job from its spot, so the two mix. Don't build a second director.
- "Waiting" is `GroupTactics.can_block` for walkers, and `_between_shots`' test with more cooldown left than the job lasts for shooters, flyers, burrowers and rooted kinds. This is what brings Skyreach in.
- `caught_out()` on `Enemy`: use the stun's sprawl and Exposed, but don't let it start `Tuning.STUN_GUARD`, or a spoiled job would protect the enemy from your next real stun.
- A brace or a planted shield stops only the player's shots. `Projectile` stops at any `StaticBody3D`, whoever fired, so this needs its own check (by `target_group`), and it must not become a step to jump on.
- Each job needs its own keyed moves on the rigs that exist (art README §7), a sound, a line in the Compendium, and its numbers in one headed `Tuning` block.
- `tools/parry_audit.gd`: count each kind's job and how often it was cut short by a slot. The bot spoils one now and then, so `spoil` runs in the smoke test.

**Done, for every row:** the audit still shows 0% in the bad gap and at most two attacks over you, standing, in all four modes; damage a second within 5% of the same crowds with
kind jobs off; 6-10 kind jobs a minute in a crowd of five; a unit test per job for doing it, spoiling it and being called away; one filmstrip per kind; GDD 08, GDD 17 H and the `enemy-kind` skill updated.

## The owner's decisions
Each has a default, so building can start without an answer.

| # | Question | Default |
|---|---|---|
| 1 | Should any of these jobs hurt? | **Decided (28 Dec 2026): some may.** The default was no: Waiting enemies already have one light hit, the herding shot. If crowds feel too gentle after J1, let the Gristlehop's dare end in a nip when you ignore it, booked like any attack |
| 2 | May Gullrakes steal? | **Yes**, shards and gold only, and always returned |
| 3 | May jobs heal enemies (Hexlantern, Leechling, Starmote)? | **Yes**, capped at 8-10% of one enemy's health, and always with a way to stop it |
| 4 | How busy? | Two at once. One number, `Tuning.KIND_JOBS_MAX`, so it can be turned down in play |

## What could go wrong
- **Too much to read.** Two at once, no red, one shared reward. If it is still noisy, drop decision 4 to one.
- **Fights get longer** if every job protects someone. Each protecting job (Brace, Bud, Nurse, Rescue, the ember) opens its own enemy while it lasts; the audit's kill times will show whether that is enough.
- **Pushes annoy people.** Only four kinds push (Stormwing, Sporewing, Brinecrab, Starshell Sentinel), guard stops all of them, and none can push you off an isle or into a red shape.
- **Work:** 31 kinds is 18 jobs and 13 variations on them: at a guess 45 new moves and 20 new sounds. That is why J1 is four kinds and a stop.
