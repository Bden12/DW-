# Siege offers (GDD 19): built and measured (steps 461, 463, 471)

**The owner took all six recommendations (23 Dec 2026).**

During a siege the Wardheart offers three deals. Each is a boon with its own drawback; take one or none. The idea was left over from the
pacing rework (step 199), which borrowed it from Diablo IV's Infernal Hordes; no new research was done for this plan. Facts are from the code
on `main` at step 453. The deals are built; the numbers were measured in step 471 (GDD 19, "Siege offers, measured").

## 1. What is already there

| Part | Today |
|---|---|
| Choices in a siege | Which ward on which plinth, which tier 3 fork, and when to call the next wave early. All about wards and pace; nothing changes the waves |
| Gaps between waves | A wave comes about 29 s after the last one, finished or not. The 6 s breather only happens if you clear early, so there is no reliable gap for a menu |
| Using the Wardheart mid-siege | Calls the next wave early (`GateSiege.call_early`) |
| A menu inside a siege | Exists: the plinth menu (`menu_open`). It pauses the game |
| Room for a drawback | Every measured siege is won within three tries, nearly all on the first. The Lockdown on Hard has the least room: 28% of the Wardheart left |

**The "spare sap" is mostly the bot's doing.** GDD 19 says Gloamfen on Hard leaves over 200 sap "with nothing to buy". The bot fills all 5
plinths to tier 2 (250 sap) and never buys a tier 3 fork (50 each). All five forks would take 250 more. Leftover sap also becomes sapstones.
So offers are not needed as something to spend sap on, and they should stand on being fun.

## 2. What the player gets
- **An offer opens when wave 2, 4 or 6 comes out,** if at least two more waves are left. It closes when the wave after next comes out, about a
  minute later. That gives:

| | Saltmere (5 waves, Hard 6) | Gloamfen (6, Hard 7) | Lockdown (7, Hard 8) |
|---|---|---|---|
| Offers | 1, Hard 2 | 2 | 2, Hard 3 |

- **The Wardheart shows it:** a second ring turns round the stone, the siege bar reads "OFFER AT THE WARDHEART UNTIL WAVE 4" (a wave, not seconds: waves can be called early), and one short sound plays.
- **Using the stone opens the page** (the game pauses): three deals, then "Call the next wave now" and "Leave it". With no offer open, the
  stone calls the wave at once, as today.
- **A deal lasts until the siege ends,** the heart fight included. A wave's drawback starts with the next wave, never on walkers already out.
- The siege bar lists the deals you hold. A lost siege clears them; a deal you turned down can come back.

## 3. The nine deals (draft)

| Deal | Boon | Drawback | Uses |
|---|---|---|---|
| **Overcharge** | Wards hit 30% harder | Walkers move 10% faster (was 15%, step 471) | `Ward.boost`, walker speed |
| **Long Reach** | Wards reach 25% further | Choked wards stay choked 50% longer | `Ward.boost`, `Ward.choke` |
| **Thrifty Roots** | Wards cost 40% less | Selling a ward returns nothing | `WardDef.cost_to`, `sell_value` |
| **Rich Sap** | Walkers drop 50% more sap | Each wave's biggest group has 2 more walkers | `SAP`, `wave_entries` |
| **Mended Stone** | The Wardheart regains 25% now | 15% more walkers are Elite | `heart_hp`, `elite_odds` |
| **Slow Tide** | Waves come 8 s later | The final heart (and so its sacs) has 35% more health (was 20%, step 471) | wave overlap, `RotHeart` |
| **Second Prize** | One more sap-swollen walker comes | Both cost double if they leak | `_send_bounty`, `_on_leak` |
| **Golden Lanes** | Every rot cache uses the richer table | Walkers carry a shield that halves damage until it breaks | `_pay_out`, `EliteTraits` |
| **Lone Hunter** | You deal 25% more to walkers | Wards hit 25% weaker | `Enemy.hunted` (your hits, not statuses), `Ward.boost` |

The deals on offer are always different, never one you hold, and never one that would do nothing (no Mended Stone at full health, no
ward deal with every plinth empty).

## 4. The owner's choices

| # | Choice | Recommended | Other ways |
|---|---|---|---|
| 1 | Where you pick | **At the Wardheart, when you walk there.** Nothing pops up mid-fight, and a stray key can't choose (the Long Wager's rule) | A page that opens by itself after a wave |
| 2 | How often | **One to three a siege, as above** | After every wave: more build-up, more stopping, and nine deals would run dry |
| 3 | What it costs | **The drawback only** | Sap as well: a real price, but it takes from wards and sapstones |
| 4 | Drawback | **Each boon has a fixed one,** so you can read and learn the deal | Rolled separately: more variety, but some pairs would be free wins |
| 5 | When they appear | **From your first siege.** Saltmere's single offer teaches it | Only in replays, or only from Hard up |
| 6 | Extra reward for taking a deal | **None: the boon is the reward** | One Rough sapstone per deal held at the win |

## 5. Steps

| Row | What | Main files | Skill | Check |
|---|---|---|---|---|
| O1 ✅ step 461 | The deals as data, opening and closing, the page, the siege bar, the ring and sound; four deals (Overcharge, Thrifty Roots, Rich Sap, Mended Stone) | new `siege_offers.gd`, `gate_siege.gd`, `hud.gd`, new `test_siege_offers.gd` | `ui-feature`, `sfx` | unit, quick bot, one render |
| O2 ✅ step 463 | The other five deals | `siege_offers.gd`, `gate_siege.gd`, `ward.gd`, `rot_heart.gd` | `test-scope` | unit, one siege bot run |
| O3 ✅ step 471 | Measure each deal, set the numbers, then GDD 19 and the Compendium | `tools/siege_run.gd` (`--offer <id>`, and tier 3 forks for the bot) | `balance-pass`, `docs-sync` | siege runs |

O1 can ship alone. Nothing is saved, because a siege in progress isn't either.

## 6. Risks
- **Bots never take a deal** in the checks; only `tools/siege_run.gd --offer <id>` does.
- **Hard Lockdown** has little room. A drawback that hurts there needs a smaller number on that siege, not a bigger boon.
- **Speed stacks:** Overcharge multiplies the mode's own walker speed (1.5 on Nightmare). Capped at x1.65 (`OFFER_WALKER_SPEED_CAP`), so on Nightmare the drawback is 10%, and the page says so.
- **Beacons** set `Ward.boost` afresh every frame; deals must multiply it after them, not replace it.
- **The stone does two jobs.** While an offer is open, calling a wave early takes one more press.
