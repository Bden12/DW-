# ShardFall: Playtest 1 Patch Notes

Every note from the first playtest (Jesse, Zeph and general) is addressed, plus some extras added along the way.

## New features
- **Compendium:** a full in-game reference you can open from the pause menu in the field, dungeons and camp, or from the title screen. It has ten sections:
  - **Stats**, with each formula and a worked example using your own numbers.
  - **The damage calculation**, step by step.
  - **Damage types, elements and resistances.**
  - **Status effects.**
  - **Modifiers:** enemy variants, Prime gear, rarities and grades, and every difficulty.
  - **Weapons.**
  - **Chips, relics, tech and disks.**
  - **Enemies.**
  - **Hazards.**
  - **More.**

  Enemies and hazards you haven't met show as "? ? ?", and boss phases stay hidden until you win.
- **Nightmare difficulty:** a fourth mode that unlocks after you clear Very Hard.
  - **Enemies:** HP and damage ×2.8, levels 46–60, more Rare, Elite and Super Elite enemies.
  - **Loot:** grade +3, 5% Prime chance, all chips Gamma.
- **Very Hard is unlocked:** clear the Spire Leviathan on Hard to open it.
  - **Siege:** walkers move 1.35× faster.
  - **Leviathan:** attacks more often, keeps 6 mire patches up, and its pups wind up faster.
- **Gun aim mode:** hold Aim (right mouse or L2) to strafe with a reticle and steer the shot with the mouse or stick.
- **Weapon favourites:** mark up to 4 weapons with F (L3 on a pad). Z or D-pad left swaps to the next one. A numbered strip on the HUD shows your favourites.
  - **Swap limits:** you can't swap mid-swing, mid-cast or while guarding, and there's a 0.3 s draw time.
- **10 new challenge relics:** every weapon type, including Cast, now has a reward relic.
  - **New effects:** Execute, Chain Arc, Vortex and Ricochet.
  - **New goals:** clear Very Hard, clear Nightmare, and open 25 chests.
  - **Locked relics** show what unlocks them.
- **Colorblind mode:** Off, Protanopia, Deuteranopia or Tritanopia. Every warning, hazard, bar, map mark and rarity colour follows it. In the colorblind modes, warnings also get stripes.
- **Camera recenter:** R3 or Tab swings the camera behind you. A new Camera follow option chooses between Free and Auto-behind.

## Combat and weapons
- **Burner:** attack speed −20%, damage −15%, then a further −10%.
- **Lance:** each enemy further down the thrust line takes +15% (up to +45%). Its swings are faster (0.55 → 0.44 s), it has a 20% stun chance, and the combo hits harder (1.0 / 1.2 / 1.8).
- **Wind Seam and Gale Tip:** their waves deal 120% power. They are 2.5 m wide and 30% longer, pierce enemies and push them back.
- **Combo finishers:** finisher effects are 1.4× bigger, plus 10% per weapon grade. Slash finisher and Prime waves are bigger too, scaled by weapon family; the Greatblade's are the biggest.
- **Weapon weight and speed:** light weapons give +10% speed, medium +5% and heavy +0%.
- **Light weapons:** they now have a 15% passive dodge chance. The Rapier keeps its own higher chance.
- **Thin Axe:** it is now a Slash weapon, so it pairs with Slash relics.
- **Breakers:** the held model is 15% smaller.
- **Aiming slowdown:** while aiming, charging or mid-combo you keep your facing and move at 0.55× speed, with proper strafe steps.
- **Tiny enemies:** melee blows now hit them reliably.

## Enemies and bosses
- **Sluiceguard:** a one-time tip names your real block button, and its strike now shows a parry cue (icon, flash and chime). Its room has 1, 2 or 3 Sluiceguards, depending on difficulty.
- **Rotbloom Heart:** a new long-range Spore Burst. It also looks better: petals open and close, and it has veins, roots and a heartbeat. Its attacks have clearer warning animations.
- **Lobber:** it aims at the near side of big targets and won't fire at enemies it can't see.
- **Spire Leviathan:** +20% HP and +10% Defense. If you're knocked out in its arena, you return to the last shrine and the arena resets for the retry.
- **Chip drops:** 15% more common.

## Field, siege and events
- **Field trips:** each trip now has 7 events instead of 5.
- **Siege:** the first breather is 10 s and later ones 8 s. Enemy columns spawn 30% closer together.
- **Buried chest:** the trail now splits to three dig spots.
  - **The golden trail** leads to the real cache, now 50 shards and 60 gold.
  - **One decoy** gives a small stash.
  - **The other decoy** releases an ambush.
- **Urns:** your gun shots and blast splash break them; enemy shots don't.
- **Pickups:** they're collected once and vanish. The pickup magnet reaches 5 m and pulls items in faster.

## Menus, items and economy
- **Selling:** sell prices are ×1.5. Equipped gear shows in the list but can't be sold until you unequip it. The confirm box tells you if chips will be returned.
- **Item lock:** press X (pad X) to lock gear so it can't be sold or dismantled.
- **Dismantling:**
  - **From the bag:** you can now dismantle from the bag anywhere, not just at camp.
  - **Disk chance:** every dismantle has a 25% chance of 1–2 disks (never the Gate Disk).
  - **Shop-bought items:** they can't be dismantled, only destroyed for nothing back.
- **Sorting:** O (pad Y) sorts the bag, sell list and weapon and armour pickers by Rank, Type or Newest. Your choice is remembered.
- **Fast scrolling:**
  - **Holding a direction** speeds up.
  - **Jump a page:** LB/RB or PgUp/PgDn.
  - **Jump to top or bottom:** L2/R2 or Home/End.
  - **Mouse wheel:** scrolls faster.
- **Shop:**
  - **Compare:** arrows show changes to stats, crit, dodge, tech and chip slots.
  - **Buying several:** a quantity picker lets you buy more than one at a time.
- **Disks:** you can carry up to 10 of each. They cost 500 gold, and the Gate Disk costs 2000.
- **Chips:**
  - **Effects:** listed with their real numbers, with tooltips.
  - **Removing them:** C (pad R3) on any gear removes all its chips, after a confirmation.
- **Weapon slot:** it shows your tech level, a progress bar and the next unlock. Every stat has a help line.
- **Relics:**
  - **Auto-switch:** equipping a weapon switches to the best relic it can use.
  - **Relic button in play:** it cycles only relics your weapon can use.
- **Yes/no prompts:** answering one returns you to the page you were on instead of closing the menu.
- **Bag size:** +15 slots for each difficulty unlocked (60, 75, 90 or 105).

## HUD and readability
- **Enemy nameplates:**
  - **Contents:** name, Rare/Elite/Super Elite tag and a red HP bar with ward shield strip.
  - **When they show:** always drawn on top, within 12 m or for 4 s after a hit.
- **Overhead HP and MP bar:** your own bar floats over your creature. The Overhead HP option sets it to Auto, Always or Off.
- **Damage numbers:** they're bigger (crits too), with thicker outlines, and drawn on top. Fast burn ticks merge into one number.
- **Compass:** the minimap has an N/E/S/W ring that turns with it. The full map has a compass rose and an arrow for where the camera faces.
- **Gate Disk:**
  - **Portal:** it opens a portal to camp without ending your run, and a camp portal takes you back to the same spot. The return point survives save and quit.
  - **Disk cooldown:** all disks share it: 60 s after a Gate Disk, 8 s after others. It shows on the HUD with seconds.
- **Controller prompts:** every prompt follows the device you used last. PlayStation pads show Cross, Circle, Square, Triangle, L1/R1 and Options; Xbox pads show A, B, X, Y, LB/RB and Menu.

## Performance
- **Distant enemies:** calm enemies more than 65 m away stop updating until you come within 55 m or hit them. Bosses and a few special enemies never stop.
- **Off-screen animation:** creatures off screen and more than 14 m away animate 10 times a second instead of every frame, with no popping when they come back into view.
- **Eye shadows:** eyes no longer cast shadows, which saves draw calls with no visible change.
- **Results** (average fps on an RTX 3080, before → after):
  - **Field:** 97 → 146
  - **Big fight:** 58 → 83
  - **Flock:** 46 → 67
  - **Dungeon:** 53 → 104
  - **Boss:** 57 → 143

  Every scene now averages above 60 fps, so the drop to 30 fps under vsync is gone.
