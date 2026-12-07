# 12 · Co-op notes (planned, not in the slice)

Target: **1–4 players**, local first, online later.

- **Built in now**: every system takes a `player_id`. Input is mapped per player. Loot rolls, tech gain, XP, shards and records are all per player. There is no global "the player" singleton.
- **Loot**: instanced per player. Each player sees and picks up only their own drops, so nobody steals loot.
- **Scaling**: enemy HP × (1 + 0.75 × (players − 1)). Damage is unchanged. Each player's drop chance is unchanged, so more players means more total loot.
- **Camera**: shared high camera that frames all players, pulling back to a max distance. Players at the edge are leashed.
- **Ambush rooms**: seal when any player enters. Players outside are pulled in.
- **Progress**: story and dungeon unlocks follow the host. Levels, tech, gear and records belong to each player. Evolution feats count for every player in a qualifying clear.
- **Revive**: a downed player can be revived by an ally standing next to them for 3 s, otherwise they respawn at the last shrine when the room clears.
