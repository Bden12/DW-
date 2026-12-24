# Two new evolutions for Cindrel: Flarelock (guns) and Ashveil (spells)

**Status: Flarelock's model is done (row F3, step 503); nothing is playable yet.** The owner approved the direction on 23 Dec 2026. Names, numbers and node lists are proposals until the owner
picks them (rows F1 and A1). Facts are from the code on `main` at step 499.

Both are **Advanced** forms beside Pyrefang and Magmaul: Cindrel chooses one of four, for good. Flarelock is built and played first.

## 1. Why
- The six gun families are split between two forms whose trees never mention shooting. Pyrefang has the Handcannon, Rifle, Scattergun and Burner, but its
  tree is dodge, Bleed and crits. Magmaul has the Launcher and Lobber, but its tree is charged blows, guard and stuns.
- Spells have part of Pyrefang's Flame hub and one Cindrel arm. No form is built around casting.

## 2. Decided by the owner

| Topic | Decision |
|---|---|
| Existing characters | **No re-pick.** A character that is already Pyrefang or Magmaul stays so; the new forms are for characters that are still Cindrel |
| Guns in two groups | **Shared.** Flarelock specialises in all six gun families; Pyrefang and Magmaul keep theirs, so nobody loses the x2 tech. Changes step 399's "one group each" |
| Second form | A caster |
| Order | Flarelock first |

## 3. Flarelock, the marksman
A broad fox with chimneys of cooling slag on its shoulders and a tail like a powder keg: the owner's pick of three looks ("Cannoneer", step 503, [flarelock.md](art/creatures/flarelock.md)).
The numbers below were written for a leaner body: row F1 decides whether its DEF goes up and its SPD down to match.

| | Proposal |
|---|---|
| Archetype | Marksman |
| Base HP / MP / STR / DEF / SPI / WIS / SPD | 185 / 85 / 110 / 90 / 65 / 90 / 90 (Pyrefang 200 / 80 / 95 / 105 / 65 / 70 / 105) |
| Growth | 16 / 5 / 4 / 3 / 2 / 4 / 2 |
| Resistances | Fire +200, Water -50 |
| Group | "Gunner's arms": Handcannon, Rifle, Scattergun, Launcher, Lobber, Burner |
| Spells | Ember Bolt, Flare Burst |
| Gate | Lv 15, 300 tech in **Shot or Blast**, a Drowned Spire clear in any mode |
| Signature trait | **Ember Load:** every 5th shot bursts in fire. Counted per shot, never per pellet |
| Minor traits (pick 1) | **Last Cartridge:** a kill fully charges your next shot · **Soot Cloak:** a fifth of the hits you take raise a barrier worth 4% of max HP · **Marker Round:** a quarter of crits apply Exposed |
| Ascendancy | **Pyre Marshal**, 10 nodes (row F2) |

**The gate needs a check.** Cindrel's x2 tech covers blades only, so a gun player reaches 300 more slowly than a blade player. If a guns-only
player arrives more than one Spire clear later, lower the number (row F0 measures it; step 501 also changed tech per hit).

**Tree: Flarelock's battery** (the usual web: 3 either/or hubs, 6 paths, 3 keystones, 34 nodes)

| Hub | Pick one |
|---|---|
| Sight | **Far Eye** (gun hits beyond 8 m +15%) or **Sure Footing** (move 30% faster while aiming) |
| Powder | **Wide Bore** (blasts 25% wider, Ember Load's too) or **Hot Barrel** (gun hits on Burning enemies +15%) |
| Point-blank | **Muzzle Flash** (gun hits within 5 m +20%) or **Backblast** (shots within 5 m push regular enemies back 1 m; never bosses) |

| Keystone (own one) | Effect | Drawback |
|---|---|---|
| Sight x Powder: **Long Watch** | each aimed hit on the same enemy +6%, up to +30%; lost when you stop aiming or change target | +18% damage taken while aiming |
| Powder x Point-blank: **Powder Keg** | enemies you kill with a gun burst in fire (4 m) | -10% max HP |
| Point-blank x Sight: **Snap Shot** | the first shot within 1 s of letting go of Aim is a sure crit, at most every 4 s | aimed shots 15% weaker |

| Path notable | Effect |
|---|---|
| Sight to Powder: **Marked Target** | a third of aimed hits apply Exposed |
| Powder to Sight: **Slow Fuse** | charged shots Burn |
| Powder to Point-blank: **Bank the Fire** | kills speed up your next charge by half |
| Point-blank to Powder: **Chain Reaction** | a Burning enemy you kill passes its Burn to the nearest one |
| Point-blank to Sight: **Fall Back** | 30% of the hits you take make you Hastened for 3 s |
| Sight to Point-blank: **Holdout** | 10% less damage taken from enemies within 5 m |

**Rules for its content**
- **Every hub works for all six guns.** The Burner reaches 5.5 m and the Scattergun is short too, so distance may only reward one hub.
- **Distance bonuses say "gun hits".** Otherwise Muzzle Flash is +20% for every melee weapon.
- **Safety is the balance risk.** In step 183 one bot run took almost no damage only because it had picked up a Handcannon. Flarelock gets low DEF and
  drawbacks that hurt at range, not more safety.
- **Voltail** (the planned Thunder starter) also specialises in Shot. Flarelock is fire, blasts and one target at a time; fast chaining shots stay Voltail's.

## 4. Ashveil, the caster
A slight, robed-looking fire creature trailing ash (look: row A3).

| | Proposal |
|---|---|
| Archetype | Caster |
| Base HP / MP / STR / DEF / SPI / WIS / SPD | 175 / 120 / 65 / 90 / 95 / 115 / 80 |
| Growth | 15 / 8 / 2 / 3 / 3 / 5 / 2 |
| Resistances | Fire +150, Dark +75, Water -50 |
| Group | Casting, with any weapon in hand. No weapon family gains x2 |
| Spells | Ember Bolt, Flare Burst and **Inferno Pillar** (new: a line of fire; GDD 05 had it for the Apex stage) |
| Gate | Lv 15, a Cast tech number (row F0 measures what a caster has at Lv 15), a Drowned Spire clear |
| Signature trait | **Warm Ink:** every 4th weapon hit restores 3% of max MP |
| Ascendancy | **Ash Oracle**, 10 nodes (row A2) |

**Cast tech is not the edge.** A spell of your form's own element already trains Cast tech x2 (GDD 05), so every fire form has that with fire spells. For
Ashveil every spell counts as matching, Frost Breath and other gear spells too. Its real strength has to come from the tree.

**Tree: Ashveil's script**

| Hub | Pick one |
|---|---|
| Brand | **Cinder Script** (Burn from spells lasts 40% longer) or **Afterglow** (spells hit Burning enemies 15% harder) |
| Omen | **Twin Verse** (a quarter of spell hits apply Weaken) or **Loose Thread** (reactions you set off hit 25% harder) |
| Well | **Borrowed Breath** (finishers restore 4% of max MP) or **Deep Draught** (spells cost 12% less) |

| Keystone (own one) | Effect | Drawback |
|---|---|---|
| Brand x Omen: **Carried Flame** | a reaction your spell sets off leaves the enemy Burning | -15% weapon damage |
| Omen x Well: **Blood Ink** | a spell you can't afford takes the missing MP from your HP, never your last | healing 25% weaker |
| Well x Brand: **Full Well** | spells hit 25% harder above 70% MP | spells hit 15% weaker below 30% MP |

The six path notables and the minor traits are picked in row A1, after the owner has played Flarelock.

**Two known problems**
- **Two spell slots.** Three form spells plus gear spells share two slots. Keep two at first; a third slot is a control and HUD change and needs its own decision.
- **`power_table.gd` leaves spells out,** so Ashveil can't be judged with it yet (row A5).

## 5. What the engine lacks

| Piece | For |
|---|---|
| Conditions: enemy beyond / within N m, aiming, a gun hit | Sight, Point-blank, Marked Target, Holdout |
| A "first hit of this shot" event, so pellets and multi-bursts count once | Ember Load |
| Modifiers: speed while aiming, blast width | Sure Footing, Wide Bore |
| Effects: a damage stack tied to one target, a knock-back, a crit window after aiming | Long Watch, Backblast, Snap Shot |
| Gate type: N tech in any of several types | Flarelock's gate |
| Later, for Ashveil: MP conditions, reaction damage, HP for MP, a reaction that keeps the Burn | Omen and Well hubs, its keystones |

With no rule using them, every hook must read as today (a unit test, as in step 241).
The Longsight Board ([PLAN-armor-builds.md](PLAN-armor-builds.md), row CB4) needs the distance, once-per-shot, push and aim-speed pieces too: whichever row starts first builds them.

## 6. Places that name the forms by hand
A new form is missed wherever a list is typed out. Prefer `SliceContent.FORM_IDS` over a longer list.
- **Content:** `SliceContent` (form, `FORM_IDS`, `evolutions`), `PassiveTrees.for_form`, `Ascendancy.tree_for`, `FormTraits`, `BuildPresets`.
- **UI and codes:** `CompendiumPages` (`_FORMS` and the evolved-only list), `FaultCode._form` (3-letter tags must differ), the shrine page's text for the
  branches that close (now three, not one).
- **Looks:** `ModelLibrary` (`IDS`, a rig function, `WEAPON_SCALE`), `build_creatures.py`, `hitbox_audit.gd`, `anim_sheet.gd`, `model_sheet.gd`, `coat_sheet.gd`.
- **Balance tools:** `build_stages.gd`, `build_table.gd`, `build_dump.gd`, `power_table.gd`, `fault_ceiling`.
- **Tests:** `test_step399` (Pyrefang and Magmaul still split every family; Flarelock shares), `test_evolution`, `test_step350`, `test_step8`, `test_compendium`.
- **The evolution film:** step 502 (`claude/evolution-cinematics`, in work now) films one scene per evolution. Each new form needs its own; F4 starts after it merges.

Saves need no new field: `form_id`, trees, traits and ascendancy are already kept by form id. An evolved save has no way back to Cindrel, so "no re-pick"
needs no code, only a test.

## 7. Build rows (one session each; claim a step number when starting)

| Row | Work | Skill | Check | After | Status |
|---|---|---|---|---|---|
| F0 | **Measure:** when a guns-only Cindrel reaches 300 tech against a blade player; Cast tech at Lv 15 for a caster; gun builds on today's two forms as the baseline | `balance-pass` | report only | - | open |
| F1 | **Owner picks** Flarelock's notables and numbers, then the **engine pieces** of section 5 (not Ashveil's) | `item-economy` | unit + `--smoke` | F0 | open |
| F2 | **Content:** form data, gate, traits, tree, ascendancy, presets, the lists of section 6. Not offered at the shrine yet | `ui-feature` | unit | F1 | open |
| F3 | **Model:** three looks for the owner, then the chosen one built, rigged and holding all 21 weapon families | `creature-model`, `creature-animation` | sheets, `hitbox_audit.gd` 0 flagged | - | **done** (step 503) |
| F4 | **Open the branch:** in `evolutions()`, shrine page with three rows, its evolution film, Compendium, GDD 02 and 22, patch note | `ui-feature`, `menu-fit` | unit + `--late` | F2, F3, step 502 | open |
| F5 | **Balance:** against F0's baseline and both older forms, at range and up close; then the owner plays it | `balance-pass` | power table + bot | F4 | open |
| A1 | **Owner picks** Ashveil's notables, minor traits and gate; its engine pieces | `item-economy` | unit + `--smoke` | F5 | open |
| A2 | **Content**, as F2, plus the Inferno Pillar (spell, effect, sound) | `ui-feature`, `sfx` | unit | A1 | open |
| A3 | **Model**, as F3 | `creature-model`, `creature-animation` | sheets, `hitbox_audit.gd` | - | open |
| A4 | **Open the branch**, as F4 (four rows at the shrine) | `ui-feature`, `menu-fit` | unit + `--late` | A2, A3 | open |
| A5 | **Balance:** teach `power_table.gd` spells first | `balance-pass` | power table + bot | A4 | open |

F0 can start now. `SliceContent.flarelock()` holds the body and the proposed stats; F2 fills in the rest and adds it to `FORM_IDS`.

## 8. Done when
- A new character can become any of the four forms, and the shrine shows each one's tree, traits and closing branches before the choice.
- An old Pyrefang or Magmaul save loads unchanged, keeps its x2 on guns, and is not offered the new forms.
- Flarelock beats today's gun builds, and with a melee weapon it is no better than the form made for that weapon.
- Each of the six guns has a tree route worth taking: no family is more than 25% behind the median on `build_table.gd`.
