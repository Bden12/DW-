# ShardFall: Playtest 3 Patch Notes

Every note from the third playtest (regions 2 and 3) is addressed.

## Enemies and bosses
- **Thornwarden:** it now roars at the start of the fight and calls in Elites from the Gloamfen.
  - **Elites by difficulty:** 2 on Normal, 3 on Hard, 4 on Very Hard, 5 on Nightmare.
- **Gloam Matriarch:** two new attacks.
  - **Brood call:** every 18 s she holds a croak for 1.4 s, then frogs climb out of the water: 3 on Normal, 4 on Hard, 5 on Very Hard, 6 on Nightmare, never more than 6 alive. She never calls while she is sunk in the mud.
  - **Brood Frogs:** a new small enemy with a warned hop-bite. A bite does little damage but slows you (Chill) for 2 s. Frogs give no rewards.
  - **Poison blob:** every 6 s she lobs a glob at you. A red 2 m circle shows where it lands during its 1.2 s flight, and it leaves a toxic pool for 4 s.
- **Patient Nine:** 5× HP.
  - **Pipe burst:** red circles show for 1 s at the three tank mouths nearest you, then they blast and leave shock puddles.
  - **Hub slam:** it hops to the middle of its pen, a wide red circle fills for 1.1 s, then three shock puddles shoot out along spokes.
  - **At half health:** shock puddles appear at alternating tank mouths and last 12 s, and it switches attacks faster.
- **Custodian:** two new attacks and an elite gate.
  - **Piston stomp:** three red circles march toward you, each landing as its own lightning hit. Afterwards it stays planted for 1.4 s, which is your opening.
  - **Static rain:** a circle lands on you and four more around the arena, all after 1.3 s.
  - **Elite gate:** at half health it raises a blue shield and your hits read "Immune" until its Elites die: 3 on Normal, 4 on Hard, 5 on Very Hard, 6 on Nightmare. The boss bar shows how many are left. When the last one falls it vents straight away and opens itself to damage.
- **Specimen Zero:** a much longer final fight.
  - **Tougher:** 2.5× HP and 1.25× defense.
  - **At 75% HP:** it shields itself and heals 1% of its max HP every second, up to 90%, while its Elites live: 3 on Normal, 4 on Hard, 5 on Very Hard, 6 on Nightmare. Kill them all to stop the healing and drop the shield.
  - **At 25% HP:** it shields again and slumps, stunned, with no attacks of its own. It doesn't heal this time. It calls 6 Elites (8 on Hard, 10 on Very Hard, 12 on Nightmare), and the arena's lasers take over: a cross, a rotating pair and a closing box, faster and with shorter gaps. When the Elites are dead it stays open to extra damage for 5 s, then fights on with the lasers still running, slower.
  - **Gate Elites:** Gristlehops and Splicerlings, each with 45% of their usual HP.
  - **Each gate happens once:** if it heals back above 75%, it won't shield again.

## Combat and builds
- **Reactions burst:** every status reaction (Shatter, Conduct, Blight Flare, Sunder, Arc Bleed, Overload) now also hits every other enemy within 4 m for 50% of its damage.
  - **Control effects carry over:** Sunder's burst staggers and Conduct's burst numbs. Bosses only take the damage.
  - **No chains:** a burst never applies a status that could set off another reaction.

## Items and menus
- **Every relic is confirmed working,** slot 1 and slot 2.
  - **Drumroll:** now works with both axes (Blunt) and hammers (Crush). Its extra finisher hit has its own ring, sound and "echo" damage tag, so you can see it land.
  - **Weapon types on tooltips:** each relic now lists which weapon families it works with.
  - **Inactive marker:** when your weapon doesn't match your slot-1 relic, the gear list shows "(inactive)" and a "RELIC 1 · INACTIVE" tag.
- **Passive tree costs:** every node you can buy shows its cost on a badge. The selected node shows the cost large, next to your balance. Nodes you can't afford are red with a lock icon.

## Field, siege and dungeons
- **Lockdown Siege:** Sentries no longer appear in siege waves, since they can't walk down the lanes. Splicerlings and Voltoads replace them.
- **Siege spawns:** enemies now always appear on the floor, never on top of a wall.
- **Crucible lasers:** the dashed red floor line now reads as "about to fire". It fills in solid from the emitter, pulses fast in the last 0.25 s, and a rising charge hum plays when it appears. The live beam has a white-hot core, so it can't be mistaken for the warning.

## Fixes
- **Region 3 crashes:** fixed crashes ("previously freed instance") when a burn, floor hazard, tether or latch outlived the enemy that caused it.
- **Boss shields:** the blue shield now wraps the whole boss. On Specimen Zero it used to be too small to see.
- **Gloamfen collision:** the stilt huts' collision now covers their legs and ladders. Tell us if you still catch on anything else in the region.

## Known issue
- We are still looking for the source of an error message that can show up during fights in region 3. It doesn't crash the game in our tests. If region 3 still crashes for you, tell us where you were and what was fighting.
