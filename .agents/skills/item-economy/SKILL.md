---
name: item-economy
description: Add or change EvoShard gear, chips, relics, disks, materials and the economy: shop prices, sell/dismantle, item lock, bag size, loot by mode, rewards, old saves loading. Use for a new item, a price or drop-rate change, or "the economy feels off".
---

# Items and economy

Rules: GDD 06 (equipment and items), GDD 07 (loot), GDD 11 (endgame); numbers in `Tuning`.

## Anchors
| What | Where |
|---|---|
| Item data: weapons, armor, chips, disks, relics | `scripts/content/slice_content.gd` (`relics()`), `scripts/resources/*_def.gd` |
| A gear instance (grade, rarity, chips, lock, bought flag, shown ATK) | `scripts/items/gear_item.gd` |
| Armor archetypes and rolled perks (pools, text; numbers in `Tuning.PERK`). New perks are rules in `ArmorPerks.rules` (step 507); the older ones are code in `PlayerController` "Armor perks". Built-in family bonus: `ArmorDef.bonus`, `Tuning.ARMOR_BONUS` | `scripts/items/armor_perks.gd`, `SliceContent.ARMOR_LEAN` |
| Armor links (step 724): a core's signature, a board's link, key stats. Words, numbers, card: `ArmorLinks` (`Tuning.ARMOR_LINK`); the fight: `LinkPlay` (`pc.links`), fired as `BuildEvents.SIGNATURE`. A board answers to the trigger, never to a named core | `scripts/items/armor_links.gd`, `scripts/player/link_play.gd` |
| The bag (gear capped, chips and disks stacked, materials, quick slots) | `scripts/items/inventory.gd` (`DISK_MAX`, `capacity`) |
| Build pieces (GDD 22): triggers and statuses `scripts/combat/build_events.gd`, reactions `reactions.gd`; weapon/armor/glass perks `scripts/items/weapon_perks.gd`, `armor_perks.gd`, `glass_perks.gd`; Prime options `prime_effects.gd`; gear and learned spells `spell_grants.gd` (a new spell: `SliceContent.spell`, `Tuning.SPELL_MULT/SPELL_MP`, its shape in `scripts/player/spell_shapes.gd`, `PlayerController.CAST_SOUND`; ground ones `scripts/combat/spell_zone.gd`; measure with `power_table.gd -- spells slots=a,b`, look with `STAFF=<id> render.sh screenshot_field staff out.png`); Forge reroll, chests, early corruption `reroll.gd`, `build_targets.gd`, `corruption.gd`. Prices: `Tuning` per GDD 22 Economy targets | `scripts/combat/`, `scripts/items/` |
| Bag size per unlocked mode | `PlayerProgress.bag_size()`, `Tuning.BAG_SIZE`, `BAG_PER_MODE` |
| Sell, buy, stack caps, chips returned | `scripts/economy/shop.gd` |
| The gear shops' gamble (step 731): odds and price `Tuning.GAMBLE_*`, `Shop.roll`, an entry's `gamble` / `got`; pages `GameMenus._unrolled`, `_gamble`, `_gamble_page`. A test or bot that buys gear must not count on a Common: read `entry.got` | `scripts/economy/shop.gd`, `scripts/ui/game_menus.gd` |
| Dismantle, Destroy, disk chance, what a Prime gives back | `scripts/items/dismantle.gd` |
| Loot filter: `LootFilter.decide` (the player's rules from the top, then the `loot_rarity`/`loot_tier` pair), `matches`, `salvage` (hooked in `TestArena._collect_item`; payout via `Dismantle.pay`), `look` (a drop's colour, read by `Pickup`). Rules (step 588): `LootRules`, setting `loot_rules`; a new condition goes in `fresh`, `clean`, `fits`, `sentence` and `LootFilterPage.rule_page` | `scripts/items/loot_filter.gd`, `loot_rules.gd`, `scripts/ui/loot_filter_page.gd` |
| Shop compare arrows | `scripts/economy/shop_compare.gd` |
| Sorting, favourites, Prime upgrades, sapstones | `bag_sort.gd`, `weapon_favourites.gd`, `prime_upgrade.gd`, `sapstones.gd` (all in `scripts/items/`) |
| **Every material**: name, use, source, who has met it, old-save conversion | `scripts/items/materials.gd` (`Materials.all`, `cost_line`, `convert_old`). A new material needs a row there or `test_step705` fails; give it one job, say where it comes from, and draw it a `UiIcon` shape (`Materials.ICONS`, `test_step707`) |
| The Forge: one page a piece, a row a work | `GameMenus._forge_root`, `_forge_piece`, `_work_row` |
| Which armor families a save and a region can give (step 510): `ArmorPool`, `RegionDef.armor` | `scripts/loot/armor_pool.gd` |
| Drops and rolls by mode | `scripts/loot/loot_factory.gd`, `loot_roller.gd`; `Tuning.PRIME_CHANCE`, `GRADE_MODE_BONUS` |
| Goals that award relics, disks, shards | `scripts/progression/goals.gd` (`Goals.all()`) |
| Saving and loading | `scripts/core/save_service.gd` (`to_dict`, `from_dict`, `_gear_to/_gear_from`) |
| Chips (step 152): stat chips are shares (`ChipDef`, `Equipment.power/focus/stat_pct/total_stats`), trigger chips (`Tuning.TRIGGER_CHIPS`, `ChipTriggers`), fusion (`Shardkeeper.fusion_result/fuse_chips`, `Tuning.CHIP_RECIPES`), old affixes (`SaveService._affix_from`) | `chip_def.gd`, `chip_triggers.gd`, `equipment.gd`, `shardkeeper.gd`, `save_service.gd` |
| Passive trees (step 158): data and rules (`PassiveTree`: buy/refund/respec blockers, `stat_pct`, `rules`), the trees (`PassiveTrees`, test tree only until B7), prices in `Tuning` "Passive trees", save field `passive_trees` + `tree_aware` (old stat buys refunded on load), respec stone = `items_held.respec_stone`, camp pages `GameMenus._trees_page/_tree_page` | `scripts/progression/passive_tree.gd`, `passive_trees.gd`, `save_service.gd`, `game_menus.gd` |
| Glass chips and perks, early corruption (step 169): `ChipDef.glass` (+ `glass_taken`), `GlassPerks`, `Equipment.glass_taken` (applied in `PlayerController.modify_incoming`), drops in `LootFactory.random_chip/_gear`, `Corruption` (built on `Reroll`), the Blightwell's pages `GameMenus.open_corruption` / `_corrupt_*`, numbers `Tuning.GLASS_*`/`CORRUPT_*`, saves `glass` on chips and `warped` on gear | `chip_def.gd`, `glass_perks.gd`, `corruption.gd`, `equipment.gd`, `loot_factory.gd`, `save_service.gd` |
| Full corruption, implicits, Mythic uniques, seeds (step 405): `Ascension` (odds, shatter refund, `CLOSED`), `Implicits` (rules from `Tuning.IMPLICITS`, mythic names), `BlightSeeds` (pools, trade); list rows use `GearItem.row_name()`; page titles use `base_name()` (a full name pushes the panel off screen) | `scripts/items/ascension.gd`, `implicits.gd`, `blight_seeds.gd` |
| Prime Imprint (step 420): `PrimeUpgrade.imprint*`, pages `GameMenus._forge_imprint_from/_to` | `scripts/items/prime_upgrade.gd` |
| Pure Cut (step 418): `GearItem.pure`; every new affix on gear goes through `LootFactory.affix_for`, which keeps a pure piece at its top. A gear layer's look: `ModelLibrary.dress_layers` | `scripts/items/pure_cut.gd` |
| Fault chase layers (step 410): Faultglass and the Aetherforge (`GearItem.aetherforged`, `aether_mult`), paid in `FaultRun.settle`; themed caches `BuildTargets.open_cache` (always Omega); numbers `Tuning.AETHERFORGE_*`, `FAULT_CACHE_*` | `scripts/items/aetherforge.gd`, `build_targets.gd`, `scripts/fault/fault_run.gd` |
| Special sockets (step 515): `SocketMods` (roll, text, `worn`), `GearItem.socket_mods`, numbers `Tuning.SOCKET_MODS`. Anything that reads a worn chip's numbers goes through `GearItem.worn_chip(i)`; `chips` holds the plain ones (bag, saves) | `scripts/items/socket_mods.gd`, `gear_item.gd` |
| Lantern Deep gear (step 676): `DeepGear` rows, a fixed perk in `GearItem.perk` that marks the piece; drops only through `TestArena._deep_find`; never add its ids to a perk pool. Its light is lent (`DeepLight.gear`, `lend`) | `scripts/items/deep_gear.gd`, `Tuning.DEEP_GEAR*` |
| Boss Mythics (step 735, PLAN-boss-mythics): rows, text, odds, mark `BossMythics`; the powers in a fight `MythicPlay` (`pc.myth`), one `MythicSet` script a boss (`mythic_gloam.gd`), `MythicSpot` on the ground and `MythicMark` on an enemy; measure with `tools/mythic_table.gd` (+15% at most over the best rolled perk); made only in `TestArena._boss_mythic`. Anything that guards a fixed perk asks `FixedPower`, never `DeepGear` alone. Its model: `tools/blender/build_mythics.py` + `MythicLooks` (plan section 8), seen with `tools/mythic_sheet.gd`. Rises at its boss: `BossMythics.owe`/`settle`. Worth: `tools/mythic_table.gd`. Try one: `tools/screenshot_mythic.gd` (headless `-- <id> none` plays it and prints each blow) | `scripts/items/boss_mythics.gd`, `fixed_power.gd`, `scripts/player/mythic_play.gd`, `Tuning.BOSS_MYTHIC*` |
| Menu pages for all of this | `scripts/ui/game_menus.gd` (bag, sell, buy, quantity, chips, forge) |

## Checklist
1. **Data first:** a new item or relic gets its def in `SliceContent` (relics need `display_name`, a weapon type
   and an effect; a new effect also needs code where relics fire in `PlayerController`). A new disk has a price
   and counts against `Inventory.DISK_MAX`.
2. **Numbers in `Tuning`** with a comment naming the GDD line, never in the menu code. Prices and drop chances
   change in one place.
3. **Rules that block an action** (equipped gear can't be sold, bought gear can't be dismantled, locked gear is
   protected) live in a `*_blocker()` function that returns the reason text. Menus show that text; don't
   re-check the rule in the menu.
4. **Saves:** a new field on `GearItem` or `PlayerProgress` must be written in `to_dict`/`_gear_to` and read with
   a default in `from_dict`/`_gear_from` (`d.get("key", default)`), so a save from before your step still loads.
   If an old save needs a one-time fix, add a marker key like `siege_aware`. Never change `SaveService.VERSION`
   without the advisor (AGENTS.md: saves are a "big decision").
5. **Menus:** a new item action goes on the item page in `GameMenus._bag_item_page` and asks first if it's
   destructive (use the `ui-feature` skill for the page).
6. **The Compendium:** chips, relics, disks and modifiers have entries (`compendium_pages.gd`,
   `compendium_text.gd`); `test_compendium.gd` checks they're all there.
   A late material, gear layer or endgame reward also needs its row in `compendium_endgame.gd` (`materials`, `road`, `activities`; GDD 16).
7. **Tests:** cover the rule and its blocker, plus a save round-trip (`SaveService.to_dict` then `from_dict`) for
   any new field. Related suites: `test_items_economy`, `test_dismantle`, `test_shop_compare`, `test_challenge_relics`,
   `test_relic_swap`, `test_bag_sort`, `test_weapon_favourites`, `test_loot`.
8. **Checks:** unit tests; `--smoke` if the camp shops or bag in play changed; drop-rate or loot changes that move
   power need the `balance-pass` skill.
9. GDD 06/07 (your own lines), then ship (`verify-and-ship`).

## Lessons
- Compare relics with `tools/power_table.gd -- spells weapon=.. relic=<id>|none` (`pick=1`: a Prime's second options). A Cast piece must not hang on a finisher: a staff's held spell restarts the combo.
- `RelicDef` has `display_name`, not `name` (a test broke on that at step 113).
- Shop-bought items get Destroy instead of Dismantle, and the disk chance applies to every dismantle, the camp
  station included (playtest M2). Keep those two rules together when you touch either.
- Bag size depends on the highest unlocked mode, not the current one, so switching back to Normal never strands
  items. Call `progress.refresh_bag()` after records change or a load.
- Weapon ATK in menus is `GearItem.shown_atk` (it includes `Tuning.WEAPON_DAMAGE_MULT`); don't print the raw base.
- Selling has its own rarity curve and grade share (`Tuning.SELL_RARITY_VALUE`, `sell_ratio`, step 198); `RARITY_VALUE`
  also drives buy prices, the Curio premium, Weapon Parts and dismantle shards, so never tune selling through it. The balance
  report's "gear sell value" line measures selling (the bot never sells); targets are in GDD 22 Economy targets.
- Masterwork (step 205) multiplies the piece's own stats only (`masterwork_mult` in `atk()`/`stat_bonus()`); keep it out of
  `price()`, `sell_price()` and dismantle so it can never turn a profit. New shop item types need a branch in `Shop.buy`,
  `owned` and `stack_cap`; `buy` refuses unknown types before taking gold.
