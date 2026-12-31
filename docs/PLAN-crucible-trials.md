# The Crucible's two trials (playtest 6 row T, step 678)

Half a page each, as row T asked. The owner said to take the recommended versions and not wait, so this is what was built.

**Both:** a start plate you choose to stand on, three rounds that quicken, sound and light that climb with them, a sealed chest that
opens by result, a grade, and the same plate again at once if you lose. The door never locks. The two rooms grew on the map.

## Trial of the Grid (secret X)

**Now:** four corner plates under two low beams. **Then:** a power floor that plays patterns at you.

```
              door                      35 x 20 m, the grid 7 x 5 tiles of 3 m
  +------------X-----------------+      #  lit tile: stand here
  |  #  .  .  #  .  .  #         |      .  about to be live: red hatching fills it
  |  .  .  .  .  .  .  .    F    |      o  the start plate (middle tile)
  |  #  .  .  o  .  .  #    F [] |      F  the main fuse   [] the chest
  |  .  .  .  .  .  .  .    F    |      == a low laser bar, in time with the beat: jump it
  |==#==.==.==#==.==.==#=========|
  +------------------------------+
```

- **The beat.** Some tiles light. The rest hatch over red, then the floor fires. Be on a lit tile when it does. The current climbs, so
  a jump won't save you. The rim outside the grid is live too.
- **Three rounds** of 5, 6 and 7 beats, each quicker and with fewer lit tiles. Round 2 sends a laser bar
  across every third beat, round 3 every second (from Very Hard, round 1 has one too).
- **Finish.** The grid overloads: the lit band runs east, away from you. Follow it to the **main fuse** and the whole floor shorts out.
- **Result.** A wrong step costs one of three fuses, never health. No fuse lost is Gold, one Silver, two Bronze; the third puts you back by the plate.
- **Fair by rule.** A pattern is only dealt if the furthest lit tile you could be on has one of the next within a walker's reach (5.1 m/s, after 0.4 s to see it).

**Not chosen:** two bars at once (on some tiles no jump clears both). A memory game (show, then repeat): slower, and dull the second time. Shocks that hurt: losing should cost only time.

## Trial of the Swarm (secret V)

**Now:** four tanks to smash. **Then:** a hatchery that boils over.

```
        door                 25 x 30 m
  +------V-----------+       T-T-T-T  tanks on one pipe: a surge runs along it, tank by tank
  |  T--T--T--T   w  |       o  the start plate
  |        o         |       w  vents the waves climb out of
  |  T--T--T--T   w  |       M  the brood-mother's tank, her shape in it from the start
  |  T--T--T--T      |       [] the chest
  |   [ ]     (MMM)  |
  +------------------+
```

- **The chain.** Tanks stand on a pipe and a surge runs along it. Strike the tank that is **glowing and swollen** and the whole line bursts, empty.
  A dull one only cracks at the first blow; a second breaks it, one Splicerling slips out, and that tank is **wasted**.
- **The boil.** A line left too long hatches tank by tank, and each of those is wasted too. Six wasted tanks and the hatchery boils over:
  that try is lost, the brood dissolves, the plate waits. So smashing everything in sight, the old way, loses.
- **Three rounds:** one line, two, three, with a wave out of the vents each round and a quicker surge.
- **The brood-mother.** Finish inside the time and she breaks out: a giant Elite Voltoad with spawn on her back. Twice she drops a clutch: smash
  it before it hatches. Too slow, and she sleeps on.
- **Result.** Bronze: all three rounds. Silver: the mother beaten. Gold: and not one tank wasted. Fastest time kept.

**Not chosen:** the mother as a boss with her own model (too much for a secret room), and tanks that must be hit in a set order (a memory test in a fight).

## Pay and saves

Any finish opens a plain chest, Silver and Gold the rich one; go again before you open it to improve it. Shards and gold by grade as on the flare run, once a trip.
Each round's wave and the mother pay their usual experience the first time a trip reaches them; anything out of a tank never pays, so the plate can't be farmed.
**Saves:** `grid_plates` keeps its meaning (the trial is finished: the chest stands open to you when a Gate Disk's run is laid back). New keys say
which grade it was and that the chest was taken, so it isn't handed out twice. The Swarm gets the same. A save without the new keys loads as before.
