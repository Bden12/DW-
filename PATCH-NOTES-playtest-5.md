# ShardFall: Playtest 5 Patch Notes (build 0.504)

Every note from the fifth playtest (first launch through the Drowned Spire) is addressed.

## Launching the game
- **A loading screen.** It draws right away, with a progress bar, while the sounds load and the valley is built behind
  it. **Continue** and **New Game** keep it up while the camp is built (about 1 s).
- **The window keeps answering.** The longest frozen moment at launch, measured in a test machine, went from 7.7 s to
  0.7 s without graphics, and from about 12 s to 3.5-5 s with software graphics (the first draw of the valley). The
  loading screen itself does not make the total wait shorter.
- **Sounds load much faster** than in 0.490: 21.6 s then, 2.1 s now, on the same test machine.

## The opening
- **Pell walks smoothly.** Pell now eases into a walk, turns, stops, and keeps their feet planted.
- **The tutorial rabbit's bite can be read.** It crouches, then rears up and draws back with a click of teeth, and the
  hit lands 0.4 s after that cue (before: about 0.1 s after it first moved). The parry window is unchanged (0.28 s).
- **No red-circle pounce during the parry lesson**, so every attack in it can be parried. Saltmere's Gristlehops are
  unchanged.

## Weapons and tech
- **Tech now follows swing speed.** A second of swinging earns about the same tech with every weapon family, measured
  against the Longblade (which is unchanged).
  - **Fast weapons earn less per hit:** Twinblades about 0.55x; Talons, Scattergun and Burner 0.5x (every pellet counts
    as a hit).
  - **Slow weapons earn more per hit:** up to 1.5x, as they often hit several enemies at once.
  - **Unchanged:** Cast tech, Bell Shards, and the tech you already have. Attack speed from gear and chips still pays.

## Siege
- **Walkers stay on their lanes.** Only your own hit, or standing in a walker's way, draws it off. Wards, statuses and
  hazards never do.
  - A walker you leave alone for 2 s takes up its lane again (before: 4 s).
  - A walker stuck on a wall, prop or ward for 2 s steps round it.
- **A slightly harder siege in places:** a few more walkers can reach the Wardheart, most in Gloamfen. Not retuned.
- **The last stage tells you what to do.** A banner such as **ATTACK THE ROTBLOOM**, then a red line that stays until
  the heart dies, a marker with the distance while it is off screen or more than 16 m away, and a pin on the map. The
  Blightheart and the Door Core have their own words.

## Signs
- **The Forge's sign** hangs clear of its chimney and smoke.
- **The Drowned Spire's title** stands in front of the doorway, open or closed.

## Also new since 0.490
- **Our own starter fox.** Cindrel has a new, original look.
- **Evolution films.** Becoming Pyrefang or Magmaul now plays a filmed scene of about 15 s with its own score ("The
  Hunt", "The Mountain") in place of the short name change. The first press asks, a second within 3 s skips.
- **Replaced sounds**, rebuilt from real recordings: finisher blows, spells and element reactions, the puzzle sounds all
  regions share, Gloamfen's creatures and the Rot Heart, robots, wards, rifts, sand and falling stone, the Skyreach and
  its bells, the Lantern Deep and its bosses.
- **Ember Bolt, Flare Burst and Minor Mend** make a sound when you cast them (they were silent).
