# 12 · Co-op notes (planned, shelved for now)

**Direction (owner, 27 Dec 2026):** shelved for now. When we pick it up, we probably want **local co-op played online through
Steam Remote Play Together**, not our own netcode. Not needed for the Steam launch (PLAN-steam D9).

Target: **1–4 players**, two first. Everyone plays in one copy of the game, on one shared screen.

**Why Remote Play**
- Steam streams the host's game to friends, and [only the host needs to own it](https://partner.steamgames.com/doc/features/remoteplay). We build local co-op and no networking.
- Steam turns it on for games tagged local co-op or shared/split screen.
- The cost: the host needs a good connection, and guests get some input lag. Test tells and parry timing over a real stream.
- True online would mean syncing enemies, shots, loot, hazards and puzzles, and there is no network code today. Only if players ask for it.

**Where the code stands** (checked 27 Dec 2026)
- Ready: input is mapped per player; enemies and hazards look through the `players` group; the Spire Leviathan alternates its lunges.
- Not yet: `TestArena` makes one player with one save, HUD and camera target; menus and tips pause the whole game; pickups go to the
  nearest player; one death starts the respawn; `Difficulty.coop_hp_mult` is written but only a test calls it.

**Order when we start**
1. A throwaway test: two players, a shared camera, one dungeon room, no menus or saves. Is it fun, and can you read the fight?
2. Two-player local co-op, by the rules below.
3. Remote Play Together over a real connection: lag, guest controllers, text size on a stream.
4. Three and four players, if frames and readability hold.

Until then, new code should not assume one player: use the `players` group.

## Rules
- **Loot**: instanced per player. Each player sees and picks up only their own drops, so nobody steals loot.
- **Scaling**: enemy HP × (1 + 0.75 × (players − 1)). Damage is unchanged. Each player's drop chance is unchanged, so more players means more total loot.
- **Camera**: shared high camera that frames all players, pulling back to a max distance. Players at the edge are leashed.
- **Ambush rooms**: seal when any player enters. Players outside are pulled in.
- **Progress**: story and dungeon unlocks follow the host. Levels, tech, gear and records belong to each player. Evolution feats count for every player in a qualifying clear.
- **Revive**: a downed player can be revived by an ally standing next to them for 3 s, otherwise they respawn at the last shrine when the room clears.
